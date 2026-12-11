import '../core/api_client.dart';
import '../models/user_model.dart';

/// Repository autentikasi: register, login JWT, profil aktif, dan sesi token.
class AuthRepository {
  AuthRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<UserModel> register({
    required String nama,
    required String email,
    required String password,
  }) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      '/auth/register',
      data: {
        'nama': nama.trim(),
        'email': email.trim(),
        'password': password,
      },
    );
    return UserModel.fromJson(response.data!);
  }

  Future<AuthTokenModel> login({
    required String email,
    required String password,
  }) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      '/auth/login',
      data: {
        'email': email.trim(),
        'password': password,
      },
    );
    final authToken = AuthTokenModel.fromJson(response.data!);
    await _apiClient.saveToken(authToken.accessToken);
    return authToken;
  }

  Future<UserModel> fetchMe() async {
    final response = await _apiClient.get<Map<String, dynamic>>('/auth/me');
    return UserModel.fromJson(response.data!);
  }

  Future<String?> getStoredToken() => _apiClient.readToken();

  Future<void> clearToken() => _apiClient.clearToken();
}
