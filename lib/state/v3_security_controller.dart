import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import '../core/services/privacy_widget_service.dart';
import '../domain/calculators/pin_hasher.dart';

abstract class SecureKeyValueStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class FlutterSecureKeyValueStore implements SecureKeyValueStore {
  final FlutterSecureStorage _storage;
  const FlutterSecureKeyValueStore([
    this._storage = const FlutterSecureStorage(
      aOptions: AndroidOptions(encryptedSharedPreferences: true),
    ),
  ]);

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) => _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

class InMemorySecureStore implements SecureKeyValueStore {
  final Map<String, String> _data = {};

  @override
  Future<String?> read(String key) async => _data[key];

  @override
  Future<void> write(String key, String value) async => _data[key] = value;

  @override
  Future<void> delete(String key) async => _data.remove(key);
}

class V3SecurityState {
  final bool pinEnabled;
  final bool biometricEnabled;
  final bool hideInRecentApps;
  final bool isLocked;
  final bool loaded;

  const V3SecurityState({
    this.pinEnabled = false,
    this.biometricEnabled = false,
    this.hideInRecentApps = false,
    this.isLocked = false,
    this.loaded = false,
  });

  V3SecurityState copyWith({
    bool? pinEnabled,
    bool? biometricEnabled,
    bool? hideInRecentApps,
    bool? isLocked,
    bool? loaded,
  }) =>
      V3SecurityState(
        pinEnabled: pinEnabled ?? this.pinEnabled,
        biometricEnabled: biometricEnabled ?? this.biometricEnabled,
        hideInRecentApps: hideInRecentApps ?? this.hideInRecentApps,
        isLocked: isLocked ?? this.isLocked,
        loaded: loaded ?? this.loaded,
      );
}

class V3SecurityController extends StateNotifier<V3SecurityState> {
  static const _kPinHash = 'endriam_v3_pin_hash';
  static const _kPinSalt = 'endriam_v3_pin_salt';
  static const _kBiometricEnabled = 'endriam_v3_bio_enabled';
  static const _kHideRecent = 'endriam_v3_hide_recent';

  final SecureKeyValueStore _store;
  final Future<bool> Function()? _biometricAuthFn;
  final Future<void> Function(bool)? _applySecureScreenFn;
  final bool _autoLoad;

  V3SecurityController({
    SecureKeyValueStore? store,
    Future<bool> Function()? biometricAuthFn,
    Future<void> Function(bool)? applySecureScreenFn,
    V3SecurityState? initialState,
    bool autoLoad = true,
  })  : _store = store ?? const FlutterSecureKeyValueStore(),
        _biometricAuthFn = biometricAuthFn,
        _applySecureScreenFn = applySecureScreenFn,
        _autoLoad = autoLoad,
        super(initialState ?? const V3SecurityState()) {
    if (_autoLoad) {
      load();
    }
  }

  Future<void> _applySecureScreen(bool enabled) async {
    if (_applySecureScreenFn != null) {
      await _applySecureScreenFn(enabled);
    } else {
      await PrivacyWidgetService.setSecureScreen(enabled);
    }
  }

  Future<void> load() async {
    try {
      final hash = await _store.read(_kPinHash);
      final salt = await _store.read(_kPinSalt);
      final bio = (await _store.read(_kBiometricEnabled)) == 'true';
      final hideRecent = (await _store.read(_kHideRecent)) == 'true';
      final hasPin = hash != null && hash.isNotEmpty && salt != null && salt.isNotEmpty;

      await _applySecureScreen(hideRecent);
      state = V3SecurityState(
        pinEnabled: hasPin,
        biometricEnabled: hasPin && bio,
        hideInRecentApps: hideRecent,
        isLocked: hasPin,
        loaded: true,
      );
    } catch (_) {
      state = state.copyWith(loaded: true);
    }
  }

  Future<bool> setPin(String pin) async {
    if (!PinHasher.isValidPin(pin)) return false;
    final salt = PinHasher.generateSalt();
    final hash = PinHasher.hashPin(pin, salt);
    await _store.write(_kPinSalt, salt);
    await _store.write(_kPinHash, hash);
    // Automatically enable recent-apps privacy when PIN is first set
    await _store.write(_kHideRecent, 'true');
    await _applySecureScreen(true);
    state = state.copyWith(
      pinEnabled: true,
      hideInRecentApps: true,
      isLocked: false,
      loaded: true,
    );
    return true;
  }

  Future<void> removePin() async {
    await _store.delete(_kPinHash);
    await _store.delete(_kPinSalt);
    await _store.write(_kBiometricEnabled, 'false');
    state = state.copyWith(
      pinEnabled: false,
      biometricEnabled: false,
      isLocked: false,
    );
  }

  Future<bool> unlockWithPin(String candidatePin) async {
    final hash = await _store.read(_kPinHash) ?? '';
    final salt = await _store.read(_kPinSalt) ?? '';
    final ok = PinHasher.verifyPin(
      candidatePin: candidatePin,
      salt: salt,
      expectedHash: hash,
    );
    if (ok) {
      state = state.copyWith(isLocked: false);
    }
    return ok;
  }

  Future<bool> unlockWithBiometrics() async {
    if (!state.pinEnabled || !state.biometricEnabled) return false;
    try {
      bool ok;
      if (_biometricAuthFn != null) {
        ok = await _biometricAuthFn();
      } else {
        final auth = LocalAuthentication();
        final supported = await auth.isDeviceSupported();
        if (!supported) return false;
        ok = await auth.authenticate(
          localizedReason: 'Unlock Endriam',
          options: const AuthenticationOptions(biometricOnly: true, stickyAuth: true),
        );
      }
      if (ok) {
        state = state.copyWith(isLocked: false);
      }
      return ok;
    } catch (_) {
      return false;
    }
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    if (!state.pinEnabled) return;
    await _store.write(_kBiometricEnabled, enabled ? 'true' : 'false');
    state = state.copyWith(biometricEnabled: enabled);
  }

  Future<void> setHideInRecentApps(bool enabled) async {
    await _store.write(_kHideRecent, enabled ? 'true' : 'false');
    await _applySecureScreen(enabled);
    state = state.copyWith(hideInRecentApps: enabled);
  }

  void lockIfEnabled() {
    if (state.pinEnabled) {
      state = state.copyWith(isLocked: true);
    }
  }
}

final v3SecurityControllerProvider =
    StateNotifierProvider<V3SecurityController, V3SecurityState>(
  (ref) => V3SecurityController(),
);
