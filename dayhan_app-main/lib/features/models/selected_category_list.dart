import 'package:flutter/material.dart';
import 'package:second_project/features/views.dart';

class SelectedCategoryList extends StatefulWidget {
  final AppCategory category;
  final Widget? header;

  const SelectedCategoryList({
    super.key,
    required this.category,
    this.header,
  });

  @override
  State<SelectedCategoryList> createState() => _SelectedCategoryListState();
}

class _SelectedCategoryListState extends State<SelectedCategoryList> {
  final ScrollController _scrollController = ScrollController();
  List<Product> _products = [];
  int _currentPage = 1;
  bool _isLoading = false;
  bool _hasMore = true;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_handleScroll);
    _loadMore();
  }

  @override
  void didUpdateWidget(covariant SelectedCategoryList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.category != widget.category) {
      _products = [];
      _currentPage = 1;
      _isLoading = false;
      _hasMore = true;
      _loadMore();
    }
  }

  void _handleScroll() {
    if (!_scrollController.hasClients || _isLoading || !_hasMore) return;
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _loadMore();
    }
  }

  Future<void> _loadMore() async {
    if (_isLoading || !_hasMore) return;

    setState(() => _isLoading = true);

    final newProducts = await ApiService().fetchProducts(
      category: widget.category,
      page: _currentPage,
      limit: 10,
    );

    if (!mounted) return;

    setState(() {
      _isLoading = false;
      if (newProducts.isEmpty) {
        _hasMore = false;
      } else {
        _currentPage++;
        _products.addAll(newProducts);
        _products = getRotatedList(_products, 5);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_products.isEmpty && _isLoading && widget.header == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return CustomScrollView(
      controller: _scrollController,
      physics: const BouncingScrollPhysics(),
      slivers: [
        if (widget.header != null) SliverToBoxAdapter(child: widget.header!),
        if (_products.isEmpty && _isLoading)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
          )
        else if (_products.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Text(
                AppConfig.tr("no_ads"),
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
          )
        else
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                return ProductCard(
                  product: _products[index],
                  createdAt: _products[index].createdAt,
                  onTap: () => context.push('/pdet', extra: _products[index]),
                );
              },
              childCount: _products.length,
            ),
          ),
        if (_isLoading && _products.isNotEmpty)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(15),
              child: Center(child: CircularProgressIndicator()),
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 20)),
      ],
    );
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_handleScroll)
      ..dispose();
    super.dispose();
  }
}

String getCategoryLabel(AppCategory category) {
  switch (category) {
    case AppCategory.hemmesi:
      return AppConfig.tr("cat_all");
    case AppCategory.etOnumler:
      return AppConfig.tr("menu_meat");
    case AppCategory.gokOnumler:
      return AppConfig.tr("menu_vegetables");
    case AppCategory.tohumlar:
      return AppConfig.tr("menu_seeds");
  }
}
