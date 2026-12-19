import 'dart:convert';
import 'dart:io';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

class GoogleDriveSyncState {
  final String email;
  final String displayName;
  final String lastSync;
  final String fileId;

  const GoogleDriveSyncState({
    this.email = '',
    this.displayName = '',
    this.lastSync = '',
    this.fileId = '',
  });

  bool get isSignedIn => email.trim().isNotEmpty;

  GoogleDriveSyncState copyWith({
    String? email,
    String? displayName,
    String? lastSync,
    String? fileId,
  }) =>
      GoogleDriveSyncState(
        email: email ?? this.email,
        displayName: displayName ?? this.displayName,
        lastSync: lastSync ?? this.lastSync,
        fileId: fileId ?? this.fileId,
      );
}

/// Zero-bloat Google Drive v3 `appDataFolder` sync using `google_sign_in` + `dart:io` HttpClient.
/// Stores `endriam_backup.json` privately in the user's hidden Drive appDataFolder (100% free).
class GoogleDriveSyncService {
  GoogleDriveSyncService._();
  static final GoogleDriveSyncService instance = GoogleDriveSyncService._();

  static const _scopeAppData = 'https://www.googleapis.com/auth/drive.appdata';
  static const _backupFileName = 'endriam_backup.json';
  static const _kEmail = 'endriam_gdrive_email';
  static const _kName = 'endriam_gdrive_name';
  static const _kLastSync = 'endriam_gdrive_last_sync';
  static const _kFileId = 'endriam_gdrive_file_id';

  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: const [_scopeAppData],
  );

  Future<GoogleDriveSyncState> loadState() async {
    final p = await SharedPreferences.getInstance();
    return GoogleDriveSyncState(
      email: p.getString(_kEmail) ?? '',
      displayName: p.getString(_kName) ?? '',
      lastSync: p.getString(_kLastSync) ?? '',
      fileId: p.getString(_kFileId) ?? '',
    );
  }

  Future<void> _saveState(GoogleDriveSyncState s) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_kEmail, s.email);
    await p.setString(_kName, s.displayName);
    await p.setString(_kLastSync, s.lastSync);
    await p.setString(_kFileId, s.fileId);
  }

  Future<GoogleDriveSyncState> signIn() async {
    final account = await _googleSignIn.signIn();
    if (account == null) {
      throw Exception('Google Sign-In was cancelled.');
    }
    final prev = await loadState();
    final next = prev.copyWith(
      email: account.email,
      displayName: account.displayName ?? '',
    );
    await _saveState(next);
    return next;
  }

  Future<GoogleDriveSyncState> signOut() async {
    try {
      await _googleSignIn.disconnect();
    } catch (_) {
      await _googleSignIn.signOut();
    }
    const empty = GoogleDriveSyncState();
    await _saveState(empty);
    return empty;
  }

  Future<Map<String, String>> _getAuthHeaders() async {
    GoogleSignInAccount? account = _googleSignIn.currentUser;
    account ??= await _googleSignIn.signInSilently();
    account ??= await _googleSignIn.signIn();
    if (account == null) {
      throw Exception('Please sign in with Google first.');
    }
    final headers = await account.authHeaders;
    if (!headers.containsKey('Authorization')) {
      throw Exception('Could not obtain Google Drive access token.');
    }
    final prev = await loadState();
    if (prev.email != account.email) {
      await _saveState(prev.copyWith(
        email: account.email,
        displayName: account.displayName ?? '',
      ));
    }
    return headers;
  }

  Future<String?> _findBackupFileId(Map<String, String> authHeaders) async {
    final uri = Uri.https('www.googleapis.com', '/drive/v3/files', {
      'spaces': 'appDataFolder',
      'q': "name='$_backupFileName' and trashed=false",
      'fields': 'files(id,name,modifiedTime)',
      'pageSize': '1',
    });

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final req = await client.getUrl(uri);
      authHeaders.forEach((k, v) => req.headers.set(k, v));
      final res = await req.close();
      final body = await res.transform(utf8.decoder).join();
      if (res.statusCode != 200) {
        throw Exception('Google Drive list failed (${res.statusCode}): $body');
      }
      final data = jsonDecode(body) as Map<String, dynamic>;
      final files = (data['files'] as List<dynamic>? ?? const []);
      if (files.isEmpty) return null;
      return (files.first as Map<String, dynamic>)['id']?.toString();
    } finally {
      client.close(force: true);
    }
  }

  /// Builds RFC-2046 multipart/related payload for Google Drive v3 create-file API.
  static List<int> buildMultipartBody({
    required String boundary,
    required String jsonContent,
    String fileName = _backupFileName,
  }) {
    final metadata = jsonEncode({
      'name': fileName,
      'parents': ['appDataFolder'],
      'mimeType': 'application/json',
    });
    final sb = StringBuffer()
      ..write('--$boundary\r\n')
      ..write('Content-Type: application/json; charset=UTF-8\r\n\r\n')
      ..write(metadata)
      ..write('\r\n--$boundary\r\n')
      ..write('Content-Type: application/json; charset=UTF-8\r\n\r\n')
      ..write(jsonContent)
      ..write('\r\n--$boundary--\r\n');
    return utf8.encode(sb.toString());
  }

  Future<GoogleDriveSyncState> backupSnapshot(Map<String, dynamic> snapshot) async {
    final authHeaders = await _getAuthHeaders();
    final jsonContent = const JsonEncoder.withIndent('  ').convert(snapshot);
    final existingId = await _findBackupFileId(authHeaders);

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
    String savedId = existingId ?? '';
    try {
      if (existingId != null && existingId.isNotEmpty) {
        // Update existing file in-place (PATCH media upload)
        final uri = Uri.https(
          'www.googleapis.com',
          '/upload/drive/v3/files/$existingId',
          {'uploadType': 'media'},
        );
        final req = await client.patchUrl(uri);
        authHeaders.forEach((k, v) => req.headers.set(k, v));
        req.headers.set(HttpHeaders.contentTypeHeader, 'application/json; charset=UTF-8');
        req.add(utf8.encode(jsonContent));
        final res = await req.close();
        final body = await res.transform(utf8.decoder).join();
        if (res.statusCode < 200 || res.statusCode >= 300) {
          throw Exception('Google Drive update failed (${res.statusCode}): $body');
        }
      } else {
        // Create new file inside hidden appDataFolder (POST multipart)
        const boundary = 'endriam_drive_boundary_v230';
        final uri = Uri.https(
          'www.googleapis.com',
          '/upload/drive/v3/files',
          {'uploadType': 'multipart', 'fields': 'id'},
        );
        final req = await client.postUrl(uri);
        authHeaders.forEach((k, v) => req.headers.set(k, v));
        req.headers.set(
          HttpHeaders.contentTypeHeader,
          'multipart/related; boundary=$boundary',
        );
        req.add(buildMultipartBody(boundary: boundary, jsonContent: jsonContent));
        final res = await req.close();
        final body = await res.transform(utf8.decoder).join();
        if (res.statusCode < 200 || res.statusCode >= 300) {
          throw Exception('Google Drive upload failed (${res.statusCode}): $body');
        }
        final decoded = jsonDecode(body) as Map<String, dynamic>;
        savedId = (decoded['id'] ?? '').toString();
      }
    } finally {
      client.close(force: true);
    }

    final now = DateTime.now().toIso8601String().substring(0, 16).replaceAll('T', ' ');
    final prev = await loadState();
    final updated = prev.copyWith(lastSync: now, fileId: savedId);
    await _saveState(updated);
    return updated;
  }

  Future<Map<String, dynamic>> restoreSnapshot() async {
    final authHeaders = await _getAuthHeaders();
    final fileId = await _findBackupFileId(authHeaders);
    if (fileId == null || fileId.isEmpty) {
      throw Exception('No Endriam backup found in your Google Drive yet.');
    }

    final uri = Uri.https(
      'www.googleapis.com',
      '/drive/v3/files/$fileId',
      {'alt': 'media'},
    );
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
    try {
      final req = await client.getUrl(uri);
      authHeaders.forEach((k, v) => req.headers.set(k, v));
      final res = await req.close();
      final body = await res.transform(utf8.decoder).join();
      if (res.statusCode != 200) {
        throw Exception('Google Drive download failed (${res.statusCode}): $body');
      }
      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) {
        throw Exception('Invalid backup JSON format in Google Drive.');
      }
      final now = DateTime.now().toIso8601String().substring(0, 16).replaceAll('T', ' ');
      final prev = await loadState();
      await _saveState(prev.copyWith(lastSync: now, fileId: fileId));
      return decoded;
    } finally {
      client.close(force: true);
    }
  }
}
