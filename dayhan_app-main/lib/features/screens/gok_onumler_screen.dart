import 'dart:async';

import 'package:flutter/material.dart';
import 'package:second_project/features/views.dart';

class GokOnumlerScreen extends StatefulWidget {
  const GokOnumlerScreen({super.key});

  @override
  State<GokOnumlerScreen> createState() => _GokOnumlerScreenState();
}

class _GokOnumlerScreenState extends State<GokOnumlerScreen> {
  final ApiService _apiService = ApiService();
  final PageController _pageController = PageController(viewportFraction: 0.9);
  late Future<String> _userPhoneFuture;
  late Future<List<String>> _bannersFuture;

  Timer? _bannerTimer;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _userPhoneFuture = _apiService.getCurrentUserNumber();
    _bannersFuture = _apiService.getBanners(slotPrefix: 'slot_gok');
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
                    AppConfig.tr("menu_vegetables"),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  iconTheme: const IconThemeData(color: Colors.white),
                  bottom: TabBar(
                    indicatorColor: Colors.white,
                    indicatorWeight: 3,
                    labelColor: Colors.white,
                    labelStyle: const TextStyle(fontWeight: FontWeight.bold),
                    unselectedLabelColor: Colors.white70,
                    tabs: [
                      Tab(text: AppConfig.tr("cat_all")),
                      Tab(text: AppConfig.tr("favorites")),
                    ],
                  ),
                ),
                body: TabBarView(
                  physics: const BouncingScrollPhysics(),
                  children: [
                    _buildMainCategoryTab(AppCategory.gokOnumler, theme),
                    const FavoritesList(category: AppCategory.gokOnumler),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildMainCategoryTab(AppCategory category, ThemeData theme) {
    return SelectedCategoryList(
      category: category,
      header: Column(
        children: [
          FutureBuilder<List<String>>(
            future: _bannersFuture,
            builder: (context, bannerSnapshot) {
              if (bannerSnapshot.connectionState == ConnectionState.waiting) {
                return const SizedBox(
                  height: 190,
                  child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                );
              }

              if (!bannerSnapshot.hasData || bannerSnapshot.data!.isEmpty) {
                return const SizedBox(height: 10);
              }

              final banners = bannerSnapshot.data!;
              return Column(
                children: [
                  SizedBox(
                    height: 200,
                    child: PageView.builder(
                      controller: _pageController,
                      onPageChanged: (index) => setState(() => _currentPage = index),
                      itemBuilder: (context, index) {
                        final bannerUrl = banners[index % banners.length];
                        return Container(
                          margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(15),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.08),
                                blurRadius: 10,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(15),
                            child: Image.network(
                              bannerUrl,
                              fit: BoxFit.cover,
                              loadingBuilder: (context, child, loadingProgress) {
                                if (loadingProgress == null) return child;
                                return Container(
                                  color: theme.cardTheme.color,
                                  child: const Center(
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  ),
                                );
                              },
                              errorBuilder: (context, error, stackTrace) => Container(
                                color: theme.cardTheme.color,
                                child: const Icon(Icons.broken_image, color: Colors.grey),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(banners.length, (index) {
                      final isActive = (_currentPage % banners.length) == index;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        height: 8,
                        width: isActive ? 20 : 8,
                        decoration: BoxDecoration(
                          color: isActive ? Colors.green : Colors.grey.withOpacity(0.5),
                          borderRadius: BorderRadius.circular(10),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 10),
                ],
              );
            },
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.shopping_basket_outlined, color: Colors.green, size: 24),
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
                const SizedBox(height: 8),
                Divider(
                  color: Colors.green.withOpacity(0.2),
                  thickness: 1.5,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
