import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import 'package:second_project/features/views.dart';

class AdminPanel extends StatefulWidget {
  const AdminPanel({super.key});

  @override
  State<AdminPanel> createState() => _AdminPanelState();
}

class _AdminPanelState extends State<AdminPanel> {
  int _selectedIndex = 0;
  final ApiService _apiService = ApiService();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: _apiService.getCurrentUserNumber(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        final userPhone = snapshot.data ?? "";

        // Проверка прав доступа через центральный конфиг
        if (!AppConfig.isAdmin(userPhone) && !AppConfig.isOwner(userPhone)) {
          return const Scaffold(body: Center(child: Text("Access Denied")));
        }

        return Scaffold(
          body: IndexedStack(
            index: _selectedIndex,
            children: const [
              AdminProductsControl(), // Вкладка 1: Управление товарами (Поиск и удаление)
              AdminReklamaControl(),  // Вкладка 2: Управление рекламой
              AdminChatList(),        // Вкладка 3: Чаты
            ],
          ),
          bottomNavigationBar: BottomNavigationBar(
            currentIndex: _selectedIndex,
            selectedItemColor: Colors.orange[800],
            unselectedItemColor: Colors.grey,
            onTap: (index) => setState(() => _selectedIndex = index),
            type: BottomNavigationBarType.fixed,
            items: [
              BottomNavigationBarItem(
                icon: const Icon(Icons.shopping_bag_outlined),
                label: "Harytlar",
              ),
              BottomNavigationBarItem(
                icon: const Icon(Icons.ads_click),
                label: AppConfig.tr("admin_nav_reklama"),
              ),
              BottomNavigationBarItem(
                icon: const Icon(Icons.forum_outlined),
                label: AppConfig.tr("admin_nav_messages"),
              ),
            ],
          ),
        );
      },
    );
  }
}

// --- 1. УПРАВЛЕНИЕ ТОВАРАМИ (Поиск, Сортировка и Удаление) ---
class AdminProductsControl extends StatefulWidget {
  const AdminProductsControl({super.key});

  @override
  State<AdminProductsControl> createState() => _AdminProductsControlState();
}

class _AdminProductsControlState extends State<AdminProductsControl> {
  final ApiService _apiService = ApiService();
  final TextEditingController _searchController = TextEditingController();

  List<Product> _allProducts = [];
  List<Product> _filteredProducts = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  // Правило автоматического поднятия объявлений (10+ дней)
  List<Product> _sortProductsByReleaseRules(List<Product> rawList) {
    final now = DateTime.now();

    // 1. Товары, которым 10 и более дней (идут в начало ленты)
    List<Product> bumpedProducts = rawList.where((product) {
      final differenceInDays = now.difference(product.createdAt).inDays;
      return differenceInDays >= 10;
    }).toList();

    // 2. Стандартные товары (новые, до 10 дней)
    List<Product> regularProducts = rawList.where((product) {
      final differenceInDays = now.difference(product.createdAt).inDays;
      return differenceInDays < 10;
    }).toList();

    // Сортируем внутри групп от новых к старым
    bumpedProducts.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    regularProducts.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return [...bumpedProducts, ...regularProducts];
  }

