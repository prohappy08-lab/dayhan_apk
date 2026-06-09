import 'package:second_project/features/app_config.dart';

class UserRole {
  static const String adminNumber = "+99362365795";
  static const String ownerNumber = "+99364300191";

  static bool isAdmin(String phoneNumber) =>
      AppConfig.normalizePhone(phoneNumber) == adminNumber;

  static bool isOwner(String phoneNumber) =>
      AppConfig.normalizePhone(phoneNumber) == ownerNumber;
}
