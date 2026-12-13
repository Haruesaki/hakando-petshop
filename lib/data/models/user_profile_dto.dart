import '../../domain/models/user_profile.dart';
import '../services/api_config.dart';
import 'api_parsing.dart';

/// DTO untuk mem-parsing respons JSON dari endpoint GET/PUT /api/profile.
class UserProfileDto {
  const UserProfileDto({
    required this.name,
    required this.email,
    this.role = 'customer',
    this.phone,
    this.gender,
    this.birthDate,
    this.avatarUrl,
    this.address,
    this.city,
    this.province,
    this.postalCode,
  });

  final String name;
  final String email;
  final String role;
  final String? phone;
  final String? gender;
  final String? birthDate;
  final String? avatarUrl;
  final String? address;
  final String? city;
  final String? province;
  final String? postalCode;

  factory UserProfileDto.fromJson(Map<String, dynamic> json) {
    // Menangani variasi struktur pembungkus respons Laravel (root / data / data.user / data.profile).
    final root = unwrapDataMap(json);
    final userMap = _asStringDynamicMap(root['user']) ?? root;
    final profileMap =
        _asStringDynamicMap(userMap['profile']) ??
        _asStringDynamicMap(root['profile']) ??
        userMap;

    final rawAvatar = pickNonEmptyString([
      profileMap['avatar_url'],
      userMap['avatar_url'],
      profileMap['avatar'],
      userMap['avatar'],
    ]);

    final email = pickNonEmptyString([userMap['email'], profileMap['email']]) ?? '';
    final isAdminFlag = userMap['is_admin'] == true ||
        userMap['is_admin'] == 1 ||
        root['is_admin'] == true;
    final parsedRole = pickNonEmptyString([
          userMap['role'],
          profileMap['role'],
          root['role'],
        ]) ??
        (isAdminFlag || email.toLowerCase().startsWith('admin@')
            ? 'admin'
            : 'customer');

    return UserProfileDto(
      name: pickNonEmptyString([
            profileMap['full_name'],
            userMap['name'],
            profileMap['name'],
          ]) ??
          'Pengguna Hakando',
      email: email,
      role: parsedRole,
      phone: pickNonEmptyString([profileMap['phone'], userMap['phone']]),
      gender: pickNonEmptyString([profileMap['gender'], userMap['gender']]),
      birthDate:
          pickNonEmptyString([profileMap['birth_date'], userMap['birth_date']]),
      avatarUrl: ApiConfig.resolveStorageUrl(rawAvatar),
      address: pickNonEmptyString([profileMap['address'], userMap['address']]),
      city: pickNonEmptyString([profileMap['city'], userMap['city']]),
      province:
          pickNonEmptyString([profileMap['province'], userMap['province']]),
      postalCode: pickNonEmptyString(
          [profileMap['postal_code'], userMap['postal_code']]),
    );
  }

  static Map<String, dynamic>? _asStringDynamicMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return <String, dynamic>{
        for (final entry in value.entries) entry.key.toString(): entry.value,
      };
    }
    return null;
  }

  UserProfile toDomain({required List<PetItem> existingPets}) {
    final normalizedRole = role.trim().toLowerCase();
    final isAdminRole = normalizedRole == 'admin' ||
        normalizedRole == 'superadmin' ||
        normalizedRole == 'staff' ||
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