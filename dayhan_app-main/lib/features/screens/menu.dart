import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:second_project/features/views.dart';

class Menu extends StatelessWidget {
  final String userPhone;

  const Menu({super.key, required this.userPhone});

  @override
  Widget build(BuildContext context) {
    // Проверяем роли один раз при построении
    final bool isAdmin = AppConfig.isAdmin(userPhone);
    final bool isOwner = AppConfig.isOwner(userPhone);

    final themeProvider = Provider.of<ThemeProvider>(context);
    final theme = Theme.of(context);

    // Получаем текущий путь для выделения активного пункта
    final String currentRoute = GoRouterState.of(context).uri.toString();

    return ValueListenableBuilder<String>(
      valueListenable: AppConfig.languageNotifier,
      builder: (context, lang, child) {
        return Drawer(
          child: Column(
            children: [
              // Шапка
              _buildHeader(themeProvider, userPhone),

              // Список пунктов
              Expanded(
                child: Container(
                  color: theme.scaffoldBackgroundColor,
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                    children: [
                      _buildItem(context, Icons.home_outlined, AppConfig.tr("menu_home"), "/home", currentRoute),

                      // Твои исходные рабочие иконки (оставили без изменений):
                      _buildItem(context, Icons.grass, AppConfig.tr("menu_vegetables"), "/gko", currentRoute),
                      _buildItem(context, Icons.kebab_dining, AppConfig.tr("menu_meat"), "/eto", currentRoute),
                      _buildItem(context, Icons.agriculture, AppConfig.tr("menu_seeds"), "/toh", currentRoute),

                      _buildItem(context, Icons.list_alt_rounded, AppConfig.tr("menu_add_ads"), "/bil", currentRoute),

                      const Divider(height: 30, thickness: 1),

                      if (isAdmin || isOwner)
                        _buildItem(
                            context,
                            Icons.ads_click,
                            AppConfig.tr("admin_panel"),
                            "/admin_panel",
                            currentRoute,
                            color: Colors.orange
                        ),

                      if (isOwner)
                        _buildItem(
                            context,
                            Icons.admin_panel_settings,
                            AppConfig.tr("owner_panel"),
                            "/owner_panel",
                            currentRoute,
                            color: Colors.redAccent
                        ),

                      _buildItem(context, Icons.settings_outlined, AppConfig.tr("settings"), "/saz", currentRoute),

                      // Новая логика безопасности: если номера нет — перенаправляем на /login, если есть — в чат /hab
                      _buildItem(
                          context,
                          Icons.message_outlined,
                          AppConfig.tr("contact_with_admin"),
                          userPhone.isEmpty ? "/login" : "/hab",
                          currentRoute
                      ),

                      // Если телефон пустой, показываем вход
                      if (userPhone.isEmpty)
                        _buildItem(context, Icons.login_outlined, AppConfig.tr("menu_registration"), "/login", currentRoute),
                    ],
                  ),
                ),
              ),

              // Версия приложения в футере
              Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: Text(
                  "v 1.0.2",
                  style: TextStyle(color: theme.textTheme.bodySmall?.color?.withOpacity(0.4), fontSize: 12),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeader(ThemeProvider themeProvider, String phone) {
    final bool isAuthorized = phone.isNotEmpty;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.only(top: 60, bottom: 20, left: 20, right: 20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.green, Color(0xFF1B5E20)],
        ),
      ),
      child: Builder(
        builder: (context) {
          return Column(
            children: [
              // Логотип
              Container(
                width: 110,
                height: 110,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10, spreadRadius: 1)
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: Transform.scale(
                  scale: 1.7,
                  alignment: const Alignment(0.0, -0.2),
                  child: Image.asset('assets/images/d_logo.png', fit: BoxFit.contain),
                ),
              ),
              const SizedBox(height: 12),

              // Текстовое название (показывается только ГОСТЮ)
              if (!isAuthorized)
                const Text(
                  "Dayhan App",
                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                ),

              // Маленькая кнопка профиля (показывается только АВТОРИЗОВАННОМУ пользователю)
              // НОМЕР ТЕЛЕФОНА ОТСЮДА УБРАН ПОЛНОСТЬЮ
              if (isAuthorized)
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: SizedBox(
                    height: 32, // Задаем компактную высоту для кнопки
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white54, width: 1), // Исправили на рабочий белый цвет
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                      icon: const Icon(Icons.person_outline, size: 16),
                      label: Text(
                        AppConfig.tr("profile_title"), // Ключ из локализации ("Профиль" / "Profil")
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                      ),
                      onPressed: () { // Исправили onTap на onPressed
                        Navigator.pop(context); // Сначала закрываем Drawer
                        context.go('/profile'); // Переходим на твой экран профиля
                      },
                    ),
                  ),
                ),

              const SizedBox(height: 12),

              // Переключатель темы
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      themeProvider.isDarkMode ? Icons.dark_mode : Icons.light_mode,
                      color: Colors.white70,
                      size: 16,
                    ),
                    const SizedBox(width: 4),
                    Switch.adaptive(
                      value: themeProvider.isDarkMode,
                      activeColor: Colors.orangeAccent,
                      onChanged: (value) => themeProvider.toggleTheme(value),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildItem(
      BuildContext context,
      IconData icon,
      String title,
      String path,
      String currentRoute,
      {Color color = Colors.green}
      ) {
    final bool isActive = currentRoute == path;
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        color: isActive ? color.withOpacity(0.1) : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
      ),
      child: ListTile(
        leading: Icon(icon, color: isActive ? color : color.withOpacity(0.7)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
            color: isActive ? color : theme.textTheme.bodyLarge?.color,
          ),
        ),
        onTap: () {
          Navigator.pop(context); // Сначала закрываем Drawer
          if (currentRoute != path) {
            context.go(path); // Затем переходим
          }
        },
      ),
    );
  }
}