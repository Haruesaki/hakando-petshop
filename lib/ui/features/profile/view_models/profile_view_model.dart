import 'package:flutter/foundation.dart';

import '../../../../domain/models/user_profile.dart';

class ProfileViewModel extends ChangeNotifier {
  ProfileViewModel({String? initialEmail})
      : _profile = UserProfile(
          name: 'Siti Rahma',
          email: (initialEmail != null && initialEmail.trim().isNotEmpty)
              ? initialEmail.trim()
              : 'siti.rahma@email.com',
          membershipLabel: 'Sahabat Hakando',
          hasUnreadNotification: true,
          pets: const [
            PetItem(id: '1', name: 'Mochi', breed: 'Kucing Persia'),
            PetItem(id: '2', name: 'Bobi', breed: 'Anjing Pudel'),
          ],
        );

  UserProfile _profile;
  UserProfile get profile => _profile;

  int _selectedNavIndex = 3; 
  int get selectedNavIndex => _selectedNavIndex;

  void selectNavTab(int index) {
    if (_selectedNavIndex == index) return;
    _selectedNavIndex = index;
    notifyListeners();
  }

  void markNotificationsRead() {
    if (!_profile.hasUnreadNotification) return;
    _profile = _profile.copyWith(hasUnreadNotification: false);
    notifyListeners();
  }

  void addPet({required String name, required String breed}) {
    final trimmedName = name.trim();
    final trimmedBreed = breed.trim();
    if (trimmedName.isEmpty || trimmedBreed.isEmpty) return;

    final updatedPets = List<PetItem>.from(_profile.pets)
      ..add(
        PetItem(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          name: trimmedName,
          breed: trimmedBreed,
        ),
      );
    _profile = _profile.copyWith(pets: updatedPets);
    notifyListeners();
  }
}