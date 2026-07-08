import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/bookmark/bookmark_provider.dart';
import '../../widgets/common/error_display.dart';
import '../../widgets/common/loading_shimmer.dart';
import '../../widgets/common/cached_network_image_widget.dart';
import '../../core/theme/app_colors.dart';
import 'package:intl/intl.dart';

class BookmarkScreen extends ConsumerWidget {
  const BookmarkScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookmarkState = ref.watch(bookmarkProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Saved'),
      ),
      body: bookmarkState.isLoading
          ? const SingleChildScrollView(
              physics: AlwaysScrollableScrollPhysics(),
              child: ListShimmer(),
            )
          : bookmarkState.bookmarks.isEmpty
              ? EmptyState(
                  message: 'No saved articles',
                  subtitle: 'Bookmark articles to read them later',
                  icon: Icons.bookmark_border_rounded,
                )
              : RefreshIndicator(
                  onRefresh: () =>
                      ref.read(bookmarkProvider.notifier).loadBookmarks(),
                  child: ListView.builder(
                    padding: const EdgeInsets.only(top: 8, bottom: 80),
                    itemCount: bookmarkState.bookmarks.length,
                    itemBuilder: (context, index) {
                      final bookmark = bookmarkState.bookmarks[index];
                      return Dismissible(
                        key: Key(bookmark.articleId),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 24),
                          decoration: BoxDecoration(
                            color: AppColors.error,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          margin: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 4),
                          child: const Icon(Icons.delete_rounded,
                              color: Colors.white, size: 22),
                        ),
                        onDismissed: (_) {
                          ref
                              .read(bookmarkProvider.notifier)
                              .removeBookmark(bookmark.articleId);
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 4),
                          child: GestureDetector(
                            onTap: () {
                              context.push('/article', extra: {
                                'title': bookmark.title,
                                'url': bookmark.url,
                                'urlToImage': bookmark.image,
                                'sourceName': bookmark.sourceName,
                                'description': '',
                                'content': '',
                                'author': '',
                                'publishedAt': bookmark.savedAt,
                                'source': {
                                  'name': bookmark.sourceName ?? ''
                                },
                              });
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                color: isDark
                                    ? AppColors.darkCard
                                    : AppColors.lightCard,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isDark
                                      ? AppColors.darkCard
                                      : AppColors.lightDivider
                                          .withValues(alpha: 0.5),
                                ),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(10),
                                      child: CachedImage(
                                        imageUrl: bookmark.image,
                                        width: 80,
                                        height: 80,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            bookmark.title,
                                            maxLines: 3,
                                            overflow: TextOverflow.ellipsis,
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodyMedium
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w600,
                                                  height: 1.3,
                                                ),
                                          ),
                                          const SizedBox(height: 8),
                                          Row(
                                            children: [
                                              if (bookmark.sourceName != null)
                                                Text(
                                                  bookmark.sourceName!,
                                                  style: const TextStyle(
                                                    fontSize: 11,
                                                    color: AppColors.primary,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              const SizedBox(width: 8),
                                              Text(
                                                DateFormat('MMM d, yyyy')
                                                    .format(bookmark.savedAt),
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  color: AppColors.textTertiary,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.bookmark_rounded,
                                        color: AppColors.primary,
                                        size: 20,
                                      ),
                                      onPressed: () {
                                        ref
                                            .read(bookmarkProvider.notifier)
                                            .removeBookmark(bookmark.articleId);
                                      },
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
