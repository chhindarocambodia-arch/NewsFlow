import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/news/news_provider.dart';
import '../../providers/ai/ai_provider.dart';
import '../../providers/interests/interests_provider.dart';
import '../../providers/history/history_provider.dart';
import '../../widgets/news/news_card.dart' show NewsCard;
import '../../widgets/common/ai_recommendations.dart';
import '../../widgets/news/breaking_news_carousel.dart';
import '../../widgets/news/category_chip.dart';
import '../../widgets/common/loading_shimmer.dart';
import '../../widgets/common/error_display.dart';
import '../../domain/entities/article_entity.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  String? _selectedCategory;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(topHeadlinesProvider.notifier).getTopHeadlines();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadRecommendations();
    });
  }

  void _loadRecommendations() {
    final interests = ref.read(interestsProvider).valueOrNull ?? [];
    final history = ref.read(historyProvider).history;
    final historyTitles = history.map((e) => e.title).where((t) => t.isNotEmpty).toList();
    ref.read(aiProvider.notifier).getRecommendations(
      interests: interests,
      historyTitles: historyTitles,
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 300) {
      final state = ref.read(topHeadlinesProvider);
      if (state.hasMore && state.status != NewsStatus.loading) {
        ref.read(topHeadlinesProvider.notifier).getTopHeadlines(
              category: _selectedCategory?.toLowerCase(),
            );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final newsState = ref.watch(topHeadlinesProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final aiState = ref.watch(aiProvider);
    final hasRecommendations = aiState.recommendations != null &&
        aiState.recommendations!.isNotEmpty;

    return Scaffold(
        appBar: AppBar(
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.primaryDark],
                  ),
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.auto_stories_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              const Text('NewsFlow'),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.search_rounded),
              onPressed: () => context.push('/search'),
            ),
            Stack(
              children: [
                IconButton(
                  icon: const Icon(Icons.notifications_outlined),
                  onPressed: () => context.push('/notifications'),
                ),
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppColors.accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 4),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: () => ref.read(topHeadlinesProvider.notifier).getTopHeadlines(
                category: _selectedCategory?.toLowerCase(),
                refresh: true,
              ),
          child: CustomScrollView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 46,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: AppConstants.categories.length + 1,
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: CategoryChip(
                            label: 'For You',
                            isSelected: _selectedCategory == null,
                            onTap: () {
                              setState(() => _selectedCategory = null);
                              ref
                                  .read(topHeadlinesProvider.notifier)
                                  .getTopHeadlines(refresh: true);
                            },
                          ),
                        );
                      }
                      final category = AppConstants.categories[index - 1];
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: CategoryChip(
                          label: category,
                          isSelected: _selectedCategory == category,
                          onTap: () {
                            setState(() => _selectedCategory = category);
                            ref
                                .read(topHeadlinesProvider.notifier)
                                .getTopHeadlines(
                                  category: category.toLowerCase(),
                                  refresh: true,
                                );
                          },
                        ),
                      );
                    },
                  ),
                ),
              ),
              if (newsState.status == NewsStatus.loading &&
                  newsState.articles.isEmpty) ...[
                const SliverToBoxAdapter(child: CarouselShimmer()),
                const SliverToBoxAdapter(child: ListShimmer()),
              ] else if (newsState.status == NewsStatus.error &&
                  newsState.articles.isEmpty) ...[
                SliverFillRemaining(
                  child: ErrorDisplay(
                    message:
                        newsState.failure?.message ?? 'Failed to load news',
                    onRetry: () => ref
                        .read(topHeadlinesProvider.notifier)
                        .getTopHeadlines(
                          category: _selectedCategory?.toLowerCase(),
                          refresh: true,
                        ),
                  ),
                ),
              ] else ...[
                if (newsState.articles.isNotEmpty && _selectedCategory == null)
                  SliverToBoxAdapter(
                    child: BreakingNewsCarousel(
                      articles: newsState.articles.take(5).toList(),
                      onArticleTap: (article) {
                        final idx = newsState.articles.indexOf(article);
                        _openArticle(article, idx >= 0 ? idx : 0);
                      },
                    ),
                  ),
                if (hasRecommendations && _selectedCategory == null)
                  SliverToBoxAdapter(
                    child: AiRecommendations(
                      recommendations: aiState.recommendations!,
                      isLoading: aiState.recommendationsLoading,
                      onTap: (topic) => context.push('/search', extra: topic),
                    ),
                  ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Row(
                      children: [
                        Container(
                          height: 24,
                          width: 4,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          _selectedCategory ?? 'Latest News',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                              ),
                        ),
                        const Spacer(),
                        Text(
                          newsState.articles.isEmpty
                              ? ''
                              : '${newsState.articles.length} articles',
                          style: const TextStyle(
                            color: AppColors.textTertiary,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (newsState.articles.isEmpty &&
                    newsState.status == NewsStatus.loaded)
                  SliverFillRemaining(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.article_outlined,
                              size: 64,
                              color: isDark
                                  ? AppColors.textTertiary
                                  : AppColors.textSecondary,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No articles found',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _selectedCategory != null
                                  ? 'No articles in "$_selectedCategory" category'
                                  : 'Try selecting a different category',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.textTertiary,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final article = newsState.articles[index];
                      return NewsCard(
                        article: article,
                        onTap: () => _openArticle(article, index),
                      );
                    },
                    childCount: newsState.articles.length,
                  ),
                ),
                if (newsState.status == NewsStatus.loading)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Center(
                        child: SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: isDark
                                ? AppColors.primaryLight
                                : AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      );
  }

  void _openArticle(ArticleEntity article, int index) {
    final allArticles = ref.read(topHeadlinesProvider).articles;
    context.push('/article', extra: {
      'article': article,
      'relatedArticles': allArticles,
      'initialIndex': index,
    });
  }
}