  Future<void> _loadProducts() async {
    setState(() => _isLoading = true);
    try {
      // ИСХОДНЫЙ КОД ОШИБКИ ИСПРАВЛЕН: Вызываем fetchProducts с большим лимитом, чтобы получить все товары
      final products = await _apiService.fetchProducts(page: 1, limit: 150);

      // Пропускаем полученный список через умную сортировку дат
      final sorted = _sortProductsByReleaseRules(products);

      setState(() {
        _allProducts = sorted;
        _filteredProducts = sorted;
      });
    } catch (e) {
      debugPrint("Error loading products in admin panel: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _filterProducts(String query) {
    setState(() {
      _filteredProducts = _allProducts
          .where((p) => p.name.toLowerCase().contains(query.toLowerCase()))
          .toList();
    });
  }

  Future<void> _deleteProduct(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Harydy pozmak"),
        content: const Text("Siz hakykatdan hem şu harydy ulgamdan bütinleý pozmak isleýärsinizmi?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Ýok")),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Hawa, poz", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() => _isLoading = true);
      bool success = await _apiService.deleteProduct(id);

      if (mounted) {
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Haryt üstünlikli pozuldy")));
          _loadProducts();
        } else {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Ýalňyşlyk ýüze çykdy")));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => context.go('/home'),
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
        ),
        backgroundColor: Colors.orange[800],
        title: const Text("Harytlar dolandyryşy", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchController,
              onChanged: _filterProducts,
              decoration: InputDecoration(
                hintText: "Harydyň ady boýunça gözleg...",
                prefixIcon: const Icon(Icons.search, color: Colors.orange),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey[200]!),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey[200]!),
                ),
              ),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredProducts.isEmpty
                ? const Center(child: Text("Haryt tapylmady"))
                : ListView.builder(
              itemCount: _filteredProducts.length,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemBuilder: (context, index) {
                final product = _filteredProducts[index];
                final List<String> images = product.images.isNotEmpty
                    ? product.images
                    : (product.imageUrl != null ? [product.imageUrl!] : []);

                return Card(
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: Colors.grey[200]!),
                  ),
                  child: ListTile(
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: images.isEmpty
                          ? Container(width: 50, height: 50, color: Colors.grey[100], child: const Icon(Icons.image_outlined))
                          : CachedNetworkImage(
                        imageUrl: images.first,
                        width: 50, height: 50,
                        fit: BoxFit.cover,
                        errorWidget: (context, url, error) => const Icon(Icons.broken_image),
                      ),
                    ),
                    title: Text(product.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text("${product.price} TMT | ${product.location.split(' / ').first}"),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_forever, color: Colors.red, size: 26),
                      onPressed: () => _deleteProduct(product.id),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// --- 2. УПРАВЛЕНИЕ РЕКЛАМОЙ (Упорядоченный список по экранам) ---
class AdminReklamaControl extends StatefulWidget {
  const AdminReklamaControl({super.key});

  @override
  State<AdminReklamaControl> createState() => _AdminReklamaControlState();
}

class _AdminReklamaControlState extends State<AdminReklamaControl> {
  final ApiService _apiService = ApiService();
  String? _uploadingSlot;

  Future<void> _handleUpload(String slotKey) async {
    final pickedFile = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 60);

    if (pickedFile != null) {
      setState(() => _uploadingSlot = slotKey);
      bool success = await _apiService.uploadBanner(slotKey, pickedFile.path);

      if (!mounted) return;

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppConfig.tr("slot_filled"))));
      }
      setState(() => _uploadingSlot = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> reklamaScreens = [
      {"title": "Baş ekran (Главная)", "slots": ["home_banner_1", "home_banner_2", "home_banner_3"]},
      {"title": "Gök önümler (Овощи)", "slots": ["gok_banner_1", "gok_banner_2"]},
      {"title": "Et önümleri (Мясо)", "slots": ["et_banner_1", "et_banner_2"]},
      {"title": "Tohumlar (Семена)", "slots": ["tohum_banner_1", "tohum_banner_2"]},
    ];

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => context.go('/home'),
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
        ),
        backgroundColor: Colors.orange[800],
        title: Text(
          AppConfig.tr("admin_reklama_title"),
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: FutureBuilder<Map<String, String>>(
        future: _apiService.getAllBanners(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

          final serverBanners = snapshot.data!;

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: reklamaScreens.length,
            itemBuilder: (context, screenIndex) {
              final screen = reklamaScreens[screenIndex];
              final List<String> slots = screen["slots"];

              return Card(
                elevation: 0,
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                  side: BorderSide(color: Colors.grey[200]!),
                ),
                child: ExpansionTile(
                  iconColor: Colors.orange[800],
                  leading: const Icon(Icons.view_carousel, color: Colors.orange),
                  title: Text(screen["title"], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  children: slots.map((slotKey) {
                    bool isBusy = _uploadingSlot == slotKey;
                    String imageUrl = serverBanners[slotKey] ?? "";

                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      child: ListTile(
                        leading: Container(
                          width: 50, height: 50,
                          decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(8)),
                          child: isBusy
                              ? const Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator(strokeWidth: 2))
                              : imageUrl.isEmpty
                              ? const Icon(Icons.image_outlined, color: Colors.grey)
                              : ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: CachedNetworkImage(
                              imageUrl: imageUrl,
                              fit: BoxFit.cover,
                              errorWidget: (context, url, error) => const Icon(Icons.broken_image, size: 18),
                            ),
                          ),
                        ),
                        title: Text(slotKey, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                        subtitle: Text(imageUrl.isEmpty ? "Boş slot" : "Aktiw", style: TextStyle(color: imageUrl.isEmpty ? Colors.grey : Colors.green)),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (imageUrl.isNotEmpty)
                              IconButton(
                                icon: const Icon(Icons.delete_outline, color: Colors.red, size: 22),
                                onPressed: isBusy
                                    ? null
                                    : () async {
                                  bool success = await _apiService.deleteBanner(slotKey);
                                  if (success && mounted) setState(() {});
                                },
                              ),
                            IconButton(
                              icon: const Icon(Icons.cloud_upload_outlined, color: Colors.orange, size: 22),
                              onPressed: isBusy ? null : () => _handleUpload(slotKey),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

// --- 3. СПИСОК ЧАТОВ (Real-time Filter) ---
class AdminChatList extends StatefulWidget {
  const AdminChatList({super.key});

  @override
  State<AdminChatList> createState() => _AdminChatListState();
}

class _AdminChatListState extends State<AdminChatList> {
  String _query = "";
  final ApiService _apiService = ApiService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => context.go('/home'),
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
        ),
        backgroundColor: Colors.orange[800],
        title: TextField(
          onChanged: (v) => setState(() => _query = v),
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: AppConfig.tr("admin_messages_title"),
            hintStyle: const TextStyle(color: Colors.white70),
            prefixIcon: const Icon(Icons.search, color: Colors.white),
            border: InputBorder.none,
          ),
        ),
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _apiService.getAdminChatsStream(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

          final chats = snapshot.data!.where((c) {
            final name = (c['name'] ?? c['phone'] ?? '').toString().toLowerCase();
            final lastMsg = (c['lastMsg'] ?? c['last_message'] ?? '').toString().toLowerCase();
            final query = _query.toLowerCase();
            return name.contains(query) || lastMsg.contains(query);
          }).toList();

          if (chats.isEmpty) {
            return Center(
              child: Text("Habar ýok", style: const TextStyle(color: Colors.grey)),
            );
          }

          return ListView.separated(
            itemCount: chats.length,
            separatorBuilder: (context, index) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final chat = chats[index];
              final phone = (chat['phone'] ?? chat['user_phone'] ?? '').toString();
              final name = (chat['name'] ?? phone).toString();
              final lastMsg = (chat['lastMsg'] ?? chat['last_message'] ?? '').toString();
              final firstLetter = name.isNotEmpty ? name[0] : "?";

              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: Colors.orange[100],
                  child: Text(firstLetter, style: TextStyle(color: Colors.orange[900])),
                ),
                title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(lastMsg, maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: const Icon(Icons.chevron_right, size: 20),
                onTap: phone.isEmpty
                    ? null
                    : () => context.push(
                          '/chat/${Uri.encodeComponent(phone)}',
                          extra: {'admin_phone': (chat['admin_phone'] ?? '').toString()},
                        ),
              );
            },
          );
        },
      ),
    );
  }
}
