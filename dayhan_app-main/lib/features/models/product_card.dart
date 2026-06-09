import 'package:flutter/material.dart';
import 'package:second_project/features/views.dart';

class ProductCard extends StatelessWidget {
  final Product product;
  final DateTime createdAt;
  final VoidCallback onTap;

  // Параметры для управления режимом "Мои объявления"
  final bool isMyProduct;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const ProductCard({
    super.key,
    required this.product,
    required this.createdAt,
    required this.onTap,
    this.isMyProduct = false, // По умолчанию false (для главной страницы)
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Форматирование даты: день.месяц (например, 04.05)
    String formattedDate = "${createdAt.day.toString().padLeft(2, '0')}.${createdAt.month.toString().padLeft(2, '0')}";

    // Вытягиваем самую первую фотографию, которую добавил пользователь
    final String? firstImage = product.images.isNotEmpty
        ? product.images.first
        : product.imageUrl;

    // Вырезаем только чистое название населенного пункта из строки (например: из "Ahal / Nohur" берем "Nohur")
    String displayLocation = product.location.isNotEmpty
        ? product.location.split(' / ').last
        : "Ýerleşýän ýeri ýok";

    return Card(
      elevation: 1.5,
      margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(10.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. ПЕРВАЯ ФОТОГРАФИЯ ТОВАРА (С поддержкой режима "Эконом")
              ValueListenableBuilder<String>(
                valueListenable: AppConfig.internetModeNotifier,
                builder: (context, internetMode, child) {
                  if (internetMode == "ekonom") {
                    return Container(
                      width: 75, height: 75,
                      decoration: BoxDecoration(
                        color: Colors.grey.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.image_aspect_ratio, color: Colors.grey, size: 28),
                    );
                  }

                  return Container(
                    width: 75, height: 75,
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: (firstImage != null && firstImage.isNotEmpty)
                          ? Image.network(
                        firstImage,
                        width: 75, height: 75,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                        const Icon(Icons.agriculture, size: 38, color: Colors.green),
                      )
                          : const Icon(Icons.agriculture, color: Colors.green, size: 38),
                    ),
                  );
                },
              ),

              const SizedBox(width: 12),

              // 2. ИНФОРМАЦИОННЫЙ БЛОК (Имя, Локация, Цена)
              Expanded(
                child: SizedBox(
                  height: 75, // Выравниваем высоту текста под высоту фотографии
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Имя продукта
                          Text(
                            product.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          const SizedBox(height: 3),

                          // Иконка города + Название места
                          Row(
                            children: [
                              const Icon(Icons.location_on, color: Colors.grey, size: 14),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  displayLocation,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: Colors.grey[600], fontSize: 13, fontWeight: FontWeight.w400),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),

                      // Цена продукта
                      Text(
                        "${product.price} TMT",
                        style: const TextStyle(
                          color: Colors.green,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(width: 8),

              // 3. БЛОК УПРАВЛЕНИЯ (Лайк / Редактирование) + Даты
              SizedBox(
                height: 75,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    isMyProduct
                        ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GestureDetector(
                          onTap: onEdit,
                          child: const Icon(Icons.edit, color: Colors.blue, size: 22),
                        ),
                        const SizedBox(width: 14),
                        GestureDetector(
                          onTap: onDelete,
                          child: Icon(Icons.delete_outline, color: Colors.red[400], size: 22),
                        ),
                      ],
                    )
                        : LikeButton(productId: product.id),

                    // Красивый вывод даты в углу карточки
                    Text(
                      formattedDate,
                      style: TextStyle(color: Colors.grey[500], fontSize: 11, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class LikeButton extends StatefulWidget {
  final String productId;
  const LikeButton({super.key, required this.productId});

  @override
  State<LikeButton> createState() => _LikeButtonState();
}

class _LikeButtonState extends State<LikeButton> {
  bool _isLiked = false;

  @override
  void initState() {
    super.initState();
    _checkStatus();
  }

  Future<void> _checkStatus() async {
    bool status = await ApiService().isLiked(widget.productId);
    if (mounted) {
      setState(() => _isLiked = status);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        await ApiService().toggleLike(widget.productId);
        setState(() => _isLiked = !_isLiked);

        final message = _isLiked ? "Haryt halananlara goşuldy" : "Haryt halananlardan ayryldy";
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message), duration: const Duration(milliseconds: 800)),
        );
      },
      child: Icon(
        _isLiked ? Icons.favorite : Icons.favorite_border,
        color: _isLiked ? Colors.red : Colors.grey[400],
        size: 24,
      ),
    );
  }
}