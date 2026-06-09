import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:second_project/features/views.dart';
import 'package:intl/intl.dart'; // Импортируем для форматирования даты создания

class ProductDetailScreen extends StatefulWidget {
  final Product product;

  const ProductDetailScreen({super.key, required this.product});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  int _currentImageIndex = 0;

  Future<void> _makeCall(String? phoneNumber) async {
    if (phoneNumber == null || phoneNumber.isEmpty) return;
    final Uri launchUri = Uri(scheme: 'tel', path: phoneNumber.replaceAll(RegExp(r'\s+'), ''));
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Берем массив картинок товара. Если он пустой, подставляем одиночный URL
    final List<String> displayImages = widget.product.images.isNotEmpty
        ? widget.product.images
        : (widget.product.imageUrl != null ? [widget.product.imageUrl!] : []);

    return ValueListenableBuilder<String>(
      valueListenable: AppConfig.languageNotifier,
      builder: (context, lang, child) {
        return Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          appBar: AppBar(
            title: Text(widget.product.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            backgroundColor: Colors.green,
            iconTheme: const IconThemeData(color: Colors.white),
            centerTitle: true,
          ),
          body: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // СЛАЙДЕР МНОЖЕСТВА ФОТОГРАФИЙ ТОВАРА
                Stack(
                  alignment: Alignment.bottomCenter,
                  children: [
                    SizedBox(
                      height: 350,
                      width: double.infinity,
                      child: displayImages.isEmpty
                          ? _buildImagePlaceholder(theme, Icons.image)
                          : PageView.builder(
                        itemCount: displayImages.length,
                        onPageChanged: (index) => setState(() => _currentImageIndex = index),
                        itemBuilder: (context, index) {
                          return Hero(
                            tag: index == 0 ? widget.product.id : "img_$index",
                            child: Image.network(
                              displayImages[index],
                              width: double.infinity,
                              height: 350,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) => _buildImagePlaceholder(theme, Icons.broken_image),
                            ),
                          );
                        },
                      ),
                    ),
                    // Точки-индикаторы текущей страницы слайдера
                    if (displayImages.length > 1)
                      Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(
                            displayImages.length,
                                (index) => AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              height: 8, width: _currentImageIndex == index ? 20 : 8,
                              decoration: BoxDecoration(
                                color: _currentImageIndex == index ? Colors.green : Colors.white.withOpacity(0.6),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),

                Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Название и Цена
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              widget.product.name,
                              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: theme.textTheme.headlineSmall?.color),
                            ),
                          ),
                          Text(
                            "${widget.product.price} TMT",
                            style: const TextStyle(fontSize: 24, color: Colors.green, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),

                      const SizedBox(height: 15),

                      // БЛОК ОТОБРАЖЕНИЯ СТРУКТУРИРОВАННОЙ ЛОКАЦИИ
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.green.withOpacity(0.06),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.green.withOpacity(0.15)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.location_on, color: Colors.green, size: 22),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                widget.product.location.isEmpty ? "Ýerleşýän ýeri görkezilmedi" : widget.product.location,
                                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: theme.textTheme.bodyLarge?.color),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 10),

                      // ДОБАВЛЕННЫЙ БЛОК: Время добавления продукта
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: theme.cardTheme.color ?? Colors.grey.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: theme.dividerColor.withOpacity(0.1)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.access_time_filled, color: Colors.orange, size: 20),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                widget.product.createdAt != null
                                    ? "${AppConfig.tr("label_created_at") ?? "Goşulan wagty"}: ${DateFormat('dd.MM.yyyy HH:mm').format(widget.product.createdAt!)}"
                                    : "${AppConfig.tr("label_created_at") ?? "Goşulan wagty"}: --.--.----",
                                style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7)
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 10),
                      Divider(color: theme.dividerColor.withOpacity(0.1), thickness: 1),
                      const SizedBox(height: 10),

                      // Описание товара
                      Text(AppConfig.tr("description_label"), style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: theme.textTheme.titleMedium?.color)),
                      const SizedBox(height: 10),
                      Text(
                        widget.product.description,
                        style: TextStyle(fontSize: 16, height: 1.5, color: theme.textTheme.bodyLarge?.color?.withOpacity(0.8)),
                      ),

                      const SizedBox(height: 25),
                      _buildSellerCard(theme),
                      const SizedBox(height: 100),
                    ],
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: _buildBottomButton(theme),
        );
      },
    );
  }

  Widget _buildImagePlaceholder(ThemeData theme, IconData icon) {
    return Container(
      width: double.infinity, height: 350,
      color: theme.cardTheme.color ?? Colors.grey.withOpacity(0.1),
      child: Icon(icon, size: 80, color: Colors.green.withOpacity(0.5)),
    );
  }

  Widget _buildSellerCard(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardTheme.color, borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.green.withOpacity(0.1)),
      ),
      child: Row(
        children: [
          const CircleAvatar(radius: 25, backgroundColor: Colors.green, child: Icon(Icons.person, color: Colors.white, size: 30)),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(AppConfig.tr("seller_label"), style: TextStyle(fontSize: 13, color: theme.textTheme.bodySmall?.color?.withOpacity(0.5))),
                const SizedBox(height: 2),
                Text(widget.product.userNumber ?? "---", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: theme.textTheme.bodyLarge?.color)),
              ],
            ),
          ),
          Material(
            color: Colors.green.withOpacity(0.1), shape: const CircleBorder(),
            child: IconButton(onPressed: () => _makeCall(widget.product.userNumber), icon: const Icon(Icons.call, color: Colors.green, size: 28)),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomButton(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
      decoration: BoxDecoration(color: theme.scaffoldBackgroundColor, border: Border(top: BorderSide(color: theme.dividerColor.withOpacity(0.05)))),
      child: SafeArea(
        child: ElevatedButton.icon(
          onPressed: () => _makeCall(widget.product.userNumber),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.green, foregroundColor: Colors.white,
            minimumSize: const Size(double.infinity, 56), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          ),
          icon: const Icon(Icons.phone_in_talk),
          label: Text(AppConfig.tr("btn_call"), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }
}