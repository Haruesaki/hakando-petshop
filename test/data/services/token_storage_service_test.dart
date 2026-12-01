import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hakando/data/services/token_storage_service.dart';
import 'package:hakando/domain/models/user_profile.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  test('saveToken, getToken, dan clearToken bekerja lewat FlutterSecureStorage',
      () async {
    final storage = TokenStorageService();

    expect(await storage.getToken(), isNull);

    await storage.saveToken('token-rahasia-123');
    expect(await storage.getToken(), 'token-rahasia-123');

    await storage.clearToken();
    expect(await storage.getToken(), isNull);
  });

  test('saveSession dengan rememberMe=false kedaluwarsa tepat setelah 12 jam',
      () async {
    var currentTime = DateTime.utc(2026, 12, 1, 8, 0, 0);
    final storage = TokenStorageService(nowProvider: () => currentTime);

    await storage.saveSession(token: 'temp-token', rememberMe: false);
    final session = await storage.getSession();

    expect(session, isNotNull);
    expect(session!.rememberMe, isFalse);
    expect(session.expiresAt, DateTime.utc(2026, 12, 1, 20, 0, 0));
    expect(await storage.isSessionExpiredLocally(), isFalse);

    currentTime = DateTime.utc(2026, 12, 1, 19, 59, 59);
    expect(await storage.isSessionExpiredLocally(), isFalse);

    currentTime = DateTime.utc(2026, 12, 1, 20, 0, 0);
    expect(await storage.isSessionExpiredLocally(), isTrue);
  });

  test('saveSession dengan rememberMe=true bersifat persisten dan menyimpan cache profil',
      () async {
    var currentTime = DateTime.utc(2026, 12, 1, 8, 0, 0);
    final storage = TokenStorageService(nowProvider: () => currentTime);

    await storage.saveSession(token: 'persist-token', rememberMe: true);
    await storage.saveCachedProfile(
      const UserProfile(
        name: 'Budi Santoso',
        email: 'budi@example.com',
        membershipLabel: 'Sahabat Hakando',
        pets: [PetItem(id: '1', name: 'Mochi', breed: 'Kucing Persia')],
      ),
    );

    currentTime = DateTime.utc(2026, 12, 30, 8, 0, 0);
    final session = await storage.getSession();
    final cached = await storage.getCachedProfile();

    expect(session, isNotNull);
    expect(session!.rememberMe, isTrue);
    expect(session.expiresAt, isNull);
    expect(await storage.isSessionExpiredLocally(), isFalse);
    expect(cached?.name, 'Budi Santoso');
    expect(cached?.email, 'budi@example.com');
    expect(cached?.pets.length, 1);

    await storage.clearToken();
    expect(await storage.getSession(), isNull);
    expect(await storage.getCachedProfile(), isNull);
  });
}
