import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:second_project/features/views.dart';

class BildirisScreen extends StatefulWidget {
  const BildirisScreen({super.key});

  @override
  State<BildirisScreen> createState() => _BildirisScreenState();
}

class _BildirisScreenState extends State<BildirisScreen> {
  AppCategory selectedEnum = AppCategory.hemmesi;
  List<Product> _allMyProducts = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    final data = await ApiService().myProductsFetch();
    if (!mounted) return;
    setState(() {
      _allMyProducts = data;
      _isLoading = false;
    });
  }

  // Метод удаления с диалоговым окном подтверждения
  Future<void> _handleDelete(String productId) async {
    bool? confirmDelete = await showDialog<bool>(
      context: context,
      barrierDismissible: false, // Клик мимо окна не закроет его
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          title: Text(
            AppConfig.tr("delete_confirm_title") ?? "Удаление",
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          content: Text(
            AppConfig.tr("delete_confirm_desc") ?? "Вы уверены, что хотите удалить это объявление?",
            style: const TextStyle(fontSize: 15),
          ),
          actions: [
            // Кнопка ОТМЕНА
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(
                AppConfig.tr("cancel") ?? "Отмена",
                style: TextStyle(color: Colors.grey[600], fontWeight: FontWeight.w600),
              ),
            ),
            // Кнопка УДАЛИТЬ
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                elevation: 0,
              ),
              child: Text(
                AppConfig.tr("delete") ?? "Удалить",
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );

    // Если юзер подтвердил удаление
    if (confirmDelete == true) {
      if (!mounted) return;
      setState(() => _isLoading = true);

      bool success = await ApiService().deleteProduct(productId);

      if (!mounted) return;
      setState(() => _isLoading = false);

      if (success) {
        setState(() {
          _allMyProducts.removeWhere((p) => p.id == productId);
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(AppConfig.tr("deleted_success"))),
          );
        }
      }
    }
  }

  // Метод для перехода на экран редактирования товара
  Future<void> _handleEdit(Product product) async {
    final result = await context.push<bool>('/edit_product', extra: product);
    if (result == true) {
      _loadInitialData();
    }
  }

  int getCount(List<Product> allProducts, AppCategory category) {
    if (category == AppCategory.hemmesi) return allProducts.length;
    return allProducts.where((p) => p.category == category).length;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ValueListenableBuilder<String>(
      valueListenable: AppConfig.languageNotifier,
      builder: (context, lang, child) {
        final int initialTabIndex = AppCategory.values.indexOf(selectedEnum);

        var filtered = selectedEnum == AppCategory.hemmesi
            ? _allMyProducts
            : _allMyProducts.where((p) => p.category == selectedEnum).toList();

        var finalProducts = getRotatedList(filtered, 5);

        return FutureBuilder<String>(
          future: ApiService().getCurrentUserNumber(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator(color: Colors.green)),
              );
            }

            final String userPhone = snapshot.data ?? "";

            return DefaultTabController(
              length: AppCategory.values.length,
              initialIndex: initialTabIndex,
              child: Scaffold(
                backgroundColor: theme.scaffoldBackgroundColor,
                drawer: Drawer(child: Menu(userPhone: userPhone)),
                appBar: AppBar(
                  backgroundColor: Colors.green,
                  iconTheme: const IconThemeData(color: Colors.white),
                  title: Text(
                    AppConfig.tr("my_ads"),
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                  bottom: TabBar(
                    isScrollable: true,
                    indicatorColor: Colors.white,
                    indicatorWeight: 3,
                    labelColor: Colors.white,
                    unselectedLabelColor: Colors.white70,
                    labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    onTap: (index) {
                      setState(() {
                        selectedEnum = AppCategory.values[index];
                      });
                    },
                    tabs: AppCategory.values.map((cat) {
                      int count = getCount(_allMyProducts, cat);
                      return Tab(
                        text: "${getCategoryLabel(cat)} ($count)",
                      );
                    }).toList(),
                  ),
                ),
                body: _isLoading
                    ? const Center(child: CircularProgressIndicator(color: Colors.green))
                    : finalProducts.isEmpty
                    ? Center(
                  child: Text(
                    AppConfig.tr("no_ads"),
                    style: TextStyle(color: theme.textTheme.bodyLarge?.color, fontSize: 16),
                  ),
                )
                    : ListView.builder(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.only(top: 8, bottom: 16),
                  itemCount: finalProducts.length,
                  itemBuilder: (context, index) {
                    final product = finalProducts[index];

                    // Передаем флаги управления напрямую в ProductCard
                    return ProductCard(
                      product: product,
                      createdAt: product.createdAt,
                      onTap: () => context.push('/pdet', extra: product),
                      isMyProduct: true, // Прячет лайк, показывает иконки изменения/мусора
                      onEdit: () => _handleEdit(product),
                      onDelete: () => _handleDelete(product.id),
                    );
                  },
                ),
                floatingActionButton: FloatingActionButton(
                  backgroundColor: Colors.green,
                  onPressed: () async {
                    final result = await context.push<bool>('/add');
                    if (result == true) _loadInitialData();
                  },
                  child: const Icon(Icons.add, color: Colors.white),
                ),
              ),
            );
          },
        );
      },
    );
  }
}