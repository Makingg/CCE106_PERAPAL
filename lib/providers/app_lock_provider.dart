import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/widgets.dart';
import 'package:local_auth/local_auth.dart';

import '../services/app_settings_service.dart';
import '../services/auth_service.dart';

// Controls setup, lock, lifecycle, PIN attempts, and biometric unlock state.
class AppLockProvider extends ChangeNotifier with WidgetsBindingObserver {
  AppLockProvider({AuthService? authService, AppSettingsService? settingsService})
      : _authService = authService ?? AuthService(),
        _settingsService = settingsService ?? AppSettingsService();

  final AuthService _authService;
  final AppSettingsService _settingsService;
  final LocalAuthentication _localAuth = LocalAuthentication();

  bool _isLoading = true;
  bool _hasPin = false;
  bool _isLocked = true;
  bool _biometricEnabled = false;
  bool _isSaving = false;
  String? _errorMessage;
  String _enteredPin = '';
  int _wrongAttempts = 0;
  DateTime? _lockedUntil;

  bool get isLoading => _isLoading;
  bool get hasPin => _hasPin;
  bool get isLocked => _isLocked;
  bool get biometricEnabled => _biometricEnabled;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;
  String get enteredPin => _enteredPin;
  int get wrongAttempts => _wrongAttempts;
  Duration get remainingLockTime {
    final until = _lockedUntil;
    if (until == null) return Duration.zero;
    final remaining = until.difference(DateTime.now());
    return remaining.isNegative ? Duration.zero : remaining;
  }

  Future<void> initialize() async {
    WidgetsBinding.instance.addObserver(this);
    _isLoading = true;
    notifyListeners();

    try {
      _hasPin = await _authService.hasPin();
      _isLocked = _hasPin;
      _biometricEnabled = await _authService.biometricEnabled();
    } catch (_) {
      _errorMessage = 'Could not restore your app lock settings.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> completeSetup({
    required String pin,
    required bool enableBiometric,
    required String homeCurrency,
  }) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _authService.savePin(pin, biometricEnabled: enableBiometric);
      await _settingsService.setHomeCurrency(homeCurrency);
      _hasPin = true;
      _isLocked = false;
      _biometricEnabled = enableBiometric;
      _enteredPin = '';
      return true;
    } on FirebaseException catch (error) {
      _errorMessage = _firebaseMessage(error);
      return false;
    } catch (_) {
      _errorMessage = 'Could not complete setup. Please try again.';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  void addPinDigit(String digit) {
    if (_enteredPin.length >= 4 || remainingLockTime > Duration.zero) return;
    _enteredPin += digit;
    notifyListeners();
  }

  void removePinDigit() {
    if (_enteredPin.isNotEmpty) {
      _enteredPin = _enteredPin.substring(0, _enteredPin.length - 1);
      notifyListeners();
    }
  }

  Future<bool> submitPin() async {
    if (_enteredPin.length != 4) return false;
    if (remainingLockTime > Duration.zero) return false;

    final valid = await _authService.verifyPin(_enteredPin);
    if (valid) {
      _wrongAttempts = 0;
      _lockedUntil = null;
      _enteredPin = '';
      _isLocked = false;
      notifyListeners();
      return true;
    }

    _wrongAttempts += 1;
    _enteredPin = '';
    if (_wrongAttempts >= 5) {
      _lockedUntil = DateTime.now().add(const Duration(seconds: 30));
    }
    notifyListeners();
    return false;
  }

  Future<bool> unlockWithBiometrics() async {
    if (!_biometricEnabled) return false;

    try {
      final supported = await _localAuth.canCheckBiometrics;
      final isDeviceSupported = await _localAuth.isDeviceSupported();
      if (!supported || !isDeviceSupported) return false;

      final authenticated = await _localAuth.authenticate(
        localizedReason: 'Unlock PeraPal',
        biometricOnly: true,
        persistAcrossBackgrounding: false,
      );
      if (authenticated) {
        _wrongAttempts = 0;
        _lockedUntil = null;
        _enteredPin = '';
        _isLocked = false;
        notifyListeners();
      }
      return authenticated;
    } catch (_) {
      _errorMessage = 'Biometric unlock failed. Use your PIN instead.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> setBiometricEnabled(bool enabled) async {
    try {
      await _authService.setBiometricEnabled(enabled);
      _biometricEnabled = enabled;
      notifyListeners();
      return true;
    } catch (_) {
      _errorMessage = 'Could not update biometric settings.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> verifyCurrentPin(String pin) async {
    try {
      return await _authService.verifyPin(pin);
    } catch (_) {
      _errorMessage = 'Could not verify your PIN.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> changePin(String pin) async {
    try {
      await _authService.savePin(pin, biometricEnabled: _biometricEnabled);
      return true;
    } catch (_) {
      _errorMessage = 'Could not change your PIN.';
      notifyListeners();
      return false;
    }
  }

  Future<void> clearSetup() async {
    await _authService.clearCredentials();
    _hasPin = false;
    _isLocked = false;
    _biometricEnabled = false;
    _enteredPin = '';
    _wrongAttempts = 0;
    _lockedUntil = null;
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden) {
      if (_hasPin) {
        _isLocked = true;
        _enteredPin = '';
        notifyListeners();
      }
    }
  }

  String _firebaseMessage(dynamic error) {
    if (error is FirebaseException) {
      if (error.code == 'permission-denied') {
        return 'You do not have permission to save settings.';
      }
      if (error.code == 'unavailable' || error.code == 'network-request-failed') {
        return 'No connection. Check your internet and retry.';
      }
    }
    return 'Could not save setup. Please try again.';
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
