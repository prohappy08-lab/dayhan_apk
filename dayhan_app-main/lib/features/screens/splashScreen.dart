import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:second_project/features/views.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;

  // Динамический текст состояния
  String _statusMessage = "...";

  @override
  void initState() {
    super.initState();
    // Твоя плавная анимация логотипа
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _fadeAnimation = CurvedAnimation(parent: _controller, curve: Curves.easeIn);

    _controller.forward();
    _initializeApp();
  }

  // Основной метод инициализации
  Future<void> _initializeApp() async {
    final apiService = ApiService();
    final startTime = DateTime.now();

    try {
      // 1. Загрузка языка (приоритет №1)
      final prefs = await SharedPreferences.getInstance();
      final String savedLang = prefs.getString('selected_lang') ?? 'tm';
      await AppConfig.loadLanguage(savedLang);

      // 2. Проверка интернет-соединения
      bool hasNoInternet = false;
      try {
        final List<ConnectivityResult> connectivityResult = await Connectivity().checkConnectivity();
        hasNoInternet = connectivityResult.contains(ConnectivityResult.none) || connectivityResult.isEmpty;
      } catch (netError) {
        debugPrint("Ошибка плагина сети: $netError");
        hasNoInternet = false;
      }

      if (hasNoInternet) {
        // --- СЦЕНАРИЙ: ИНТЕРНЕТА НЕТ ---
        setState(() {
          _statusMessage = AppConfig.currentLang == "tm"
              ? "Internet birikmesini barlaň..."
              : "Исправьте подключение к интернету...";
        });

        // Ждем ровно 15 секунд
        await Future.delayed(const Duration(seconds: 15));

        // Делаем финальную быструю перепроверку перед показом алерта
        final List<ConnectivityResult> reCheck = await Connectivity().checkConnectivity();
        final bool stillNoInternet = reCheck.contains(ConnectivityResult.none) || reCheck.isEmpty;

        if (stillNoInternet) {
          // Если интернета всё ещё нет — показываем диалоговое окно
          if (mounted) {
            _showNoInternetDialog();
          }
          return; // Прерываем метод, дальше не идем
        }

        // Если за 15 секунд интернет чудом появился — проваливаемся в блок успешного входа
      }

      // --- СЦЕНАРИЙ: ИНТЕРНЕТ ЕСТЬ ---
      setState(() {
        _statusMessage = AppConfig.currentLang == "tm"
            ? "Internet birikmesi durnukly"
            : "Интернет подключен стабильно";
      });

      // Параллельно подгружаем кэш бэкенда
      await Future.wait([
        apiService.fetchRemoteConfig().timeout(const Duration(seconds: 3)),
        apiService.getCurrentUserNumber(),
      ]).onError((error, stackTrace) {
        debugPrint("Ошибка загрузки данных: $error");
        return [];
      });

      // Считаем время и выдерживаем паузу ровно до 8 секунд
      final elapsed = DateTime.now().difference(startTime);
      if (elapsed < const Duration(seconds: 8)) {
        await Future.delayed(const Duration(seconds: 8) - elapsed);
      }

      if (!mounted) return;
      // Успешный переход на главную
      context.go('/home');

    } catch (e) {
      debugPrint("Критическая ошибка инициализации: $e");
      // В случае непредвиденного бага держим паузу 3 секунды и пускаем на главную
      await Future.delayed(const Duration(seconds: 3));
      if (mounted) context.go('/home');
    }
  }

  // Функция вызова всплывающего окна (Alert)
  void _showNoInternetDialog() {
    showDialog(
      context: context,
      barrierDismissible: false, // Юзер не сможет закрыть окно, кликнув мимо него
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          title: Row(
            children: [
              const Icon(Icons.wifi_off, color: Colors.redAccent),
              const SizedBox(width: 10),
              Text(
                AppConfig.currentLang == "tm" ? "Torda näsazlyk" : "Ошибка сети",
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: Text(
            AppConfig.currentLang == "tm"
                ? "Internet birikmesini barlaň we täzeden synanyşyň."
                : "Исправьте интернет соединение для продолжения работы.",
            style: const TextStyle(fontSize: 15),
          ),
          actions: [
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF1B4314),
                textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              onPressed: () {
                Navigator.pop(context); // Закрываем сам алерт
                setState(() {
                  _statusMessage = "...";
                });
                _initializeApp(); // Запускаем проверку заново по кругу!
              },
              child: Text(AppConfig.currentLang == "tm" ? "Täzeden" : "Заново"),
            ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const Color brandGreen = Color(0xFF1B4314);

    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F9),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Твой исходный контейнер с логотипом
              Container(
                width: 280,
                height: 280,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.06),
                      blurRadius: 25,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: Transform.scale(
                  scale: 1.8,
                  alignment: const Alignment(0.0, -0.2),
                  child: Image.asset(
                    'assets/images/d_logo.png',
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              const SizedBox(height: 50),

              // Крутилка загрузки
              const SizedBox(
                width: 45,
                height: 45,
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(brandGreen),
                  strokeWidth: 3.5,
                  backgroundColor: Colors.black12,
                ),
              ),
              const SizedBox(height: 30),

              // Текст состояния сети
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: Text(
                  _statusMessage,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: brandGreen,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}