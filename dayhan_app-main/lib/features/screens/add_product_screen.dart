import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:second_project/features/views.dart';

class AddProductScreen extends StatefulWidget {
  final Product? productToEdit;

  const AddProductScreen({super.key, this.productToEdit});

  @override
  State<AddProductScreen> createState() => _AddProductState();
}

class _AddProductState extends State<AddProductScreen> {
  final nameController = TextEditingController();
  final priceController = TextEditingController();
  final descController = TextEditingController();

  String _selectedLocation = ""; // Хранит итоговую строку локации: "Welayat / Ýer"
  AppCategory selectedCategory = AppCategory.tohumlar;

  List<File> _images = []; // Список локальных файлов (новые фото)
  List<String> _oldImages = []; // Список удаленных/существующих URL при редактировании

  bool _isSubmitting = false;
  final ApiService _apiService = ApiService();
  static const int _maxImages = 5;

  bool get isEditing => widget.productToEdit != null;

  // Упрощенная структура: Велаят -> Список всех городов и сел напрямую
  final Map<String, List<String>> _turkmenistanData = {
    "Aşgabat": [
      "Bagtyýarlyk etraby", "Berkararlyk etraby", "Büzmeýin etraby", "Köpetdag etraby"
    ],
    "Ahal": [
      "Änew şäheri", "Tejen şäheri", "Bäherden", "Gökdepe", "Kaka", "Sarahs", "Babarap", "Yzgant", "Nohur"
    ],
    "Balkan": [
      "Balkanabat şäheri", "Türkmenbaşy şäheri", "Gumdag", "Hazar", "Awaza", "Bereket", "Magtymguly", "Serdar", "Esenguly"
    ],
    "Daşoguz": [
      "Daşoguz şäheri", "Köneürgenç şäheri", "Akdepe", "Boldumsaz", "Görogly", "Gubadag", "S.A.Nyýazow"
    ],
    "Lebap": [
      "Türkmenabat şäheri", "Kerki şäheri", "Gazojak", "Darganata", "Dänew", "Çärjew", "Saýat", "Halaç", "Hojambaz"
    ],
    "Mary": [
      "Mary şäheri", "Baýramaly şäheri", "Ýolöten şäheri", "Murgap", "Sakarçäge", "Serhetabat", "Türkmengala", "Wekilbazar", "Mollanepes"
    ]
  };

  @override
  void initState() {
    super.initState();
    if (isEditing) {
      final product = widget.productToEdit!;
      nameController.text = product.name;
      priceController.text = product.price.toString();
      descController.text = product.description;
      _selectedLocation = product.location;
      selectedCategory = product.category;
      _oldImages = product.images.isNotEmpty
          ? List<String>.from(product.images)
          : (product.imageUrl != null && product.imageUrl!.isNotEmpty ? [product.imageUrl!] : []);
    }
  }

  // Метод выбора локации строго в 2 шага: Велаят -> Город/Село
  void _openLocationPicker() {
    _showBottomPicker(
      title: "Welayat saýlaň",
      items: _turkmenistanData.keys.toList(),
      onSelected: (welayat) {
        final citiesAndVillages = _turkmenistanData[welayat]!;

        // Второй и финальный шаг: Выбор города или села
        _showBottomPicker(
          title: "$welayat — Şäher / Oba saýlaň",
          items: citiesAndVillages,
          onSelected: (place) {
            setState(() {
              // Сохраняем в чистом формате: "Ahal / Änew şäheri"
              _selectedLocation = "$welayat / $place";
            });
          },
        );
      },
    );
  }

