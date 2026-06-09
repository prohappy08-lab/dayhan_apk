import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:second_project/features/views.dart';

void main() async {
  // 1. Инициализация привязок Flutter
  WidgetsFlutterBinding.ensureInitialized();

  // 2. Инициализация локальных настроек приложения (Язык + Режим интернета)
  // Этот метод сам подтянет SharedPreferences внутри AppConfig
  await AppConfig.initSettings();

  // 3. Загрузка онлайн-конфигураций (админы, URL, переводы из Django)
  // Это позволит приложению узнать актуальный адрес сервера и списки админов
  final apiService = ApiService();
  await apiService.fetchRemoteConfig();

  runApp(
    ChangeNotifierProvider(
      create: (_) => ThemeProvider(),
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      routerConfig: MyGoRouter,
      themeMode: themeProvider.themeMode,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.green,
        brightness: Brightness.light,
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: const ColorScheme.dark(
          primary: Colors.green,
          surface: Color(0xFF1B241D),
          background: Color(0xFF141B15),
          onPrimary: Colors.white,
          onSurface: Color(0xFFE2E2E2),
        ),
        scaffoldBackgroundColor: const Color(0xFF141B15),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1B241D),
          foregroundColor: Color(0xFFE2E2E2),
          elevation: 0,
        ),
        cardTheme: CardThemeData(
          color: const Color(0xFF232D25),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: Colors.green.withOpacity(0.15)),
          ),
        ),
        drawerTheme: const DrawerThemeData(
          backgroundColor: Color(0xFF141B15),
          elevation: 0,
        ),
        textTheme: const TextTheme(
          bodyLarge: TextStyle(color: Color(0xFFE2E2E2)),
          bodyMedium: TextStyle(color: Color(0xFFD1D1D1)),
        ),
      ),
    );
  }
}