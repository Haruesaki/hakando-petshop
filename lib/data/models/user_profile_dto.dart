import '../../domain/models/user_profile.dart';
import '../services/api_config.dart';

/// DTO untuk mem-parsing respons JSON dari endpoint GET /api/profile.
class UserProfileDto {
  const UserProfileDto({
    required this.name,
    required this.email,
    this.role = 'customer',
    this.phone,
    this.avatarUrl,
    this.address,
    this.city,
    this.province,
  });

  final String name;
  final String email;
  final String role;
  final String? phone;
  final String? avatarUrl;
  final String? address;
  final String? city;
  final String? province;

  factory UserProfileDto.fromJson(Map<String, dynamic> json) {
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

    final email = pickString([userMap['email'], profileMap['email']]) ?? '';
    final isAdminFlag = userMap['is_admin'] == true ||
        userMap['is_admin'] == 1 ||
        root['is_admin'] == true;
    final parsedRole = pickString([
          userMap['role'],
          profileMap['role'],
          root['role'],
        ]) ??
        (isAdminFlag || email.toLowerCase().startsWith('admin@')
            ? 'admin'
            : 'customer');

    return UserProfileDto(
      name: pickString([
            profileMap['full_name'],
            userMap['name'],
            profileMap['name'],
          ]) ??
          'Pengguna Hakando',
      email: email,
      role: parsedRole,
      phone: pickString([profileMap['phone'], userMap['phone']]),
      avatarUrl: ApiConfig.resolveStorageUrl(rawAvatar),
      address: pickString([profileMap['address'], userMap['address']]),
      city: pickString([profileMap['city'], userMap['city']]),
      province: pickString([profileMap['province'], userMap['province']]),
    );
  }

  UserProfile toDomain({required List<PetItem> existingPets}) {
    final isAdminRole = role.toLowerCase() == 'admin' ||
        email.toLowerCase().startsWith('admin@');
    return UserProfile(
      name: name,
      email: email,
      role: role,
      membershipLabel: isAdminRole ? 'Admin Toko' : 'Sahabat Hakando',
      pets: existingPets,
      phone: phone,
      avatarUrl: avatarUrl,
      address: address,
      city: city,
      province: province,
    );
  }
}