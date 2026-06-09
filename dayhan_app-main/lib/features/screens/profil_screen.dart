import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:second_project/features/views.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final themeProvider = Provider.of<ThemeProvider>(context);
    final ApiService apiService = ApiService();

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.green,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
          onPressed: () => context.go('/home'), // Возврат на главную
        ),
        title: Text(
          AppConfig.tr("profile_title"),
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: FutureBuilder<String>(
        future: apiService.getCurrentUserNumber(),
        builder: (context, snapshot) {
          final String userPhone = snapshot.data ?? "";

          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              children: [
                // 1. Верхний блок с аватаром и номером телефона
                _buildUserCard(theme, userPhone),

                const SizedBox(height: 20),

                // 2. Список опций профиля
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  child: Container(
                    decoration: BoxDecoration(
                      color: theme.cardTheme.color,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Column(
                      children: [
                        _buildProfileItem(
                          icon: Icons.list_alt_rounded,
                          title: AppConfig.tr("menu_add_ads"), // Мои объявления
                          onTap: () => context.go('/bil'),
                          theme: theme,
                        ),
                        const Divider(height: 1, thickness: 0.5),
                        _buildProfileItem(
                          icon: Icons.settings_outlined,
                          title: AppConfig.tr("settings"), // Настройки
                          onTap: () => context.go('/saz'),
                          theme: theme,
                        ),
                        const Divider(height: 1, thickness: 0.5),

                        // Строка быстрой смены темы с полной локализацией
                        ListTile(
                          leading: Icon(
                              themeProvider.isDarkMode ? Icons.dark_mode : Icons.light_mode,
                              color: Colors.green
                          ),
                          title: Text(
                            themeProvider.isDarkMode
                                ? AppConfig.tr("theme_dark")
                                : AppConfig.tr("theme_light"),
                            style: TextStyle(color: theme.textTheme.bodyLarge?.color, fontWeight: FontWeight.w500),
                          ),
                          trailing: Switch.adaptive(
                            value: themeProvider.isDarkMode,
                            activeColor: Colors.orangeAccent,
                            onChanged: (value) => themeProvider.toggleTheme(value),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 35),

                // 3. Кнопка выхода из аккаунта с полной локализацией
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  child: SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.redAccent.withOpacity(0.1),
                        elevation: 0,
                        foregroundColor: Colors.redAccent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: const BorderSide(color: Colors.redAccent, width: 1),
                        ),
                      ),
                      icon: const Icon(Icons.logout_rounded, size: 20),
                      label: Text(
                        AppConfig.tr("logout_button"), // Переведенный текст кнопки
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      onPressed: () => _showLogoutDialog(context),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // Карточка юзера вверху страницы
  Widget _buildUserCard(ThemeData theme, String phone) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 5),
          )
        ],
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 45,
            backgroundColor: Colors.green.withOpacity(0.15),
            child: const Icon(Icons.person, size: 50, color: Colors.green),
          ),
          const SizedBox(height: 15),
          Text(
            phone.isNotEmpty ? phone : "+993 ...",
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: theme.textTheme.bodyLarge?.color,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            "ID: ${phone.hashCode.toString().substring(0, 6)}",
            style: TextStyle(fontSize: 13, color: theme.textTheme.bodySmall?.color?.withOpacity(0.6)),
          ),
        ],
      ),
    );
  }

  // Вспомогательный виджет для пунктов меню профиля
  Widget _buildProfileItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    required ThemeData theme,
  }) {
    return ListTile(
      leading: Icon(icon, color: Colors.green),
      title: Text(
        title,
        style: TextStyle(
          color: theme.textTheme.bodyLarge?.color,
          fontWeight: FontWeight.w500,
        ),
      ),
      trailing: Icon(Icons.arrow_forward_ios_rounded, size: 16, color: theme.textTheme.bodySmall?.color?.withOpacity(0.5)),
      onTap: onTap,
    );
  }

  // Полностью локализованное диалоговое окно подтверждения выхода
  void _showLogoutDialog(BuildContext context) {
    final ApiService apiService = ApiService(); // Создаем экземпляр сервиса

    showDialog(
      context: context,
      barrierDismissible: false, // Пользователь должен выбрать действие
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          title: Text(AppConfig.tr("logout_dialog_title")),
          content: Text(AppConfig.tr("logout_dialog_content")),
          actions: [
            TextButton(
              child: Text(AppConfig.tr("dialog_no"), style: const TextStyle(color: Colors.grey)),
              onPressed: () => Navigator.pop(context),
            ),
            TextButton(
              child: Text(AppConfig.tr("dialog_yes"), style: const TextStyle(color: Colors.redAccent)),
              onPressed: () async {
                // 1. Стираем сессию/номер телефона из памяти девайса через ApiService
                await apiService.logout();

                // 2. Закрываем диалоговое окно подтверждения
                if (!context.mounted) return;
                Navigator.pop(context);

                // 3. Сбрасываем стек роутера и отправляем строго на страницу авторизации
                context.go('/login');
              },
            ),
          ],
        );
      },
    );
  }
}