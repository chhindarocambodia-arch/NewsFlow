import 'package:http/http.dart' as http;

class ArticleContentExtractor {
  static String stripTruncationSuffix(String? content) {
    if (content == null || content.isEmpty) return '';
    return content.replaceAll(RegExp(r'\s*\[[+]\d+\s*chars\]$'), '');
  }

  static Future<String> fetchFullContent(String url) async {
    try {
      final response = await http.get(
        Uri.parse(url),
        headers: {
          'User-Agent': 'Mozilla/5.0 (compatible; NewsFlow/1.0)',
        },
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode != 200) return '';

      final body = response.body;
      final text = _extractText(body);
      return text.isNotEmpty ? text : '';
    } catch (_) {
      return '';
    }
  }

  static String _extractText(String html) {
    final buffer = StringBuffer();
    var inTag = false;
    var inScript = false;
    var inStyle = false;
    var skip = 0;

    for (int i = 0; i < html.length; i++) {
      if (skip > 0) {
        skip--;
        continue;
      }

      if (html[i] == '<') {
        inTag = true;
        if (html.length > i + 6) {
          final tag = html.substring(i, (i + 20 > html.length) ? html.length : i + 20).toLowerCase();
          if (tag.startsWith('<script')) {
            inScript = true;
          } else if (tag.startsWith('<style')) {
            inStyle = true;
          } else if (tag.startsWith('</script')) {
            inScript = false;
          } else if (tag.startsWith('</style')) {
            inStyle = false;
          } else if (tag.startsWith('<br') || tag.startsWith('<p') || tag.startsWith('<div') || tag.startsWith('<h')) {
            buffer.write('\n');
          }
        }
        continue;
      }

      if (html[i] == '>') {
        inTag = false;
        continue;
      }

      if (inTag || inScript || inStyle) continue;

      if (html[i] == '&') {
        final semi = html.indexOf(';', i);
        if (semi > i && semi - i < 10) {
          final entity = html.substring(i + 1, semi);
          if (entity == 'amp') buffer.write('&');
          else if (entity == 'lt') buffer.write('<');
          else if (entity == 'gt') buffer.write('>');
          else if (entity == 'nbsp') buffer.write(' ');
          else buffer.write(' ');
          skip = semi - i;
          continue;
        }
      }

      buffer.write(html[i]);
    }

    return buffer
        .toString()
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .replaceAll(RegExp(r'^\s+|\s+$', multiLine: true), '')
        .trim();
  }
}
