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

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'breed': breed,
      };

  factory PetItem.fromJson(Map<String, dynamic> json) {
    return PetItem(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      breed: (json['breed'] ?? '').toString(),
    );
  }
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

  Map<String, dynamic> toJson() => {
        'name': name,
        'email': email,
        'membership_label': membershipLabel,
        'pets': pets.map((pet) => pet.toJson()).toList(),
        'phone': phone,
        'avatar_url': avatarUrl,
        'address': address,
        'city': city,
        'province': province,
        'has_unread_notification': hasUnreadNotification,
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final rawPets = json['pets'];
    final parsedPets = rawPets is List
        ? rawPets
            .whereType<Map<String, dynamic>>()
            .map(PetItem.fromJson)
            .toList()
        : const <PetItem>[];

    return UserProfile(
      name: (json['name'] ?? 'Pengguna Hakando').toString(),
      email: (json['email'] ?? '').toString(),
      membershipLabel:
          (json['membership_label'] ?? 'Sahabat Hakando').toString(),
      pets: parsedPets,
      phone: json['phone']?.toString(),
      avatarUrl: json['avatar_url']?.toString(),
      address: json['address']?.toString(),
      city: json['city']?.toString(),
      province: json['province']?.toString(),
      hasUnreadNotification: json['has_unread_notification'] as bool? ?? true,
    );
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