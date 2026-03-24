import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';

import '../../../../core/session/inactivity_service.dart';
import '../../../../core/storage/secure_token_storage.dart';
import '../../data/models/auth_tokens.dart';
import '../../data/models/user_model.dart';
import '../../data/repositories/auth_repository.dart';

class AuthController extends ChangeNotifier {
  AuthController({
    required AuthRepository repository,
    required SecureTokenStorage storage,
    required InactivityService inactivityService,
  })  : _repository = repository,
        _storage = storage,
        _inactivityService = inactivityService;

  final AuthRepository _repository;
  final SecureTokenStorage _storage;
  final InactivityService _inactivityService;
  final LocalAuthentication _localAuth = LocalAuthentication();

  bool isInitialized = false;
  bool isLoading = false;
  bool rememberMe = true;
  bool biometricsEnabled = false;
  String? errorMessage;
  UserModel? user;

  bool get isAuthenticated => user != null;

  Future<void> bootstrap() async {
    rememberMe = await _storage.readRememberMe();
    biometricsEnabled = await _storage.readBiometricEnabled();
    final tokens = await _storage.readTokens();

    if (tokens == null || !rememberMe) {
      await _clearLocalSession(keepPreferences: true);
      isInitialized = true;
      notifyListeners();
      return;
    }

    try {
      if (_repository.isTokenExpired(tokens.accessToken)) {
        final refreshed = await _repository.refreshToken(tokens.refreshToken);
        await _storage.saveTokens(refreshed, rememberMe: rememberMe);
      }

      if (biometricsEnabled) {
        final authenticated = await _authenticateWithBiometrics();
        if (!authenticated) {
          await _clearLocalSession(keepPreferences: true);
          isInitialized = true;
          notifyListeners();
          return;
        }
      }

      user = await _repository.getUser();
      _startInactivityTracking();
    } catch (_) {
      await _clearLocalSession(keepPreferences: true);
    }

    isInitialized = true;
    notifyListeners();
  }

  Future<void> register({
    required String email,
    required String password,
    required bool rememberMe,
  }) async {
    await _runProtected(() async {
      final tokens = await _repository.register(
        email: email,
        password: password,
      );
      await _applySession(tokens: tokens, rememberMe: rememberMe);
    });
  }

  Future<void> login({
    required String email,
    required String password,
    required bool rememberMe,
  }) async {
    await _runProtected(() async {
      final tokens = await _repository.login(
        email: email,
        password: password,
      );
      await _applySession(tokens: tokens, rememberMe: rememberMe);
    });
  }

  Future<void> fetchProfile() async {
    await _runProtected(() async {
      user = await _repository.getUser();
    }, silentLoading: true);
  }

  Future<void> updateProfile({required String name}) async {
    await _runProtected(() async {
      user = await _repository.updateUser(name: name);
    });
  }

  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    await _runProtected(() async {
      await _repository.changePassword(
        oldPassword: oldPassword,
        newPassword: newPassword,
      );

      await _clearLocalSession(keepPreferences: true);
    });
  }

  Future<void> logout() async {
    final refreshToken = await _storage.readRefreshToken();
    await _repository.logout(refreshToken);
    await _clearLocalSession(keepPreferences: true);
    notifyListeners();
  }

  Future<void> handleSessionExpired() async {
    await _clearLocalSession(keepPreferences: true);
    notifyListeners();
  }

  void setRememberMe(bool value) {
    rememberMe = value;
    notifyListeners();
  }

  Future<void> setBiometricEnabled(bool value) async {
    biometricsEnabled = value;
    await _storage.setBiometricEnabled(value);
    notifyListeners();
  }

  Future<bool> canCheckBiometrics() async {
    try {
      return await _localAuth.canCheckBiometrics ||
          await _localAuth.isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  void registerActivity() {
    if (isAuthenticated) {
      _inactivityService.reset();
    }
  }

  Future<void> _applySession({
    required AuthTokens tokens,
    required bool rememberMe,
  }) async {
    await _storage.saveTokens(tokens, rememberMe: rememberMe);
    this.rememberMe = rememberMe;
    user = await _repository.getUser();
    _startInactivityTracking();
  }

  void _startInactivityTracking() {
    _inactivityService.start(() async {
      await logout();
    });
  }

  Future<bool> _authenticateWithBiometrics() async {
    try {
      final available = await canCheckBiometrics();
      if (!available) return false;

      return await _localAuth.authenticate(
        localizedReason: 'Підтвердіть вхід за допомогою біометрії',
        biometricOnly: false,
        persistAcrossBackgrounding: true,
      );
    } catch (_) {
      return false;
    }
  }

  Future<void> _clearLocalSession({required bool keepPreferences}) async {
    _inactivityService.stop();

    final remember =
    keepPreferences ? await _storage.readRememberMe() : false;
    final biometrics =
    keepPreferences ? await _storage.readBiometricEnabled() : false;

    await _storage.clear();

    if (keepPreferences) {
      await _storage.setRememberMe(remember);
      await _storage.setBiometricEnabled(biometrics);
    }

    user = null;
    errorMessage = null;
    isLoading = false;
  }

  Future<void> _runProtected(
      Future<void> Function() action, {
        bool silentLoading = false,
      }) async {
    errorMessage = null;

    if (!silentLoading) {
      isLoading = true;
      notifyListeners();
    }

    try {
      await action();
    } catch (e) {
      errorMessage = _readError(e);
      rethrow;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  String _readError(Object error) {
    final message = error.toString();
    if (message.contains('Exception:')) {
      return message.replaceAll('Exception:', '').trim();
    }
    return message;
  }
}