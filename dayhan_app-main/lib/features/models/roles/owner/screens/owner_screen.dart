import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:second_project/features/views.dart';

class OwnerPanel extends StatefulWidget {
  const OwnerPanel({super.key});

  @override
  State<OwnerPanel> createState() => _OwnerPanelState();
}

class _OwnerPanelState extends State<OwnerPanel> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final ApiService _apiService = ApiService();

  // Future для загрузки всех данных с сервера
  late Future<Map<String, dynamic>> _ownerData;
  final TextEditingController _urlController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadData(); // Инициализация загрузки данных

    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) setState(() {});
    });
  }

  void _loadData() {
    setState(() {
      _ownerData = _apiService.getOwnerDashboardData(); // Запрос к серверу
    });
  }

  // Универсальный метод для обновления настроек на сервере
  @override
  void dispose() {
    _tabController.dispose();
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _updateOnServer(String key, dynamic value) async {
    try {
      await _apiService.updateGlobalSetting(key, value);
      _loadData(); // Перезагружаем UI после успеха
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Данные на сервере обновлены"), backgroundColor: Colors.green),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Ошибка сервера: $e"), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.grey[50], // Светлый фон, как ты просил
      appBar: AppBar(
        leading: IconButton(
            onPressed: () => context.go('/home'),
            icon: const Icon(Icons.arrow_back_ios, color: Colors.white)
        ),
        backgroundColor: Colors.green[800],
        centerTitle: true,
        title: const Text(
            "OWNER PANEL",
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 2)
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.orangeAccent,
          indicatorWeight: 4,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          tabs: [
            Tab(icon: const Icon(Icons.security), text: AppConfig.tr("manage_admins_title")),
            Tab(icon: const Icon(Icons.settings_suggest), text: AppConfig.tr("system_settings")),
            Tab(icon: const Icon(Icons.insights), text: AppConfig.tr("analytics")),
          ],
        ),
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _ownerData,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Colors.green));
          }
          if (snapshot.hasError) {
            return Center(child: Text("Ошибка загрузки данных: ${snapshot.error}"));
          }

          final data = snapshot.data!;
          final admins = List<String>.from(data['admins'] ?? []);
          final bool isMaintenance = data['maintenance_mode'] ?? false;
          _urlController.text = data['base_url'] ?? AppConfig.baseUrl;

          return TabBarView(
            controller: _tabController,
            children: [
              _buildAdminList(admins),
              _buildSystemSettings(isMaintenance, theme),
              _buildAnalytics(data['stats'] ?? {}, theme),
            ],
          );
        },
      ),
      // Исправленный FAB (без ошибки child)
      floatingActionButton: _tabController.index == 0
          ? FloatingActionButton.extended(
        backgroundColor: Colors.green[700],
        onPressed: () => _addAdminDialog(),
        icon: const Icon(Icons.person_add, color: Colors.white),
        label: const Text("ADMIN", style: TextStyle(color: Colors.white)),
      )
          : null,
    );
  }

  // --- СВЕТЛЫЙ UI КАРТОЧЕК ---

  Widget _buildAdminList(List<String> admins) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 10),
      itemCount: admins.length,
      itemBuilder: (context, index) => Card(
        margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        elevation: 2,
        child: ListTile(
          leading: const CircleAvatar(backgroundColor: Colors.green, child: Icon(Icons.person, color: Colors.white)),
          title: Text(admins[index], style: const TextStyle(fontWeight: FontWeight.bold)),
          trailing: IconButton(
            icon: const Icon(Icons.remove_circle_outline, color: Colors.redAccent),
            onPressed: () => _updateOnServer('remove_admin', admins[index]),
          ),
        ),
      ),
    );
  }

  Widget _buildSystemSettings(bool isMaintenance, ThemeData theme) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          decoration: BoxDecoration(
            color: isMaintenance ? Colors.red.withOpacity(0.05) : Colors.white,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: isMaintenance ? Colors.red : Colors.grey[300]!),
          ),
          child: SwitchListTile(
            title: const Text("Maintenance Mode", style: TextStyle(fontWeight: FontWeight.bold)),
            subtitle: const Text("Закрыть доступ к приложению для всех"),
            value: isMaintenance,
            activeColor: Colors.red,
            onChanged: (val) => _updateOnServer('maintenance_mode', val),
          ),
        ),
        const SizedBox(height: 25),
        TextField(
          controller: _urlController,
          decoration: InputDecoration(
            labelText: "API Base URL",
            prefixIcon: const Icon(Icons.link),
            suffixIcon: IconButton(
              icon: const Icon(Icons.save, color: Colors.green),
              onPressed: () => _updateOnServer('base_url', _urlController.text),
            ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            filled: true,
            fillColor: Colors.white,
          ),
        ),
      ],
    );
  }

  Widget _buildAnalytics(Map<String, dynamic> stats, ThemeData theme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Row(
            children: [
              _buildStatCard("Users", "${stats['total_users'] ?? 0}", Icons.people, Colors.blue),
              _buildStatCard("Active", "${stats['active_now'] ?? 0}", Icons.bolt, Colors.orange),
            ],
          ),
          const SizedBox(height: 15),
          _buildStatCard("Revenue", "${stats['revenue'] ?? '0'} TMT", Icons.monetization_on, Colors.green, expanded: false),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color, {bool expanded = true}) {
    final card = Card(
        elevation: 3,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Icon(icon, color: color, size: 30),
              const SizedBox(height: 10),
              Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              Text(title, style: const TextStyle(color: Colors.grey, fontSize: 12)),
            ],
          ),
        ),
    );

    return expanded ? Expanded(child: card) : card;
  }

  void _addAdminDialog() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppConfig.tr("add_admin_btn")),
        content: TextField(controller: controller, keyboardType: TextInputType.phone, decoration: const InputDecoration(hintText: "+9936...")),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(AppConfig.tr("cancel"))),
          ElevatedButton(
            onPressed: () {
              _updateOnServer('add_admin', controller.text);
              Navigator.pop(context);
            },
            child: const Text("Добавить"),
          ),
        ],
      ),
    );
  }
}
