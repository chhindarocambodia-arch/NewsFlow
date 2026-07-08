import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/news/news_provider.dart';
import '../../providers/interests/interests_provider.dart';
import '../../widgets/news/news_card.dart';
import '../../widgets/common/loading_shimmer.dart';
import '../../widgets/common/error_display.dart';

class CategoryScreen extends ConsumerStatefulWidget {
  const CategoryScreen({super.key});

  @override
  ConsumerState<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends ConsumerState<CategoryScreen> {
  String _selectedCategory = 'technology';
  final ScrollController _scrollController = ScrollController();

  final Map<String, IconData> _categoryIcons = {
    'technology': Icons.computer_rounded,
    'business': Icons.business_center_rounded,
    'sports': Icons.sports_soccer_rounded,
    'health': Icons.favorite_rounded,
    'science': Icons.science_rounded,
    'entertainment': Icons.movie_rounded,
  };

  List<String> _computeOrderedCategories(List<String> userInterests) {
    if (userInterests.isEmpty) return AppConstants.categoryApiValues;
    final ordered = <String>[];
    final added = <String>{};
    for (final interest in userInterests) {
      final lower = interest.toLowerCase();
      if (AppConstants.categoryApiValues.contains(lower) && added.add(lower)) {
        ordered.add(lower);
      }
    }
    for (final cat in AppConstants.categoryApiValues) {
      if (added.add(cat)) ordered.add(cat);
    }
    return ordered;
  }

  void _loadNews({bool refresh = false}) {
    ref.read(topHeadlinesProvider.notifier).getTopHeadlines(
          category: _selectedCategory,
          refresh: refresh,
        );
  }

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final interests = ref.read(interestsProvider).valueOrNull ?? [];
      if (interests.isNotEmpty && AppConstants.categoryApiValues.contains(interests.first.toLowerCase())) {
        setState(() => _selectedCategory = interests.first.toLowerCase());
      }
      _loadNews(refresh: true);
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      final state = ref.read(topHeadlinesProvider);
      if (state.hasMore && state.status != NewsStatus.loading) {
        _loadNews();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final newsState = ref.watch(topHeadlinesProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final userInterests = ref.watch(interestsProvider).valueOrNull ?? [];
    final orderedCategories = _computeOrderedCategories(userInterests);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Explore'),
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: SizedBox(
              height: 100,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: orderedCategories.length,
                itemBuilder: (context, index) {
                  final apiValue = orderedCategories[index];
                  final categoryIndex = AppConstants.categoryApiValues.indexOf(apiValue);
                  final category = categoryIndex >= 0 ? AppConstants.categories[categoryIndex] : apiValue;
                  final isSelected = _selectedCategory == apiValue;
                  final icon = _categoryIcons[apiValue] ?? Icons.category_rounded;

                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: GestureDetector(
                      onTap: () {
                        setState(() => _selectedCategory = apiValue);
                        _loadNews(refresh: true);
                        if (_scrollController.hasClients) {
                          _scrollController.animateTo(
                            0,
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOut,
                          );
                        }
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 80,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primary
                              : isDark
                                  ? AppColors.darkCard
                                  : AppColors.lightCard,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.primary
                                : isDark
                                    ? AppColors.darkCard
                                    : AppColors.lightDivider,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              icon,
                              color: isSelected
                                  ? Colors.white
                                  : AppColors.textSecondary,
                              size: 26,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              category,
                              style: TextStyle(
                                color: isSelected
                                    ? Colors.white
                                    : AppColors.textSecondary,
                                fontSize: 11,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async => _loadNews(refresh: true),
              child: newsState.status == NewsStatus.loading &&
                      newsState.articles.isEmpty
                  ? SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: const ListShimmer(),
                    )
                  : newsState.status == NewsStatus.error &&
                          newsState.articles.isEmpty
                      ? SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          child: ErrorDisplay(
                            message: newsState.failure?.message ??
                                'Failed to load news',
                            onRetry: () => _loadNews(refresh: true),
                          ),
                        )
                      : ListView.builder(
                          controller: _scrollController,
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.only(top: 8),
                          itemCount: newsState.articles.length + 1,
                          itemBuilder: (context, index) {
                            if (index == newsState.articles.length) {
                              if (newsState.status == NewsStatus.loading) {
                                return const Padding(
                                  padding: EdgeInsets.all(24),
                                  child: Center(
                                    child: SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                      ),
                                    ),
                                  ),
                                );
                              }
                              return const SizedBox.shrink();
                            }
                            final article = newsState.articles[index];
                            return NewsCard(
                              key: ValueKey(article.url),
                              article: article,
                              onTap: () => context.push('/article', extra: {
                                'article': article,
                                'relatedArticles': newsState.articles,
                                'initialIndex': index,
                              }),
                            );
                          },
                        ),
            ),
          ),
        ],
      ),
    );
  }
}
