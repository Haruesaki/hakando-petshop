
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
    this.hasUnreadNotification = true,
  });

  final String name;
  final String email;
  final String membershipLabel;
  final List<PetItem> pets;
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
    bool? hasUnreadNotification,
  }) {
    return UserProfile(
      name: name ?? this.name,
      email: email ?? this.email,
      membershipLabel: membershipLabel ?? this.membershipLabel,
      pets: pets ?? this.pets,
      hasUnreadNotification:
          hasUnreadNotification ?? this.hasUnreadNotification,
    );
  }
}