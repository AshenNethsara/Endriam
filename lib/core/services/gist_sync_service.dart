import 'dart:convert';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';

class GistSyncConfig {
  final String token;
  final String gistId;
  final String lastSync;
  final bool autoSync;

  const GistSyncConfig({
    this.token = '',
    this.gistId = '',
    this.lastSync = '',
    this.autoSync = false,
  });

  bool get isConnected => token.trim().isNotEmpty;

  GistSyncConfig copyWith({
    String? token,
    String? gistId,
    String? lastSync,
    bool? autoSync,
  }) =>
      GistSyncConfig(
        token: token ?? this.token,
        gistId: gistId ?? this.gistId,
        lastSync: lastSync ?? this.lastSync,
        autoSync: autoSync ?? this.autoSync,
      );
}

class GistSyncService {
  GistSyncService._();
  static final instance = GistSyncService._();

  static const _kToken = 'gist_token_v1';
  static const _kGistId = 'gist_id_v1';
  static const _kLastSync = 'gist_last_sync_v1';
  static const _kAutoSync = 'gist_auto_sync_v1';
  static const _filename = 'endriam-backup.json';

  Future<GistSyncConfig> loadConfig() async {
    final p = await SharedPreferences.getInstance();
    return GistSyncConfig(
      token: p.getString(_kToken) ?? '',
      gistId: p.getString(_kGistId) ?? '',
      lastSync: p.getString(_kLastSync) ?? '',
      autoSync: p.getBool(_kAutoSync) ?? false,
    );
  }

  Future<void> saveConfig(GistSyncConfig cfg) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_kToken, cfg.token.trim());
    await p.setString(_kGistId, cfg.gistId.trim());
    await p.setString(_kLastSync, cfg.lastSync);
    await p.setBool(_kAutoSync, cfg.autoSync);
  }

  Future<void> disconnect() async {
    await saveConfig(const GistSyncConfig());
  }

  Future<dynamic> _api(String path, String method, String token, [Map<String, dynamic>? body]) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 12);
    try {
      final uri = Uri.parse('https://api.github.com$path');
      final req = await client.openUrl(method, uri).timeout(const Duration(seconds: 15));
      req.headers.set('Authorization', 'Bearer ${token.trim()}');
      req.headers.set('Accept', 'application/vnd.github+json');
      req.headers.set('X-GitHub-Api-Version', '2022-11-28');
      req.headers.set('User-Agent', 'Endriam-Android-App');
      if (body != null) {
        req.headers.contentType = ContentType.json;
        req.write(jsonEncode(body));
      }
      final resp = await req.close().timeout(const Duration(seconds: 20));
      final text = await resp.transform(utf8.decoder).join();
      if (resp.statusCode < 200 || resp.statusCode >= 300) {
        String msg = 'HTTP ${resp.statusCode}';
        try {
          final j = jsonDecode(text);
          if (j is Map && j['message'] != null) msg = '${resp.statusCode}: ${j['message']}';
        } catch (_) {}
        if (resp.statusCode == 401) {
          throw Exception('Invalid or expired GitHub token (401).');
        }
        if (resp.statusCode == 403 || resp.statusCode == 404) {
          throw Exception('Token needs "gist" scope (Classic PAT) or Gists read/write (Fine-grained). ($msg)');
        }
        throw Exception(msg);
      }
      return text.isEmpty ? null : jsonDecode(text);
    } on SocketException {
      throw Exception('Offline — connect to the internet to sync.');
    } finally {
      client.close(force: true);
    }
  }

  Future<String> testConnection(String token) async {
    final t = token.trim();
    if (t.isEmpty) throw Exception('Enter a GitHub token first.');
    final list = await _api('/gists?per_page=1', 'GET', t);
    final count = list is List ? list.length : 0;
    return 'Connected! Gist scope verified ($count checked).';
  }

  Future<String> _findGistId(String token) async {
    final list = await _api('/gists?per_page=30', 'GET', token);
    if (list is List) {
      for (final g in list) {
        if (g is Map && g['files'] is Map && (g['files'] as Map).containsKey(_filename)) {
          return (g['id'] ?? '').toString();
        }
      }
    }
    return '';
  }

  Future<GistSyncConfig> backupSnapshot(Map<String, dynamic> snapshot, {String? overrideToken}) async {
    var cfg = await loadConfig();
    final tok = (overrideToken ?? cfg.token).trim();
    if (tok.isEmpty) throw Exception('Enter your GitHub Gist token first.');

    final payload = const JsonEncoder.withIndent('  ').convert({
      'app': 'Endriam',
      'version': '2.2.0',
      'syncedAt': DateTime.now().toIso8601String(),
      'snapshot': snapshot,
    });
    final files = {
      _filename: {'content': payload}
    };

    var gid = cfg.gistId;
    if (gid.isEmpty) gid = await _findGistId(tok);

    dynamic resp;
    if (gid.isNotEmpty) {
      resp = await _api('/gists/$gid', 'PATCH', tok, {
        'description': 'Endriam Offline-First Cloud Backup (Secret)',
        'files': files,
      });
    } else {
      resp = await _api('/gists', 'POST', tok, {
        'description': 'Endriam Offline-First Cloud Backup (Secret)',
        'public': false,
        'files': files,
      });
    }

    final now = DateTime.now();
    final hh = now.hour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');
    cfg = cfg.copyWith(
      token: tok,
      gistId: (resp is Map && resp['id'] != null) ? resp['id'].toString() : gid,
      lastSync: '$hh:$mm',
    );
    await saveConfig(cfg);
    return cfg;
  }

  Future<Map<String, dynamic>> restoreSnapshot({String? overrideToken}) async {
    var cfg = await loadConfig();
    final tok = (overrideToken ?? cfg.token).trim();
    if (tok.isEmpty) throw Exception('Enter your GitHub Gist token first.');

    var gid = cfg.gistId;
    if (gid.isEmpty) gid = await _findGistId(tok);
    if (gid.isEmpty) throw Exception('No Endriam backup found in your Secret Gists.');

    final resp = await _api('/gists/$gid', 'GET', tok);
    final files = resp is Map ? resp['files'] : null;
    final fileObj = files is Map ? files[_filename] : null;
    final content = fileObj is Map ? fileObj['content'] : null;
    if (content is! String || content.isEmpty) {
      throw Exception('Backup file is empty or missing.');
    }
    final decoded = jsonDecode(content);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Invalid backup JSON format.');
    }
    final snap = decoded['snapshot'] is Map<String, dynamic>
        ? decoded['snapshot'] as Map<String, dynamic>
        : decoded;
    final now = DateTime.now();
    final hh = now.hour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');
    await saveConfig(cfg.copyWith(token: tok, gistId: gid, lastSync: '$hh:$mm'));
    return snap;
  }
}
