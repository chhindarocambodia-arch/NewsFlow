import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart' as share;
import '../../domain/entities/article_entity.dart';
import '../../domain/entities/bookmark_entity.dart';
import '../../providers/bookmark/bookmark_provider.dart';
import '../../providers/history/history_provider.dart';
import '../../providers/ai/ai_provider.dart';
import '../../widgets/common/cached_network_image_widget.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/reading_time.dart';
import '../../core/utils/article_content_extractor.dart';
import '../../data/services/local/hive_service.dart';

class ArticleDetailScreen extends ConsumerStatefulWidget {
  final ArticleEntity article;
  final List<ArticleEntity>? relatedArticles;
  final int initialIndex;

  const ArticleDetailScreen({
    super.key,
    required this.article,
    this.relatedArticles,
    this.initialIndex = 0,
  });

  @override
  ConsumerState<ArticleDetailScreen> createState() =>
      _ArticleDetailScreenState();
}

class _ArticleDetailScreenState extends ConsumerState<ArticleDetailScreen> {
  final _scrollController = ScrollController();
  double _progress = 0;
  String? _fullContent;
  bool _loadingFullContent = false;
  FlutterTts? _tts;
  bool _isSpeaking = false;
  bool _ttsAvailable = true;
  double _fontSize = 16.0;
  bool _showFontSlider = false;
  late PageController _pageController;
  late int _currentIndex;

