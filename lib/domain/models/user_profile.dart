/// Model data hewan peliharaan milik pengguna.
class PetItem {
  const PetItem({
    required this.id,
    required this.name,
    required this.breed,
  });

  final String id;
  final String name;
  final String breed;
}

class UserProfile {
  const UserProfile({
    required this.name,
    required this.email,
    required this.membershipLabel,
    required this.pets,
    this.phone,
    this.avatarUrl,
    this.address,
    this.city,
    this.province,
    this.hasUnreadNotification = true,
  });

  final String name;
  final String email;
  final String membershipLabel;
  final List<PetItem> pets;
  final String? phone;
  final String? avatarUrl;
  final String? address;
  final String? city;
  final String? province;
  final bool hasUnreadNotification;

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'HK';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  UserProfile copyWith({
    String? name,
    String? email,
    String? membershipLabel,
    List<PetItem>? pets,
    String? phone,
    String? avatarUrl,
    String? address,
    String? city,
    String? province,
    bool? hasUnreadNotification,
  }) {
    return UserProfile(
      name: name ?? this.name,
      email: email ?? this.email,
      membershipLabel: membershipLabel ?? this.membershipLabel,
      pets: pets ?? this.pets,
      phone: phone ?? this.phone,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      address: address ?? this.address,
      city: city ?? this.city,
      province: province ?? this.province,
      hasUnreadNotification:
          hasUnreadNotification ?? this.hasUnreadNotification,
    );
  }
}