/// Model data pengguna (warga atau admin) dari endpoint `/api/v1/auth/*`.
class UserModel {
  const UserModel({
    required this.id,
    required this.nama,
    required this.email,
    required this.role,
    required this.createdAt,
  });

  final int id;
  final String nama;
  final String email;
  final String role;
  final DateTime createdAt;

  bool get isAdmin => role == 'admin';
  bool get isWarga => role == 'warga';

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: (json['id'] as num).toInt(),
      nama: (json['nama'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      role: (json['role'] ?? 'warga').toString(),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

/// Model respons login berisi token JWT dan profil pengguna.
class AuthTokenModel {
  const AuthTokenModel({
    required this.accessToken,
    required this.tokenType,
    required this.expiresIn,
    required this.user,
  });

  final String accessToken;
  final String tokenType;
  final int expiresIn;
  final UserModel user;

  factory AuthTokenModel.fromJson(Map<String, dynamic> json) {
    return AuthTokenModel(
      accessToken: (json['access_token'] ?? '').toString(),
      tokenType: (json['token_type'] ?? 'bearer').toString(),
      expiresIn: (json['expires_in'] as num?)?.toInt() ?? 86400,
      user: UserModel.fromJson(json['user'] as Map<String, dynamic>),
    );
  }
}
