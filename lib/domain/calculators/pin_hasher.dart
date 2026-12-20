import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';

/// Pure Dart salted SHA-256 PIN hasher with constant-time comparison.
/// PINs are never stored in plaintext.
class PinHasher {
  const PinHasher._();

  static final RegExp _pinRegex = RegExp(r'^\d{4,6}$');

  static bool isValidPin(String pin) => _pinRegex.hasMatch(pin);

  /// Generates a 16-byte random salt encoded as base64Url.
  static String generateSalt([Random? rng]) {
    final random = rng ?? Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    return base64UrlEncode(bytes);
  }

  /// Computes iterated salted SHA-256 hash of [pin] with [salt].
  static String hashPin(String pin, String salt) {
    List<int> digest = utf8.encode('$salt:$pin:endriam_v3');
    for (var i = 0; i < 1000; i++) {
      digest = sha256.convert(digest).bytes;
    }
    return base64UrlEncode(digest);
  }

  /// Verifies [candidatePin] against [expectedHash] using constant-time byte comparison.
  static bool verifyPin({
    required String candidatePin,
    required String salt,
    required String expectedHash,
  }) {
    if (!isValidPin(candidatePin) || salt.isEmpty || expectedHash.isEmpty) {
      return false;
    }
    final actual = hashPin(candidatePin, salt);
    if (actual.length != expectedHash.length) return false;
    var diff = 0;
    for (var i = 0; i < actual.length; i++) {
      diff |= actual.codeUnitAt(i) ^ expectedHash.codeUnitAt(i);
    }
    return diff == 0;
  }
}
