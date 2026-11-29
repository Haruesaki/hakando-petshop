import 'user_profile_dto.dart';

/// DTO untuk respons JSON dari endpoint POST /api/login.
class AuthResponse {
  const AuthResponse({
    required this.token,
    this.user,
  });

  final String token;
  final UserProfileDto? user;

  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    final data = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : json;

    final token = (data['token'] ??
            data['access_token'] ??
            json['token'] ??
            json['access_token'] ??
            '')
        .toString()
        .trim();

    UserProfileDto? parsedUser;
    if (data['user'] is Map<String, dynamic> ||
        json['user'] is Map<String, dynamic>) {
      parsedUser = UserProfileDto.fromJson(json);
    }

    return AuthResponse(token: token, user: parsedUser);
  }
}