  ArticleEntity get _article {
    final list = widget.relatedArticles;
    if (list != null && _currentIndex < list.length) {
      return list[_currentIndex];
    }
    return widget.article;
  }

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: _currentIndex);
    _fontSize = HiveService.getFontSize();
    _scrollController.addListener(_onScroll);
    ref.read(historyProvider.notifier).addToHistory(BookmarkEntity(
      articleId: _article.url,
      title: _article.title,
      image: _article.urlToImage,
      url: _article.url,
      sourceName: _article.sourceName,
      savedAt: DateTime.now(),
    ));
    _initTts();
    _autoLoadFullContent();
  }

  void _autoLoadFullContent() {
    final a = _article;
    final content = a.content ?? '';
    final stripped = ArticleContentExtractor.stripTruncationSuffix(content);
    final isTruncated = content.contains(RegExp(r'\[\+\d+\s*chars\]'));
    if ((stripped.isEmpty || isTruncated) && a.url.isNotEmpty) {
      _loadFullContent();
    }
  }

  void _initTts() {
    try {
      _tts = FlutterTts();
      _tts!.setCompletionHandler(() {
        if (mounted) setState(() => _isSpeaking = false);
      });
      _tts!.setErrorHandler((msg) {
        debugPrint('TTS error: $msg');
        if (mounted) setState(() => _isSpeaking = false);
      });
    } catch (e) {
      debugPrint('TTS init failed: $e');
      _ttsAvailable = false;
    }
  }

  Future<void> _toggleTts() async {
    if (!_ttsAvailable || _tts == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Text-to-speech not available on this device')),
        );
      }
      return;
    }

    if (_isSpeaking) {
      await _tts!.stop();
      setState(() => _isSpeaking = false);
      return;
    }

    final a = _article;
    final text = [
      a.title,
      a.description,
      _fullContent ?? ArticleContentExtractor.stripTruncationSuffix(a.content ?? ''),
    ]
        .where((s) => s != null && s.isNotEmpty)
        .join('. ')
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .replaceAll(RegExp(r'&[a-z]+;'), '')
        .replaceAll(RegExp(r'[#*_~`\[\](){}=+|\\]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No readable content to speak')),
      );
      return;
    }

    final speechText = text.length > 4000 ? text.substring(0, 4000) : text;

    try {
      await _tts!.setLanguage('en-US');
      await _tts!.setSpeechRate(0.45);
      await _tts!.setPitch(1.0);
      await _tts!.speak(speechText);
      setState(() => _isSpeaking = true);
    } catch (e) {
      await _tts!.stop();
      setState(() => _isSpeaking = false);
      debugPrint('TTS speak failed: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Speech unavailable for this article')),
        );
      }
    }
  }

  Future<void> _loadFullContent() async {
    setState(() => _loadingFullContent = true);
    final content = await ArticleContentExtractor.fetchFullContent(_article.url);
    if (mounted) {
      setState(() {
        _fullContent = content;
        _loadingFullContent = false;
      });
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _pageController.dispose();
    _tts?.stop();
    _tts = null;
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final max = _scrollController.position.maxScrollExtent;
    final current = _scrollController.position.pixels;
    final progress = max > 0 ? (current / max).clamp(0.0, 1.0) : 0.0;
    if ((progress - _progress).abs() > 0.01) {
      setState(() => _progress = progress);
    }
  }

  void _onPageChanged(int index) {
    setState(() {
      _currentIndex = index;
      _fullContent = null;
      _loadingFullContent = false;
      _isSpeaking = false;
      _progress = 0;
      _showFontSlider = false;
    });
    _tts?.stop();
    _scrollController.jumpTo(0);
    _autoLoadFullContent();
  }

  @override
  Widget build(BuildContext context) {
    final article = _article;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pages = widget.relatedArticles ?? [widget.article];

    return Scaffold(
      bottomNavigationBar: _buildActionBar(context, article),
      body: PageView.builder(
        controller: _pageController,
        itemCount: pages.length,
        onPageChanged: _onPageChanged,
        itemBuilder: (_, i) => _buildArticlePage(pages[i], isDark),
      ),
    );
  }

  Widget _buildArticlePage(ArticleEntity article, bool isDark) {
    final isActive = widget.relatedArticles == null || article.url == _article.url;
    return Stack(
      children: [
        CustomScrollView(
          controller: isActive ? _scrollController : ScrollController(),
            slivers: [
          SliverAppBar(
            expandedHeight: 320,
            pinned: true,
            backgroundColor: isDark ? AppColors.darkSurface : AppColors.lightSurface,
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(2.5),
              child: LinearProgressIndicator(
                value: _progress,
                backgroundColor: Colors.transparent,
                color: AppColors.primary,
                minHeight: 2.5,
              ),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(
                    tag: 'article_image_${article.url}',
                    child: CachedImage(
                      imageUrl: article.urlToImage,
                      width: double.infinity,
                      height: 320,
                      fit: BoxFit.cover,
                    ),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.7),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 20,
                    left: 16,
                    right: 16,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.9),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            article.sourceName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              Consumer(
                builder: (context, ref, _) {
                  final bookmarked = ref.watch(bookmarkProvider.select(
                    (s) => s.bookmarks.any((b) => b.articleId == article.url),
                  ));
                  return IconButton(
                    icon: Icon(
                      bookmarked
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_border_rounded,
                      color: bookmarked ? AppColors.primary : null,
                    ),
                    onPressed: () => _toggleBookmark(bookmarked),
                  );
                },
              ),
              IconButton(
                icon: const Icon(Icons.share_rounded),
                onPressed: () => _shareArticle(article),
              ),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    article.title,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          height: 1.25,
                          letterSpacing: -0.5,
                        ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor:
                            AppColors.primary.withValues(alpha: 0.1),
                        child: Text(
                          ((article.author ?? article.sourceName).isNotEmpty
                                  ? article.author ?? article.sourceName
                                  : 'N')
                              .substring(0, 1)
                              .toUpperCase(),
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              article.author ?? article.sourceName,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              DateFormat('MMMM d, yyyy \u2022 HH:mm')
                                  .format(article.publishedAt),
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textTertiary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  if (article.description != null &&
                      article.description!.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkCard
                            : AppColors.primary.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isDark
                              ? AppColors.darkCard
                              : AppColors.primary.withValues(alpha: 0.1),
                        ),
                      ),
                      child: Text(
                        article.description!,
                        style: Theme.of(context)
                            .textTheme
                            .bodyLarge
                            ?.copyWith(
                              height: 1.6,
                              fontWeight: FontWeight.w500,
                              color: isDark
                                  ? AppColors.textLight
                                  : AppColors.textPrimary,
                            ),
                      ),
                  ),
                  if (_showFontSlider) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.format_size, size: 16, color: AppColors.textTertiary),
                        Expanded(
                          child: Slider(
                            value: _fontSize,
                            min: 12.0,
                            max: 28.0,
                            divisions: 16,
                            onChanged: (v) {
                              setState(() => _fontSize = v);
                              HiveService.setFontSize(v);
                            },
                          ),
                        ),
                        Text(
                          '${_fontSize.round()}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textTertiary,
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 20),
                  ],
                  Row(
                    children: [
                      Icon(Icons.schedule_rounded,
                          size: 16, color: AppColors.textTertiary),
                      const SizedBox(width: 6),
                      Text(
                        '${estimateReadingTime(article.content ?? article.description)} min read',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textTertiary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: Icon(
                          Icons.text_fields_rounded,
                          size: 20,
                          color: _showFontSlider
                              ? AppColors.primary
                              : AppColors.textTertiary,
                        ),
                        tooltip: 'Font size',
                        onPressed: () => setState(() => _showFontSlider = !_showFontSlider),
                      ),
                      IconButton(
                        icon: Icon(
                          _isSpeaking
                              ? Icons.stop_circle_outlined
                              : Icons.volume_up_outlined,
                          color: _isSpeaking
                              ? AppColors.primary
                              : (_ttsAvailable
                                  ? AppColors.textTertiary
                                  : AppColors.textTertiary.withValues(alpha: 0.3)),
                        ),
                        tooltip: _isSpeaking ? 'Stop' : 'Read aloud',
                        onPressed: _ttsAvailable ? _toggleTts : null,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  if (_fullContent != null && _fullContent!.isNotEmpty) ...[
                    Text(
                      _fullContent!,
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(
                            fontSize: _fontSize,
                            height: 1.8,
                            color: AppColors.textSecondary,
                          ),
                    ),
                  ] else if (article.content != null &&
                      ArticleContentExtractor.stripTruncationSuffix(article.content).isNotEmpty) ...[
                    Text(
                      ArticleContentExtractor.stripTruncationSuffix(article.content!),
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(
                            fontSize: _fontSize,
                            height: 1.8,
                            color: AppColors.textSecondary,
                          ),
                    ),
                  ] else ...[
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkCard : AppColors.lightBackground,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_rounded,
                            color: AppColors.primary.withValues(alpha: 0.7),
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'This article is sourced from ${article.sourceName}.',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (_fullContent == null &&
                      (article.content == null ||
                          ArticleContentExtractor.stripTruncationSuffix(article.content).isEmpty)) ...[
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _loadingFullContent ? null : _loadFullContent,
                        icon: _loadingFullContent
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.download_rounded, size: 18),
                        label: Text(_loadingFullContent
                            ? 'Loading...'
                            : 'Load Full Article'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: BorderSide(
                              color: AppColors.primary.withValues(alpha: 0.5)),
                          foregroundColor: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ],
      ),
      ],
    );
  }

  Future<void> _toggleBookmark(bool currentlyBookmarked) async {
    final a = _article;
    final notifier = ref.read(bookmarkProvider.notifier);
    if (currentlyBookmarked) {
      await notifier.removeBookmark(a.url);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          _buildSnackBar('Removed from bookmarks', Icons.bookmark_border_rounded),
        );
      }
    } else {
      await notifier.addBookmark(BookmarkEntity(
        articleId: a.url,
        title: a.title,
        image: a.urlToImage,
        url: a.url,
        sourceName: a.sourceName,
        savedAt: DateTime.now(),
      ));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          _buildSnackBar('Saved to bookmarks', Icons.bookmark_rounded),
        );
      }
    }
  }

  Widget _buildActionBar(BuildContext context, ArticleEntity article) {
    return Consumer(
      builder: (context, ref, _) {
        final aiState = ref.watch(aiProvider);
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Container(
          padding: EdgeInsets.only(
            top: 4,
            bottom: MediaQuery.of(context).padding.bottom + 4,
          ),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : Colors.white,
            border: Border(
              top: BorderSide(
                color: isDark ? AppColors.darkDivider : AppColors.lightDivider,
              ),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Row(
              children: [
                _ActionBarButton(
                  icon: aiState.isLoading
                      ? Icons.hourglass_empty_rounded
                      : Icons.auto_awesome_rounded,
                  label: 'Summarize',
                  isLoading: aiState.isLoading,
                  onPressed: aiState.isLoading
                      ? null
                      : () {
                          ref.read(aiProvider.notifier).summarizeArticle(
                            title: article.title,
                            description: article.description,
                            content: article.content,
                          );
                          _showAiSummarySheet(context);
                        },
                ),
                _buildDivider(isDark),
                _ActionBarButton(
                  icon: Icons.translate_rounded,
                  label: aiState.translationLanguage != null
                      ? aiState.translationLanguage!
                      : 'Translate',
                  onPressed:
                      aiState.isLoading ? null : () => _showLanguagePicker(context),
                ),
                _buildDivider(isDark),
                _ActionBarButton(
                  icon: Icons.open_in_new_rounded,
                  label: 'Open',
                  onPressed: () => _openInBrowser(article.url),
                  isPrimary: true,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDivider(bool isDark) {
    return Container(
      width: 1,
      height: 24,
      color: isDark ? AppColors.darkDivider : AppColors.lightDivider,
    );
  }

  SnackBar _buildSnackBar(String message, IconData icon) {
    return SnackBar(
      content: Row(
        children: [
          Icon(icon, color: Colors.white, size: 18),
          const SizedBox(width: 8),
          Text(message),
        ],
      ),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      duration: const Duration(seconds: 2),
    );
  }

  Future<void> _shareArticle(ArticleEntity article) async {
    await share.Share.share(
      '${article.title}\n\n${article.url}',
    );
  }

  static const _languages = [
    'Khmer', 'English', 'Spanish', 'French', 'German',
    'Chinese', 'Japanese', 'Korean', 'Arabic', 'Vietnamese',
    'Thai', 'Hindi', 'Portuguese', 'Russian', 'Italian',
  ];

  void _showLanguagePicker(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        final article = _article;
        final text = [
          article.title,
          article.description,
          article.content,
        ].where((s) => s != null && s.isNotEmpty).join('\n\n');
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text('Translate to', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              SizedBox(
                height: 320,
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    childAspectRatio: 2.2,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                  ),
                  itemCount: _languages.length,
                  itemBuilder: (_, i) {
                    final lang = _languages[i];
                    return InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        Navigator.pop(ctx);
                        ref.read(aiProvider.notifier).translateArticle(
                          text: text,
                          targetLanguage: lang,
                        );
                        _showTranslationSheet(context);
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.darkCard : AppColors.primarySubtle,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Center(
                          child: Text(lang, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                        ),
                      ),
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

  void _showTranslationSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return DraggableScrollableSheet(
          initialChildSize: 0.5,
          minChildSize: 0.3,
          maxChildSize: 0.85,
          expand: false,
          builder: (_, scrollController) {
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40, height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      const Icon(Icons.translate_rounded, color: AppColors.textSecondary, size: 22),
                      const SizedBox(width: 8),
                      Consumer(
                        builder: (_, ref, __) {
                          final lang = ref.watch(aiProvider).translationLanguage ?? '';
                          return Text(
                            'Translation${lang.isNotEmpty ? ' ($lang)' : ''}',
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                          );
                        },
                      ),
                      const Spacer(),
                      Consumer(
                        builder: (_, ref, __) {
                          final aiState = ref.watch(aiProvider);
                          if (aiState.translation == null) return const SizedBox.shrink();
                          return IconButton(
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () => Navigator.of(sheetContext).pop(),
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: Consumer(
                      builder: (_, ref, __) {
                        final aiState = ref.watch(aiProvider);
                        if (aiState.isLoading) {
                          return const Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                CircularProgressIndicator(),
                                SizedBox(height: 16),
                                Text('Translating...'),
                              ],
                            ),
                          );
                        }
                        if (aiState.message != null && aiState.translation == null) {
                          return Center(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.error_outline, size: 48, color: Colors.grey),
                                  const SizedBox(height: 12),
                                  Text(aiState.message!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey)),
                                ],
                              ),
                            ),
                          );
                        }
                        if (aiState.translation != null) {
                          return SingleChildScrollView(
                            controller: scrollController,
                            child: SelectableText(
                              aiState.translation!,
                              style: Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.7),
                            ),
                          );
                        }
                        return const SizedBox.shrink();
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showAiSummarySheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return DraggableScrollableSheet(
          initialChildSize: 0.5,
          minChildSize: 0.3,
          maxChildSize: 0.85,
          expand: false,
          builder: (_, scrollController) {
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      const Icon(Icons.auto_awesome_rounded, color: AppColors.primary, size: 22),
                      const SizedBox(width: 8),
                      Text(
                        'AI Summary',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      Consumer(
                        builder: (_, ref, __) {
                          final aiState = ref.watch(aiProvider);
                          if (aiState.summary == null) return const SizedBox.shrink();
                          return IconButton(
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () => Navigator.of(sheetContext).pop(),
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: Consumer(
                      builder: (_, ref, __) {
                        final aiState = ref.watch(aiProvider);
                        if (aiState.isLoading) {
                          return const Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                CircularProgressIndicator(),
                                SizedBox(height: 16),
                                Text('Generating summary...'),
                              ],
                            ),
                          );
                        }
                        if (aiState.message != null && aiState.summary == null) {
                          return Center(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.error_outline, size: 48, color: Colors.grey),
                                  const SizedBox(height: 12),
                                  Text(
                                    aiState.message!,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(color: Colors.grey),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }
                        if (aiState.summary != null) {
                          return SingleChildScrollView(
                            controller: scrollController,
                            child: SelectableText(
                              aiState.summary!,
                              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                height: 1.7,
                              ),
                            ),
                          );
                        }
                        return const SizedBox.shrink();
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _openInBrowser(String url) async {
    try {
      final uri = Uri.parse(url);
      await launchUrl(uri, mode: LaunchMode.platformDefault);
    } catch (e) {
      debugPrint('Failed to open URL: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open link')),
        );
      }
    }
  }
}

class _ActionBarButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool isPrimary;

  const _ActionBarButton({
    required this.icon,
    required this.label,
    this.onPressed,
    this.isLoading = false,
    this.isPrimary = false,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isLoading)
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: isPrimary ? AppColors.primary : AppColors.textSecondary,
                  ),
                )
              else
                Icon(icon,
                    size: 18,
                    color: isPrimary
                        ? AppColors.primary
                        : AppColors.textSecondary),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: isPrimary
                      ? AppColors.primary
                      : AppColors.textSecondary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
