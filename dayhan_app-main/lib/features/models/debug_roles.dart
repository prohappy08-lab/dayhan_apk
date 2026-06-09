import 'package:flutter/material.dart';
import 'package:second_project/features/views.dart';

/// ТЕХНИЧЕСКИЙ КЛАСС ДЛЯ СМЕНЫ НОМЕРА БЕЗ ИЗМЕНЕНИЯ UI
class DebugRoleSwitcher {
  static final ApiService _apiService = ApiService();

  /// Вызови этот метод в main.dart перед runApp(), чтобы сменить номер
  /// Допустимые значения: 'admin', 'owner', 'fake'
  static Future<void> setRole(String role) async {
    String phoneToSet;

    switch (role) {
      case 'admin':
      // Устанавливает первый номер из списка админов (из сервера или конфига)
        phoneToSet = AppConfig.adminNumbers.isNotEmpty
            ? AppConfig.adminNumbers.first
            : AppConfig.registrationAdminPhone; // Запасной вариант
        break;
      case 'owner':
        phoneToSet = AppConfig.ownerNumbers.isNotEmpty
            ? AppConfig.ownerNumbers.first
            : AppConfig.ownerPhone;
        break;
      case 'fake':
      default:
        phoneToSet = "+99360000000"; // Тестовый номер
        break;
    }

    await _apiService.saveUserLogin(phoneToSet);
    debugPrint("------------------------------------------");
    debugPrint("DEBUG: Номер изменен на $phoneToSet ($role)");
    debugPrint("------------------------------------------");
  }
}
