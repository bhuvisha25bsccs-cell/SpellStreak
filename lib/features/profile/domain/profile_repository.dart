import '../../auth/domain/auth_account.dart';
import 'child_profile.dart';

abstract interface class ProfileRepository {
  Future<List<AuthAccount>> linkedChildren(AuthAccount guardian);
  Future<ChildProfile> loadProfile({
    required AuthAccount requester,
    required String targetAccountId,
  });
  Future<void> saveProfile({
    required AuthAccount requester,
    required ChildProfile profile,
  });
}

class ProfilePermissionException implements Exception {
  const ProfilePermissionException(this.message);

  final String message;

  @override
  String toString() => message;
}
