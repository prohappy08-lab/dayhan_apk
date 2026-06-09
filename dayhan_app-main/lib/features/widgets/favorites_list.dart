import 'package:flutter/material.dart';
import 'package:second_project/features/views.dart';

// Импортируй свои модели и сервисы
// import 'package:second_project/features/models/product.dart';
// import 'package:second_project/features/services/api_service.dart';

class FavoritesList extends StatefulWidget {
  final AppCategory category; // Твой enum категорий
  const FavoritesList({super.key, required this.category});

  @override
  State<FavoritesList> createState() => _FavoritesListState();
}

class _FavoritesListState extends State<FavoritesList> {
  bool _isLoading = true;
  List<Product> _favoriteProducts = [];

  @override
  void initState() {
    super.initState();
    _loadFavorites();
  }

  Future<void> _loadFavorites() async {
    setState(() => _isLoading = true);
    final favIds = await ApiService().getFavoriteIds();
    final allProducts = await ApiService().fetchProducts(
      category: widget.category,
    );

    setState(() {
      _favoriteProducts = allProducts
          .where((p) => favIds.contains(p.id))
          .toList();
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_favoriteProducts.isEmpty)
      return const Center(child: Text("Halanlarymda haryt ýok"));

    return ListView.builder(
      itemCount: _favoriteProducts.length,
      itemBuilder: (context, index) {
        final product = _favoriteProducts[index];

        // Превращаем строку "createdAt" из модели в объект DateTime
        // Если в модели это уже DateTime, используй просто product.createdAt
        final DateTime dateToPass = product.createdAt is String
            ? DateTime.tryParse(product.createdAt.toString()) ?? DateTime.now()
            : product.createdAt;

        return ProductCard(
          product: product,
          createdAt: dateToPass, // Теперь мы передаем строго DateTime
          onTap: () => context.push('/pdet', extra: product),
        );
      },
    );
  }
}
