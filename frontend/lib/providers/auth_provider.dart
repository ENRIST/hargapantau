import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../models/user_model.dart';
import '../repositories/auth_repository.dart';

/// Provider autentikasi: mengelola status sesi JWT, role pengguna, dan reaksi 401.
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._repository);

  final AuthRepository _repository;

  UserModel? _user;
  bool _isInitializing = true;
  bool _isLoading = false;
  String? _errorMessage;
  String? _sessionNotice;

  UserModel? get user => _user;
  bool get isAuthenticated => _user != null;
  bool get isInitializing => _isInitializing;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get sessionNotice => _sessionNotice;
  String? get role => _user?.role;
  bool get isAdmin => _user?.isAdmin ?? false;
  bool get isWarga => _user?.isWarga ?? false;

  /// Memulihkan sesi login jika token tersimpan di storage lokal.
  Future<void> initialize() async {
    _isInitializing = true;
    notifyListeners();

    try {
      final token = await _repository.getStoredToken();
      if (token != null && token.isNotEmpty) {
        _user = await _repository.fetchMe();
      }
    } catch (_) {
      await _repository.clearToken();
      _user = null;
    } finally {
      _isInitializing = false;
      notifyListeners();
    }
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _sessionNotice = null;
    notifyListeners();

    try {
      final authToken = await _repository.login(
        email: email,
        password: password,
      );
      _user = authToken.user;
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.detailedMessage;
      return false;
    } catch (_) {
      _errorMessage = 'Gagal masuk. Silakan coba lagi.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> register({
    required String nama,
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _sessionNotice = null;
    notifyListeners();

    try {
      await _repository.register(
        nama: nama,
        email: email,
        password: password,
      );
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.detailedMessage;
      return false;
    } catch (_) {
      _errorMessage = 'Pendaftaran gagal. Silakan coba lagi.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    await _repository.clearToken();
    _user = null;
    _errorMessage = null;
    _sessionNotice = null;
    notifyListeners();
  }

  /// Dipanggil otomatis oleh interceptor Dio saat menerima HTTP 401 (FR-05).
  void handleUnauthorized() {
    if (_user == null && !_isInitializing) return;
    _user = null;
    _isInitializing = false;
    _sessionNotice = 'Sesi login Anda telah berakhir. Silakan masuk kembali.';
    notifyListeners();
  }

  void clearMessages() {
    _errorMessage = null;
    _sessionNotice = null;
    notifyListeners();
  }
}
