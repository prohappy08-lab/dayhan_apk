import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppConfig {
  static const String productionBaseUrl = "http://5.180.42.145";
  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');

  static String get _defaultBaseUrl {
    final configuredUrl = _envBaseUrl.trim();
    if (configuredUrl.isNotEmpty) return configuredUrl;
    return productionBaseUrl;
  }

  static String normalizeBaseUrl(String url) {
    return url.trim().replaceFirst(RegExp(r'/+$'), '');
  }

  static String baseUrl = normalizeBaseUrl(_defaultBaseUrl);

  static List<String> get apiBaseUrlCandidates {
    final candidates = <String>[
      baseUrl,
      _defaultBaseUrl,
      productionBaseUrl,
    ];
    final seen = <String>{};
    return candidates
        .map(normalizeBaseUrl)
        .where((url) => url.isNotEmpty && seen.add(url))
        .toList();
  }

  static const String registrationAdminPhone = "+99362365795";
  static String smsRegistrationPhone = "+99372150851";
  static String smsRegistrationText = "DAYHAN";
  static const String ownerPhone = "+99364300191";
  static String currentLang = "tm";
  static Map<String, String> _localizedStrings = {};

  // Уведомление для обновления UI при смене языка или роли
  static ValueNotifier<String> languageNotifier = ValueNotifier("tm");

  // Переключатель и уведомления для режима интернета (Пункт 2)
  static ValueNotifier<String> internetModeNotifier = ValueNotifier("standart");

  // Геттер для быстрой проверки текущего режима ("standart" или "ekonom")
  static String get internetMode => internetModeNotifier.value;

  // Списки номеров, которые теперь могут приходить с сервера
  static List<String> adminNumbers = [registrationAdminPhone];
  static List<String> ownerNumbers = [ownerPhone];

  // Методы проверки прав доступа
  static String normalizePhone(String phone) {
    final rawPhone = phone.trim();
    if (rawPhone.isEmpty) return "";

    String digitsOnly = rawPhone.replaceAll(RegExp(r'\D'), '');
    if (digitsOnly.isEmpty) return "";

    if (digitsOnly.startsWith('00')) {
      digitsOnly = digitsOnly.substring(2);
    }

    if (digitsOnly.length == 8) {
      return '+993$digitsOnly';
    }

    if (rawPhone.startsWith('+') || digitsOnly.startsWith('993')) {
      return '+$digitsOnly';
    }

    return digitsOnly;
  }
  static bool isAdmin(String phone) => adminNumbers.map(normalizePhone).contains(normalizePhone(phone));
  static bool isOwner(String phone) => ownerNumbers.map(normalizePhone).contains(normalizePhone(phone));
  static bool isUser(String phone) => !isAdmin(phone) && !isOwner(phone);

  /// Инициализация настроек (Язык + Режим интернета) при старте приложения
  /// Этот метод нужно вызвать один раз в функции main() до runApp()
  static Future<void> initSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Восстанавливаем сохраненный язык или берем "tm" по умолчанию
      String savedLang = prefs.getString('selected_lang') ?? "tm";
      await loadLanguage(savedLang);

      // Восстанавливаем сохраненный режим интернета или берем "standart"
      String savedMode = prefs.getString('internet_mode') ?? "standart";
      internetModeNotifier.value = savedMode;
    } catch (e) {
      debugPrint("Ошибка инициализации настроек: $e");
    }
  }

  static Future<void> loadLanguage(String langCode) async {
    try {
      String jsonString = await rootBundle.loadString('assets/lang/$langCode.json');
      Map<String, dynamic> jsonMap = json.decode(jsonString);
      _localizedStrings = jsonMap.map((key, value) => MapEntry(key, value.toString()));

      currentLang = langCode;
      languageNotifier.value = langCode;

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('selected_lang', langCode);
    } catch (e) {
      debugPrint("Ошибка загрузки языка: $e");
    }
  }

  /// Метод для изменения режима интернета с сохранением в память устройства
  static Future<void> setInternetMode(String mode) async {
    try {
      internetModeNotifier.value = mode;

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('internet_mode', mode);
    } catch (e) {
      debugPrint("Ошибка сохранения режима интернета: $e");
    }
  }

  static String tr(String key) => _localizedStrings[key] ?? key;

  static void updateTranslations(Map<String, dynamic> newData) {
    newData.forEach((key, value) {
      _localizedStrings[key] = value.toString();
    });
    languageNotifier.value = currentLang;
  }
}
