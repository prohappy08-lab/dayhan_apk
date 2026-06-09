import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:second_project/features/views.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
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
    _bannersFuture = _apiService.getBanners(slotPrefix: 'slot_home');
    _setupBannerTimer();
  }

  void _setupBannerTimer() {
    _bannerTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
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
            final String userPhone = snapshot.data ?? "";

            return Scaffold(
              backgroundColor: theme.scaffoldBackgroundColor,
              drawer: Menu(userPhone: userPhone),
              appBar: AppBar(
                backgroundColor: Colors.green,
                elevation: 0,
                centerTitle: true,
                title: Text(
                  AppConfig.tr("home_title"),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                iconTheme: const IconThemeData(color: Colors.white),
              ),
              body: SelectedCategoryList(
                category: AppCategory.hemmesi,
                header: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildBannerSection(theme),
                    _buildCategoryLabel(theme),
                    _buildCategoryGrid(context, theme),
                    _buildNewAdsSection(),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildCategoryIcon(
    IconData icon,
    String labelKey,
    String route,
    BuildContext context,
  ) {
    return GestureDetector(
      onTap: () => context.go(route),
      child: Column(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: Colors.green.withOpacity(0.15),
            child: Icon(icon, color: Colors.green, size: 26),
          ),
          const SizedBox(height: 8),
          Text(
            AppConfig.tr(labelKey),
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryLabel(ThemeData theme) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
    child: Text(
      AppConfig.tr("categories_label"),
      style: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: theme.textTheme.bodyLarge?.color,
      ),
    ),
  );

  Widget _buildCategoryGrid(BuildContext context, ThemeData theme) => Container(
    margin: const EdgeInsets.symmetric(horizontal: 15),
    padding: const EdgeInsets.symmetric(vertical: 20),
    decoration: BoxDecoration(
      color: theme.cardTheme.color,
      borderRadius: BorderRadius.circular(15),
    ),
    child: GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 3,
      children: [
        _buildCategoryIcon(Icons.eco, 'menu_vegetables', '/gko', context),
        _buildCategoryIcon(Icons.kebab_dining, 'menu_meat', '/eto', context),
        _buildCategoryIcon(Icons.agriculture, 'menu_seeds', '/toh', context),
      ],
    ),
  );

  Widget _buildBannerSection(ThemeData theme) => FutureBuilder<List<String>>(
    future: _bannersFuture,
    builder: (context, snapshot) {
      if (!snapshot.hasData || snapshot.data!.isEmpty) {
        return const SizedBox(height: 10);
      }

      final banners = snapshot.data!;
      return Column(
        children: [
          SizedBox(
            height: 210,
            child: PageView.builder(
              controller: _pageController,
              onPageChanged: (index) => setState(() => _currentPage = index),
              itemBuilder: (context, index) {
                final bannerUrl = banners[index % banners.length];
                return Container(
                  margin: const EdgeInsets.all(15),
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
                    child: Image.network(bannerUrl, fit: BoxFit.cover),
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
          const SizedBox(height: 5),
        ],
      );
    },
  );

  Widget _buildNewAdsSection() => Padding(
    padding: const EdgeInsets.all(20),
    child: Text(
      AppConfig.tr("new_ads_label"),
      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
    ),
  );
}
