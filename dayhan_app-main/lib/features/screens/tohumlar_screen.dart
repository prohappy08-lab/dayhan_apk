import 'dart:async';

import 'package:flutter/material.dart';
import 'package:second_project/features/views.dart';

class TohumlarScreen extends StatefulWidget {
  const TohumlarScreen({super.key});

  @override
  State<TohumlarScreen> createState() => _TohumlarScreenState();
}

class _TohumlarScreenState extends State<TohumlarScreen> {
  final ApiService _apiService = ApiService();
  final PageController _pageController = PageController();
  late Future<String> _userPhoneFuture;
  late Future<List<String>> _bannersFuture;
  Timer? _bannerTimer;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _userPhoneFuture = _apiService.getCurrentUserNumber();
    _bannersFuture = _apiService.getBanners(slotPrefix: 'slot_tohum');
    _setupBannerTimer();
  }

  void _setupBannerTimer() {
    _bannerTimer = Timer.periodic(const Duration(seconds: 10), (Timer timer) {
      if (_pageController.hasClients) {
        _currentPage++;
        _pageController.animateToPage(
          _currentPage,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeIn,
        );
      }
    });
  }

  @override
  void dispose() {
    _bannerTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ValueListenableBuilder<String>(
      valueListenable: AppConfig.languageNotifier,
      builder: (context, lang, child) {
        return FutureBuilder<String>(
          future: _userPhoneFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator(color: Colors.green)),
              );
            }

            final String userPhone = snapshot.data ?? "";

            return DefaultTabController(
              length: 2,
              child: Scaffold(
                backgroundColor: theme.scaffoldBackgroundColor,
                drawer: Menu(userPhone: userPhone),
                appBar: AppBar(
                  backgroundColor: Colors.green,
                  elevation: 0,
                  centerTitle: true,
                  title: Text(
                    AppConfig.tr("menu_seeds"),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  iconTheme: const IconThemeData(color: Colors.white),
                  bottom: TabBar(
                    indicatorColor: Colors.white,
                    indicatorWeight: 3,
                    labelStyle: const TextStyle(fontWeight: FontWeight.bold),
                    tabs: [
                      Tab(text: AppConfig.tr("cat_all")),
                      Tab(text: AppConfig.tr("favorites")),
                    ],
                  ),
                ),
                body: TabBarView(
                  physics: const BouncingScrollPhysics(),
                  children: [
                    _buildSeedsCategoryTab(theme),
                    const FavoritesList(category: AppCategory.tohumlar),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildSeedsCategoryTab(ThemeData theme) {
    return SelectedCategoryList(
      category: AppCategory.tohumlar,
      header: Column(
        children: [
          _buildBannerSection(theme),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 5),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.agriculture, color: Colors.green, size: 24),
                    const SizedBox(width: 10),
                    Text(
                      AppConfig.tr("products_label"),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: theme.textTheme.bodyLarge?.color,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Divider(color: Colors.green.withOpacity(0.2), thickness: 1),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBannerSection(ThemeData theme) {
    return FutureBuilder<List<String>>(
      future: _bannersFuture,
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const SizedBox(height: 20);
        }

        final banners = snapshot.data!;
        return Column(
          children: [
            SizedBox(
              height: 200,
              child: PageView.builder(
                controller: _pageController,
                onPageChanged: (index) => setState(() => _currentPage = index),
                itemBuilder: (context, index) {
                  final bannerUrl = banners[index % banners.length];
                  return _buildBannerItem(bannerUrl);
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(banners.length, (index) {
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  height: 8,
                  width: (_currentPage % banners.length) == index ? 20 : 8,
                  decoration: BoxDecoration(
                    color: (_currentPage % banners.length) == index
                        ? Colors.green
                        : Colors.grey.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(10),
                  ),
                );
              }),
            ),
            const SizedBox(height: 10),
          ],
        );
      },
    );
  }

  Widget _buildBannerItem(String imageUrl) {
    return Container(
      margin: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Image.network(
          imageUrl,
          fit: BoxFit.cover,
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return const Center(child: CircularProgressIndicator(color: Colors.green));
          },
          errorBuilder: (context, error, stackTrace) => Container(
            color: Colors.grey[200],
            child: const Icon(Icons.broken_image, size: 50, color: Colors.grey),
          ),
        ),
      ),
    );
  }
}
