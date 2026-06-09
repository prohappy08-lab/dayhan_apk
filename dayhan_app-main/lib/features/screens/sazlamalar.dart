import 'package:flutter/material.dart';
import 'package:second_project/features/views.dart';
import 'package:share_plus/share_plus.dart'; // Не забудь импортировать для кнопки "Поделиться"

class SazlamalarScreen extends StatefulWidget {
  const SazlamalarScreen({super.key});

  @override
  State<SazlamalarScreen> createState() => _SazlamalarScreenState();
}

class _SazlamalarScreenState extends State<SazlamalarScreen> {
  final ApiService _apiService = ApiService();
  late Future<String> _userPhoneFuture;

  @override
  void initState() {
    super.initState();
    _userPhoneFuture = _apiService.getCurrentUserNumber();
  }

  void _toggleLanguage() async {
    String newLang = AppConfig.currentLang == "tm" ? "ru" : "tm";
    await AppConfig.loadLanguage(newLang);
  }

  // Функция для шаринга приложения (Пункт 4)
  void _shareApp() async {
    // 1. Сразу делаем жесткий принт для проверки в Logcat
    debugPrint("=====> НАЖАТИЕ СРАБОТАЛО, СТАРТУЕМ ШЕРИНГ <=====");

    // 2. Пишем текст напрямую жесткой строкой БЕЗ использования AppConfig.tr
    // Это исключит падение, если в JSON что-то пошло не так
    final String shareText = AppConfig.currentLang == "tm"
        ? "Dayhan programmasyny ýükläp alyň we agrar söwdasyny aňsatlaşdyryň!\nhttps://dayhan.app/download"
        : "Скачивайте приложение Dayhan для удобной оптовой торговли сельхозпродукцией!\nhttps://dayhan.app/download";

    try {
      // 3. Вызываем плагин напрямую
      await Share.share(shareText);
    } catch (e) {
      debugPrint("=====> ОШИБКА ПЛАГИНА SHARE: $e");
    }
  }