  void _showBottomPicker({required String title, required List<String> items, required Function(String) onSelected}) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(15),
          height: 380,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green)),
              const Divider(),
              Expanded(
                child: ListView.builder(
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    return ListTile(
                      title: Text(items[index], style: const TextStyle(fontSize: 16)),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
                      onTap: () {
                        Navigator.pop(context);
                        onSelected(items[index]);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _pickMultipleImages() async {
    final remainingSlots = _maxImages - (_oldImages.length + _images.length);
    if (remainingSlots <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Maksimum 5 surat saýlap bolýar")),
      );
      return;
    }

    final List<XFile> pickedFiles = await ImagePicker().pickMultiImage();
    if (!mounted) return;

    if (pickedFiles.isNotEmpty) {
      final selectedFiles = pickedFiles.take(remainingSlots).map((file) => File(file.path)).toList();
      setState(() {
        _images.addAll(selectedFiles);
      });
      if (pickedFiles.length > remainingSlots && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Maksimum 5 surat saýlap bolýar")),
        );
      }
    }
  }

  Future<void> _submitData(String userPhone) async {
    if (nameController.text.isEmpty || priceController.text.isEmpty || _selectedLocation.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppConfig.tr("error_empty_fields"))));
      return;
    }

    if (_oldImages.length + _images.length > _maxImages) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Maksimum 5 surat saýlap bolýar")),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    bool success;

    List<String> filePaths = _images.map((f) => f.path).toList();

    if (isEditing) {
      final updatedProduct = Product(
        id: widget.productToEdit!.id,
        name: nameController.text,
        userNumber: userPhone,
        price: double.tryParse(priceController.text) ?? 0.0,
        location: _selectedLocation,
        description: descController.text,
        category: selectedCategory,
        imageUrl: _oldImages.isNotEmpty ? _oldImages.first : null,
        images: _oldImages,
      );

      success = await _apiService.updateProduct(updatedProduct, filePaths);
    } else {
      final newProduct = Product(
        id: "temp_${DateTime.now().millisecondsSinceEpoch}",
        name: nameController.text,
        userNumber: userPhone,
        price: double.tryParse(priceController.text) ?? 0.0,
        location: _selectedLocation,
        description: descController.text,
        category: selectedCategory,
        imageUrl: null,
        images: [],
      );

      success = await _apiService.addProduct(newProduct, filePaths);
    }

    if (mounted) {
      setState(() => _isSubmitting = false);
      if (success) Navigator.pop(context, true);
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    priceController.dispose();
    descController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ValueListenableBuilder<String>(
      valueListenable: AppConfig.languageNotifier,
      builder: (context, lang, child) {
        return FutureBuilder<String>(
          future: _apiService.getCurrentUserNumber(),
          builder: (context, snapshot) {
            final String phone = snapshot.data ?? "";

            return Scaffold(
              backgroundColor: theme.scaffoldBackgroundColor,
              appBar: AppBar(
                backgroundColor: Colors.green,
                title: Text(
                  isEditing ? (AppConfig.tr("edit_ad_title") ?? "Редактировать") : AppConfig.tr("add_ad_title"),
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
                leading: IconButton(icon: const Icon(Icons.arrow_back_ios), onPressed: () => Navigator.pop(context)),
              ),
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(15),
                child: Column(
                  children: [
                    _buildMultiImagePicker(theme),
                    const SizedBox(height: 15),
                    _buildTextField(nameController, AppConfig.tr("label_product_name"), theme),
                    _buildTextField(priceController, AppConfig.tr("label_price"), theme, isNumber: true),

                    _buildLocationSelector(theme),

                    _buildTextField(descController, AppConfig.tr("label_description"), theme, maxLines: 3),
                    const SizedBox(height: 15),
                    _buildCategoryDropdown(theme),
                    const SizedBox(height: 25),
                    _buildSubmitButton(phone),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildMultiImagePicker(ThemeData theme) {
    final totalImages = _images.length + _oldImages.length;
    final canAddMore = totalImages < _maxImages;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 120,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: totalImages + (canAddMore ? 1 : 0),
            itemBuilder: (context, index) {
              if (canAddMore && index == 0) {
                return GestureDetector(
                  onTap: _pickMultipleImages,
                  child: Container(
                    width: 110,
                    margin: const EdgeInsets.only(right: 10),
                    decoration: BoxDecoration(
                      color: theme.cardTheme.color,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.green.withOpacity(0.5), width: 1.5),
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_photo_alternate, size: 36, color: Colors.green),
                        SizedBox(height: 5),
                        Text("Surat goş", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.green)),
                      ],
                    ),
                  ),
                );
              }

              int imageIndex = canAddMore ? index - 1 : index;

              if (imageIndex < _oldImages.length) {
                final url = _oldImages[imageIndex];
                return Stack(
                  children: [
                    Container(
                      width: 110,
                      margin: const EdgeInsets.only(right: 10),
                      decoration: BoxDecoration(
                        color: theme.cardTheme.color,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.network(url, fit: BoxFit.cover)),
                    ),
                    Positioned(
                      top: 5, right: 15,
                      child: GestureDetector(
                        onTap: () => setState(() => _oldImages.removeAt(imageIndex)),
                        child: const CircleAvatar(radius: 12, backgroundColor: Colors.red, child: Icon(Icons.close, size: 14, color: Colors.white)),
                      ),
                    )
                  ],
                );
              }

              final localIndex = imageIndex - _oldImages.length;
              final file = _images[localIndex];
              return Stack(
                children: [
                  Container(
                    width: 110,
                    margin: const EdgeInsets.only(right: 10),
                    decoration: BoxDecoration(
                      color: theme.cardTheme.color,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.file(file, fit: BoxFit.cover)),
                  ),
                  Positioned(
                    top: 5, right: 15,
                    child: GestureDetector(
                      onTap: () => setState(() => _images.removeAt(localIndex)),
                      child: const CircleAvatar(radius: 12, backgroundColor: Colors.red, child: Icon(Icons.close, size: 14, color: Colors.white)),
                    ),
                  )
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildLocationSelector(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15, top: 5),
      child: InkWell(
        onTap: _openLocationPicker,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
          decoration: BoxDecoration(
            border: Border.all(color: theme.dividerColor.withOpacity(0.4)),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  _selectedLocation.isEmpty ? "Ýerleşýän ýeri (Ýer saýlaň)" : _selectedLocation,
                  style: TextStyle(
                    fontSize: 16,
                    color: _selectedLocation.isEmpty ? theme.hintColor : theme.textTheme.bodyLarge?.color,
                  ),
                ),
              ),
              const Icon(Icons.location_on, color: Colors.green),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController ctrl, String label, ThemeData theme, {bool isNumber = false, int maxLines = 1}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: ctrl,
        maxLines: maxLines,
        keyboardType: isNumber ? TextInputType.number : TextInputType.text,
        decoration: InputDecoration(labelText: label),
      ),
    );
  }

  Widget _buildCategoryDropdown(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(color: theme.cardTheme.color, borderRadius: BorderRadius.circular(10)),
      child: DropdownButton<AppCategory>(
        value: selectedCategory,
        isExpanded: true,
        underline: const SizedBox(),
        items: AppCategory.values.where((c) => c != AppCategory.hemmesi).map((cat) => DropdownMenuItem(value: cat, child: Text(getCategoryLabel(cat)))).toList(),
        onChanged: (val) => setState(() => selectedCategory = val!),
      ),
    );
  }

  Widget _buildSubmitButton(String phone) {
    return SizedBox(
      width: double.infinity, height: 50,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
        onPressed: _isSubmitting ? null : () => _submitData(phone),
        child: _isSubmitting
            ? const CircularProgressIndicator(color: Colors.white)
            : Text(isEditing ? (AppConfig.tr("btn_save") ?? "Ýatda sakla") : AppConfig.tr("btn_add"), style: const TextStyle(color: Colors.white, fontSize: 18)),
      ),
    );
  }
}
