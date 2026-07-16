import 'package:flutter/foundation.dart';

enum UserRole { uye, misafir, personel, danisma }

/// Uygulama açık olduğu sürece seçilen rolü tutan istemci oturumu.
class UserSession {
  UserSession._();

  static final ValueNotifier<UserRole?> roleNotifier =
      ValueNotifier<UserRole?>(null);
  static final ValueNotifier<bool> authenticationNotifier =
      ValueNotifier<bool>(false);

  static UserRole? get role => roleNotifier.value;
  static bool get isAuthenticated => authenticationNotifier.value;

  static void selectRole(UserRole role) {
    roleNotifier.value = role;
  }

  static void startAuthenticatedSession(UserRole role) {
    roleNotifier.value = role;
    authenticationNotifier.value = true;
  }

  static void setAuthenticated(bool value) {
    authenticationNotifier.value = value;
  }

  static void clear() {
    roleNotifier.value = null;
    authenticationNotifier.value = false;
  }
}
