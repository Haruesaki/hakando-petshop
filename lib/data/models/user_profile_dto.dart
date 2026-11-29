import '../../domain/models/user_profile.dart';

/// DTO untuk mem-parsing respons JSON dari endpoint GET /api/profile.
class UserProfileDto {
  const UserProfileDto({
    required this.name,
    required this.email,
    this.phone,
    this.avatarUrl,
    this.address,
    this.city,
    this.province,
  });

  final String name;
  final String email;
  final String? phone;
  final String? avatarUrl;
  final String? address;
  final String? city;
  final String? province;

  factory UserProfileDto.fromJson(Map<String, dynamic> json) {
    // Menangani variasi struktur pembungkus respons Laravel (root / data / data.user / data.profile).
    final root = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : json;

    final userMap = root['user'] is Map<String, dynamic>
        ? root['user'] as Map<String, dynamic>
        : root;

    final profileMap = userMap['profile'] is Map<String, dynamic>
        ? userMap['profile'] as Map<String, dynamic>
        : (root['profile'] is Map<String, dynamic>
            ? root['profile'] as Map<String, dynamic>
            : userMap);

    String? pickString(List<dynamic> candidates) {
      for (final value in candidates) {
        if (value != null && value.toString().trim().isNotEmpty) {
          return value.toString().trim();
        }
      }
      return null;
    }

    final rawAvatar = pickString([
      profileMap['avatar_url'],
      userMap['avatar_url'],
      profileMap['avatar'],
      userMap['avatar'],
    ]);

    return UserProfileDto(
      name: pickString([
            profileMap['full_name'],
            userMap['name'],
            profileMap['name'],
          ]) ??
          'Pengguna Hakando',
      email: pickString([userMap['email'], profileMap['email']]) ?? '',
      phone: pickString([profileMap['phone'], userMap['phone']]),
      avatarUrl: _resolveAvatarUrl(rawAvatar),
      address: pickString([profileMap['address'], userMap['address']]),
      city: pickString([profileMap['city'], userMap['city']]),
      province: pickString([profileMap['province'], userMap['province']]),
    );
  }

  static String? _resolveAvatarUrl(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    if (raw.startsWith('http://') || raw.startsWith('https://')) return raw;
    final cleanPath = raw.startsWith('/') ? raw.substring(1) : raw;
    return 'https://mola.forloop.my.id/storage/$cleanPath';
  }

  UserProfile toDomain({required List<PetItem> existingPets}) {
    return UserProfile(
      name: name,
      email: email,
      membershipLabel: 'Sahabat Hakando',
      pets: existingPets,
      phone: phone,
      avatarUrl: avatarUrl,
      address: address,
      city: city,
      province: province,
    );
  }
}