  // Диалоговое окно выбора режима интернета (Пункт 2)
  void _showInternetModeDialog(ThemeData theme) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return ValueListenableBuilder<String>(
          valueListenable: AppConfig.internetModeNotifier,
          builder: (context, currentMode, child) {
            return AlertDialog(
              backgroundColor: theme.cardTheme.color,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              title: Text(
                AppConfig.tr("internet") ?? "Режим интернета",
                style: TextStyle(color: theme.textTheme.bodyLarge?.color),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RadioListTile<String>(
                    title: Text(AppConfig.tr("standart"), style: TextStyle(color: theme.textTheme.bodyLarge?.color)),
                    value: "standart",
                    groupValue: currentMode,
                    activeColor: Colors.green,
                    onChanged: (value) {
                      AppConfig.setInternetMode("standart");
                      Navigator.pop(context);
                    },
                  ),
                  RadioListTile<String>(
                    title: Text(AppConfig.tr("ekonom"), style: TextStyle(color: theme.textTheme.bodyLarge?.color)),
                    value: "ekonom",
                    groupValue: currentMode,
                    activeColor: Colors.green,
                    onChanged: (value) {
                      AppConfig.setInternetMode("ekonom");
                      Navigator.pop(context);
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildOptionsItem({
    required BuildContext context,
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    String trailing = "",
    bool showArrow = true, // Параметр для скрытия стрелочки > (Пункт 1)
  }) {
    final theme = Theme.of(context);
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.green.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: Colors.green, size: 22),
      ),
      title: Text(
        title,
        style: TextStyle(
          color: theme.textTheme.bodyLarge?.color,
          fontSize: 16,
          fontWeight: FontWeight.w500,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (trailing.isNotEmpty)
            Text(
              trailing,
              style: TextStyle(
                  color: theme.textTheme.bodySmall?.color?.withOpacity(0.6),
                  fontSize: 14
              ),
            ),
          if (showArrow) ...[
            const SizedBox(width: 8),
            const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
          ],
        ],
      ),
      onTap: onTap,
    );
  }

  Widget _buildSectionTitle(String title, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 25, 20, 12),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          color: theme.textTheme.bodySmall?.color?.withOpacity(0.5),
          fontSize: 12,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.3,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ValueListenableBuilder<String>(
      valueListenable: AppConfig.languageNotifier,
      builder: (context, lang, child) {
        // Дополнительно слушаем изменение режима интернета, чтобы trailing обновлялся мгновенно
        return ValueListenableBuilder<String>(
          valueListenable: AppConfig.internetModeNotifier,
          builder: (context, internetMode, child) {
            return FutureBuilder<String>(
              future: _userPhoneFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Scaffold(
                    body: Center(child: CircularProgressIndicator(color: Colors.green)),
                  );
                }

                final String userPhone = snapshot.data ?? "";

                return Scaffold(
                  backgroundColor: theme.scaffoldBackgroundColor,
                  drawer: Menu(userPhone: userPhone),
                  appBar: AppBar(
                    backgroundColor: Colors.green,
                    elevation: 0,
                    centerTitle: true,
                    title: Text(
                      AppConfig.tr("settings"),
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                    iconTheme: const IconThemeData(color: Colors.white),
                  ),
                  body: ListView(
                    physics: const BouncingScrollPhysics(),
                    children: [
                      _buildSectionTitle(AppConfig.tr("total_settings"), theme),
                      _buildSettingsCard(theme, [
                        _buildOptionsItem(
                          context: context,
                          icon: Icons.language,
                          title: AppConfig.tr("language"),
                          trailing: AppConfig.currentLang == "tm" ? "Türkmen" : "Русский",
                          onTap: _toggleLanguage,
                          showArrow: false, // Убрали стрелочку (Пункт 1)
                        ),
                        _buildDivider(theme),
                        _buildOptionsItem(
                          context: context,
                          icon: Icons.info_outline,
                          title: AppConfig.tr("version"),
                          trailing: "1.0.2",
                          onTap: () {},
                          showArrow: false, // Убрали стрелочку (Пункт 1)
                        ),
                        _buildDivider(theme),
                        _buildOptionsItem(
                          context: context,
                          icon: Icons.wifi,
                          title: AppConfig.tr("internet"),
                          trailing: AppConfig.tr(internetMode), // Показывает "Стандарт" или "Эконом"
                          onTap: () => _showInternetModeDialog(theme), // Открывает Alert (Пункт 2)
                        ),
                      ]),

                      _buildSectionTitle(AppConfig.tr("ex_settings"), theme),
                      _buildSettingsCard(theme, [
                        _buildOptionsItem(
                          context: context,
                          icon: Icons.share_outlined,
                          title: AppConfig.tr("send"),
                          onTap: _shareApp, // Вызывает шеринг (Пункт 4)
                        ),
                        _buildDivider(theme),
                        _buildOptionsItem(
                          context: context,
                          icon: Icons.help_outline,
                          title: AppConfig.tr("helper"),
                          trailing: AppConfig.tr("advice"),
                          onTap: () {
                            // Переход на экран инструкций (Пункт 5)
                            Navigator.push(context, MaterialPageRoute(builder: (context) => const InstrukciyaScreen()));
                          },
                        ),
                        _buildDivider(theme),
                        _buildOptionsItem(
                          context: context,
                          icon: Icons.gavel,
                          title: AppConfig.tr("policy"), // Правила / Düzgünnama
                          onTap: () {
                            // Переход на экран правил (Пункт 7)
                            Navigator.push(context, MaterialPageRoute(builder: (context) => const PrawilaScreen()));
                          },
                        ),
                        _buildDivider(theme),
                        _buildOptionsItem(
                          context: context,
                          icon: Icons.privacy_tip_outlined,
                          title: AppConfig.tr("hidden_policy"), // Политика конфиденциальности
                          onTap: () {
                            // Переход на экран политики конфиденциальности (Пункт 6)
                            Navigator.push(context, MaterialPageRoute(builder: (context) => const PolitikaKonfScreen()));
                          },
                        ),
                        _buildDivider(theme),
                        _buildOptionsItem(
                            context: context,
                            icon: Icons.alternate_email,
                            title: AppConfig.tr("for_contacting"),
                            trailing: "support@dayhan.app",
                            onTap: () {}
                        ),
                      ]),

                      const SizedBox(height: 40),
                      Center(
                        child: Text(
                          "Dayhan App © 2026",
                          style: TextStyle(
                              color: theme.textTheme.bodySmall?.color?.withOpacity(0.4),
                              fontSize: 12
                          ),
                        ),
                      ),
                      const SizedBox(height: 30),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildSettingsCard(ThemeData theme, List<Widget> children) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 15),
      color: theme.cardTheme.color,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      elevation: 0,
      child: Column(children: children),
    );
  }

  Widget _buildDivider(ThemeData theme) {
    return Divider(height: 1, indent: 55, endIndent: 15, color: theme.dividerColor.withOpacity(0.1));
  }
}