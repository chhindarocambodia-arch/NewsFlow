import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/history/history_provider.dart';
import '../../widgets/common/error_display.dart';
import '../../widgets/common/loading_shimmer.dart';
import '../../widgets/common/cached_network_image_widget.dart';
import '../../core/theme/app_colors.dart';
import 'package:intl/intl.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyState = ref.watch(historyProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
        title: const Text('Reading History'),
        actions: [
          if (historyState.history.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_rounded),
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                    title: const Text('Clear History'),
                    content: const Text(
                        'Are you sure you want to clear your reading history?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Cancel'),
                      ),
                      ElevatedButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Clear'),
                      ),
                    ],
                  ),
                );
                if (confirm == true) {
                  ref.read(historyProvider.notifier).clearHistory();
                }
              },
            ),
        ],
      ),
      body: historyState.isLoading
          ? const SingleChildScrollView(
              physics: AlwaysScrollableScrollPhysics(),
              child: ListShimmer(),
            )
          : historyState.history.isEmpty
              ? const EmptyState(
                  message: 'No reading history',
                  subtitle: 'Articles you read will appear here',
                  icon: Icons.history_rounded,
                )
              : ListView.builder(
                  padding:
                      const EdgeInsets.symmetric(vertical: 8),
                  itemCount: historyState.history.length,
                  itemBuilder: (context, index) {
                    final item = historyState.history[index];
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 4),
                      child: Dismissible(
                        key: Key(item.url),
                        direction: DismissDirection.endToStart,
                        confirmDismiss: (_) async {
                          return await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text('Remove'),
                              content: const Text(
                                  'Remove this item from history?'),
                              actions: [
                                TextButton(
                                  onPressed: () => ctx.pop(false),
                                  child: const Text('Cancel'),
                                ),
                                TextButton(
                                  onPressed: () => ctx.pop(true),
                                  child: const Text('Remove'),
                                ),
                              ],
                            ),
                          );
                        },
                        onDismissed: (_) {
                          ref
                              .read(historyProvider.notifier)
                              .removeItem(item.url);
                        },
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 24),
                          decoration: BoxDecoration(
                            color: Colors.red.shade400,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.delete_rounded,
                              color: Colors.white),
                        ),
                        child: GestureDetector(
                        onTap: () {
                          context.push('/article', extra: {
                            'title': item.title,
                            'url': item.url,
                            'urlToImage': item.image,
                            'sourceName': item.sourceName,
                            'description': '',
                            'content': '',
                            'author': '',
                            'publishedAt': item.savedAt,
                            'source': {'name': item.sourceName ?? ''},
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
                                  ? AppColors.darkDivider.withValues(alpha: 0.3)
                                  : AppColors.lightDivider
                                      .withValues(alpha: 0.5),
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: CachedImage(
                                    imageUrl: item.image,
                                    width: 72,
                                    height: 72,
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
                                        item.title,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w600,
                                              height: 1.3,
                                            ),
                                      ),
                                      const SizedBox(height: 6),
                                      if (item.sourceName != null)
                                        Text(
                                          item.sourceName!,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: AppColors.primary,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      const SizedBox(height: 4),
                                      Text(
                                        DateFormat('MMM d, yyyy \u2022 HH:mm')
                                            .format(item.savedAt),
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: AppColors.textTertiary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(Icons.chevron_right_rounded,
                                    color: AppColors.textTertiary, size: 20),
                              ],
                            ),
                          ),
                        ),
                      ),
                      ),
                    );
                  },
                ),
    );
  }
}
