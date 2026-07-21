import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

// Импорты твоих моделей и настроек
import 'package:second_project/features/views.dart';

class ApiService {
  static const String _phoneKey = 'user_phone';
  static const Duration _configRequestTimeout = Duration(seconds: 2);

  // Используем baseUrl из AppConfig
  final Dio dio = Dio(BaseOptions(
    baseUrl: AppConfig.baseUrl,
    connectTimeout: const Duration(seconds: 5),
  ));

  // --- ОНЛАЙН КОНФИГУРАЦИЯ И ЛОКАЛИЗАЦИЯ ---

  Future<void> fetchRemoteConfig() async {
    try {
      Map<String, dynamic>? data;
      String? resolvedApiUrl;
      for (final baseUrl in AppConfig.apiBaseUrlCandidates) {
        data = await _fetchConfigFrom(baseUrl);
        if (data == null) continue;
        resolvedApiUrl = await _resolveApiUrl(data, baseUrl);
        break;
      }

      if (data == null || resolvedApiUrl == null) {
        debugPrint("Backend settings API is unavailable");
        return;
      }

      if (data['admin_numbers'] != null) {
          AppConfig.adminNumbers = {
            AppConfig.registrationAdminPhone,
            ...List<String>.from(data['admin_numbers']),
          }.map(AppConfig.normalizePhone).where((phone) => phone.isNotEmpty).toSet().toList();
        }
        if (data['owner_numbers'] != null) {
          AppConfig.ownerNumbers = {
            AppConfig.ownerPhone,
            ...List<String>.from(data['owner_numbers']),
          }.map(AppConfig.normalizePhone).where((phone) => phone.isNotEmpty).toSet().toList();
        }
        if (data['sms_registration_phone'] != null) {
          final smsPhone = AppConfig.normalizePhone(data['sms_registration_phone'].toString());
          if (smsPhone.isNotEmpty) {
            AppConfig.smsRegistrationPhone = smsPhone;
          }
        }
        if (data['sms_registration_text'] != null) {
          final smsText = data['sms_registration_text'].toString().trim();
          if (smsText.isNotEmpty) {
            AppConfig.smsRegistrationText = smsText;
          }
        }

        AppConfig.baseUrl = resolvedApiUrl;
        dio.options.baseUrl = resolvedApiUrl;

        if (data['translations'] != null && data['translations'][AppConfig.currentLang] != null) {
          AppConfig.updateTranslations(data['translations'][AppConfig.currentLang]);
        }

        debugPrint("Конфигурация успешно обновлена онлайн");
      }
    } catch (e) {
      debugPrint("Ошибка обновления удаленной конфигурации: $e");
    }
  }

  // --- БАЗОВЫЕ МЕТОДЫ (AUTH & STORAGE) ---

  Future<String> getCurrentUserNumber() async {
    final prefs = await SharedPreferences.getInstance();
    return AppConfig.normalizePhone(prefs.getString(_phoneKey) ?? "");
  }

  Future<Map<String, dynamic>?> _fetchConfigFrom(String baseUrl) async {
    try {
      final normalizedBaseUrl = _normalizeBaseUrl(baseUrl);
      final response = await http
          .get(Uri.parse('$normalizedBaseUrl/settings/'))
          .timeout(_configRequestTimeout);

      if (response.statusCode != 200) {
        debugPrint("Backend config $normalizedBaseUrl/status=${response.statusCode}");
        return null;
      }

      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (e) {
      debugPrint("Backend config unavailable ($baseUrl): $e");
    }

    return null;
  }

  Future<String> _resolveApiUrl(Map<String, dynamic> data, String sourceBaseUrl) async {
    final sourceUrl = _normalizeBaseUrl(sourceBaseUrl);
    final apiUrl = _normalizeBaseUrl(data['api_url']?.toString() ?? "");

    if (apiUrl.isEmpty || apiUrl == sourceUrl) {
      return sourceUrl;
    }

    final apiConfig = await _fetchConfigFrom(apiUrl);
    if (apiConfig != null) {
      return apiUrl;
    }

    debugPrint("Backend api_url unavailable ($apiUrl), keeping $sourceUrl");
    return sourceUrl;
  }

  String _normalizeBaseUrl(String url) {
    return AppConfig.normalizeBaseUrl(url);
  }

  String _fileName(String path) {
    final parts = path.split(RegExp(r'[\\/]'));
    return parts.isNotEmpty ? parts.last : 'product.jpg';
  }

  Map<String, dynamic> _productFormFields(Product product, String userNumber) {
    return {
      "name": product.name,
      "price": product.price.toString(),
      "description": product.description,
      "category": product.category.name,
      "location": product.location,
      "user_number": userNumber,
    };
  }

  String _primaryAdminPhone() {
    final admins = AppConfig.adminNumbers
        .map(AppConfig.normalizePhone)
        .where((phone) => phone.isNotEmpty)
        .toList();
    if (admins.isNotEmpty) return admins.first;
    return AppConfig.normalizePhone(AppConfig.registrationAdminPhone);
  }

  Future<void> saveUserLogin(String phoneNumber) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_phoneKey, AppConfig.normalizePhone(phoneNumber));
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_phoneKey);
    debugPrint("Logout: ulanyjy ulgamdan çykdy");
  }

  // --- МЕТОДЫ ДЛЯ ТОВАРОВ (PRODUCTS) ---

  Future<bool> addProduct(Product product, List<String> filePaths) async {
    try {
      final String userNumber = await getCurrentUserNumber();
      final files = filePaths.where((path) => path.isNotEmpty).take(5).toList();
      final dataMap = _productFormFields(product, userNumber);

      if (files.isNotEmpty) {
        dataMap["image"] = await MultipartFile.fromFile(files.first, filename: _fileName(files.first));
      }

      FormData formData = FormData.fromMap(dataMap);
      for (final path in files.skip(1)) {
        formData.files.add(
          MapEntry("images", await MultipartFile.fromFile(path, filename: _fileName(path))),
        );
      }

      final response = await dio.post("/products", data: formData);
      return response.statusCode == 201;
    } catch (e) {
      debugPrint("API Error (addProduct): $e");
      return false;
    }
  }

  /// МЕТОД ДЛЯ ОБНОВЛЕНИЯ / РЕДАКТИРОВАНИЯ ДАННЫХ ТОВАРА
  Future<bool> updateProduct(Product product, List<String> filePaths) async {
    try {
      final String userNumber = await getCurrentUserNumber();
      final files = filePaths.where((path) => path.isNotEmpty).take(5).toList();

      Map<String, dynamic> dataMap = _productFormFields(product, userNumber);
      dataMap["existing_images"] = jsonEncode(product.images.take(5).toList());

      FormData formData = FormData.fromMap(dataMap);
      for (final path in files) {
        formData.files.add(
          MapEntry("new_images", await MultipartFile.fromFile(path, filename: _fileName(path))),
        );
      }

      final response = await dio.put("/products/${product.id}", data: formData);

      return response.statusCode == 200 || response.statusCode == 204;
    } catch (e) {
      debugPrint("API Error (updateProduct): $e");
      return false;
    }
  }

  Future<List<Product>> fetchProducts({
    AppCategory? category,
    int page = 1,
    int limit = 10,
  }) async {
    try {
      Map<String, dynamic> query = {"_page": page, "_limit": limit};
      if (category != null && category != AppCategory.hemmesi) {
        query["category"] = category.name;
      }

      final response = await dio.get("/products", queryParameters: query);
      if (response.statusCode == 200) {
        List data = response.data;
        return data.map((json) => Product.fromJson(json)).toList();
      }
      return [];
    } catch (e) {
      debugPrint("API Error (fetchProducts): $e");
      return [];
    }
  }

  Future<List<Product>> myProductsFetch({
    AppCategory? category,
    int page = 1,
    int limit = 10,
  }) async {
    try {
      final String phone = await getCurrentUserNumber();
      Map<String, dynamic> query = {
        "_page": page,
        "_limit": limit,
        "user_number": phone,
      };

      if (category != null && category != AppCategory.hemmesi) {
        query["category"] = category.name;
      }

      final response = await dio.get("/products", queryParameters: query);
      if (response.statusCode == 200) {
        List data = response.data;
        return data.map((json) => Product.fromJson(json)).toList();
      }
      return [];
    } catch (e) {
      debugPrint('API Error (myProductsFetch): $e');
      return [];
    }
  }

  Future<bool> deleteProduct(String productId) async {
    try {
      final response = await dio.delete("/products/$productId");
      return response.statusCode == 200 || response.statusCode == 204;
    } catch (e) {
      debugPrint("API Error (deleteProduct): $e");
      return false;
    }
  }

  // --- СИСТЕМА ИЗБРАННОГО ---

  Future<List<String>> getFavoriteIds() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getStringList('favorites') ?? [];
    } catch (e) {
      debugPrint("Избранное не удалось загрузить: $e");
      return [];
    }
  }

  Future<void> toggleLike(String productId) async {
    final prefs = await SharedPreferences.getInstance();
    List<String> favorites = prefs.getStringList('favorites') ?? [];
    favorites.contains(productId) ? favorites.remove(productId) : favorites.add(productId);
    await prefs.setStringList('favorites', favorites);
  }

  Future<bool> isLiked(String productId) async {
    final prefs = await SharedPreferences.getInstance();
    List<String> favorites = prefs.getStringList('favorites') ?? [];
    return favorites.contains(productId);
  }

  // --- АВТОРИЗАЦИЯ И ПОМОЩЬ ---

  Future<Map<String, dynamic>?> checkPhonesAuthStatus(String phone) async {
    try {
      final response = await dio.get(
        '/auth/check',
        queryParameters: {'phone': AppConfig.normalizePhone(phone)},
      );
      if (response.statusCode == 200) return response.data;
    } catch (e) {
      debugPrint("Server SMS barlagynda ýalňyşlyk: $e");
    }
    return null;
  }

  Future<Map<String, dynamic>?> startSmsRegistration(String phone) async {
    try {
      final response = await dio.post(
        '/auth/register',
        data: {'phone': AppConfig.normalizePhone(phone)},
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        return Map<String, dynamic>.from(response.data);
      }
    } catch (e) {
      debugPrint("Phone registration error: $e");
    }
    return null;
  }

  Future<Map<String, dynamic>?> registerPhoneAfterSms(String phone) async {
    return startSmsRegistration(phone);
  }

  Future<void> makeCall(String phoneNumber) async {
    final Uri launchUri = Uri(scheme: 'tel', path: phoneNumber);
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri);
    } else {
      debugPrint("Jaň edip bolmady: $phoneNumber");
    }
  }

  // --- РЕКЛАМА И БАННЕРЫ ---

  Future<List<String>> getBanners({String? slotPrefix}) async {
    try {
      final Map<String, String> allBanners = await getAllBanners();

      if (slotPrefix != null) {
        final filteredUrls = allBanners.entries
            .where((entry) => entry.key.startsWith(slotPrefix) && entry.value.isNotEmpty)
            .map((entry) => entry.value)
            .toList();

        if (filteredUrls.isNotEmpty) return filteredUrls;
      } else {
        final allUrls = allBanners.values.where((url) => url.isNotEmpty).toList();
        if (allUrls.isNotEmpty) return allUrls;
      }

      return [];
    } catch (e) {
      debugPrint("Фильтрация баннеров локально не удалась: $e");
      return [
        "https://images.unsplash.com/photo-1500651230702-0e2d8a49d4ad?w=800",
        "https://images.unsplash.com/photo-1464226184884-fa280b87c399?w=800",
      ];
    }
  }

  // --- МЕТОДЫ ДЛЯ АДМИН-ПАНЕЛИ (ADMIN & ADS) ---

  Future<bool> uploadBanner(String slotKey, String filePath) async {
    try {
      FormData formData = FormData.fromMap({
        "slot_key": slotKey,
        "image": await MultipartFile.fromFile(
            filePath,
            filename: "${slotKey}_${DateTime.now().millisecondsSinceEpoch}.jpg"
        ),
      });

      final response = await dio.post(
        "/banners/upload",
        data: formData,
        onSendProgress: (sent, total) {
          debugPrint("Загрузка: ${(sent / total * 100).toStringAsFixed(0)}%");
        },
      );

      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      debugPrint("Ошибка загрузки баннера ($slotKey): $e");
      return false;
    }
  }

  Future<bool> deleteBanner(String slotKey) async {
    try {
      final response = await dio.delete("/banners/clear/$slotKey");
      return response.statusCode == 200 || response.statusCode == 204;
    } catch (e) {
      debugPrint("Ошибка удаления баннера: $e");
      return false;
    }
  }

  Stream<List<Map<String, String>>> getMockAdminChatsStream() {
    return Stream.periodic(const Duration(seconds: 5), (_) {
      return [
        {"name": "Admin", "lastMsg": "Salam", "phone": AppConfig.registrationAdminPhone},
        {"name": "Merjen", "lastMsg": "Tohumlar haçan geler?", "phone": "+99365554433"},
      ];
    });
  }

  // --- МЕТОДЫ ДЛЯ ПАНЕЛИ ВЛАДЕЛЬЦА (OWNER DASHBOARD) ---

  // --- ONLINE CHAT WITH ADMIN ---

  Future<List<Map<String, dynamic>>> fetchChatMessages({
    required String userPhone,
    String? adminPhone,
  }) async {
    try {
      final response = await dio.get(
        "/chat/messages",
        queryParameters: {
          "user_phone": AppConfig.normalizePhone(userPhone),
          "admin_phone": AppConfig.normalizePhone(adminPhone ?? _primaryAdminPhone()),
        },
      );

      if (response.statusCode == 200 && response.data is List) {
        return List<Map<String, dynamic>>.from(
          response.data.map((item) => Map<String, dynamic>.from(item)),
        );
      }
    } catch (e) {
      debugPrint("Chat messages load error: $e");
    }
    return [];
  }

  Future<bool> sendChatMessage({
    required String userPhone,
    required String senderPhone,
    required String text,
    String? adminPhone,
  }) async {
    try {
      final response = await dio.post(
        "/chat/messages",
        data: {
          "user_phone": AppConfig.normalizePhone(userPhone),
          "admin_phone": AppConfig.normalizePhone(adminPhone ?? _primaryAdminPhone()),
          "sender_phone": AppConfig.normalizePhone(senderPhone),
          "text": text.trim(),
        },
      );
      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      debugPrint("Chat send error: $e");
      return false;
    }
  }

  Stream<List<Map<String, dynamic>>> getChatMessagesStream({
    required String userPhone,
    String? adminPhone,
  }) async* {
    yield await fetchChatMessages(userPhone: userPhone, adminPhone: adminPhone);
    yield* Stream.periodic(const Duration(seconds: 3)).asyncMap(
      (_) => fetchChatMessages(userPhone: userPhone, adminPhone: adminPhone),
    );
  }

  Future<List<Map<String, dynamic>>> fetchAdminChats({String? adminPhone}) async {
    try {
      final currentPhone = AppConfig.normalizePhone(adminPhone ?? await getCurrentUserNumber());
      final response = await dio.get(
        "/chat/conversations",
        queryParameters: {"admin_phone": currentPhone.isNotEmpty ? currentPhone : _primaryAdminPhone()},
      );

      if (response.statusCode == 200 && response.data is List) {
        return List<Map<String, dynamic>>.from(
          response.data.map((item) => Map<String, dynamic>.from(item)),
        );
      }
    } catch (e) {
      debugPrint("Admin chats load error: $e");
    }
    return [];
  }

  Stream<List<Map<String, dynamic>>> getAdminChatsStream() async* {
    yield await fetchAdminChats();
    yield* Stream.periodic(const Duration(seconds: 5)).asyncMap((_) => fetchAdminChats());
  }

  Future<Map<String, dynamic>> getOwnerDashboardData() async {
    try {
      final response = await http.get(Uri.parse('${AppConfig.baseUrl}/owner/dashboard'));

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Ошибка загрузки данных панели');
      }
    } catch (e) {
      return {
        'admins': AppConfig.adminNumbers,
        'maintenance_mode': false,
        'base_url': AppConfig.baseUrl,
        'stats': {'active_users': 0}
      };
    }
  }

  Future<void> updateGlobalSetting(String key, dynamic value) async {
    try {
      final response = await http.post(
        Uri.parse('${AppConfig.baseUrl}/owner/update-setting'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'key': key,
          'value': value,
          'owner_phone': await getCurrentUserNumber(),
        }),
      );

      if (response.statusCode != 200) {
        throw Exception('Сервер отклонил изменения');
      }
    } catch (e) {
      debugPrint("Ошибка ApiService (updateGlobalSetting): $e");
      rethrow;
    }
  }

  Future<Map<String, String>> getAllBanners() async {
    try {
      final response = await http.get(Uri.parse('${AppConfig.baseUrl}/api/banners/'));

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        return data.map((key, value) => MapEntry(key, value.toString()));
      } else {
        throw Exception('Не удалось загрузить баннеры');
      }
    } catch (e) {
      debugPrint("Ошибка при получении баннеров: $e");
      return {
        "slot_home_1": "", "slot_home_2": "", "slot_home_3": "",
        "home_banner_1": "", "home_banner_2": "", "home_banner_3": "",
        "gok_banner_1": "", "gok_banner_2": "",
        "et_banner_1": "", "et_banner_2": "",
        "tohum_banner_1": "", "tohum_banner_2": "",
        "slot_gok_1": "", "slot_gok_2": "",
        "slot_et_1": "", "slot_et_2": "",
        "slot_tohum_1": "", "slot_tohum_2": "",
      };
    }
  }
}
