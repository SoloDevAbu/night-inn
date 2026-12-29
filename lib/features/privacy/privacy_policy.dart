import 'package:flutter/services.dart';
import 'package:night_inn/domain/core/value.dart';

/// A part of the policy with its heading.
final class PolicySection extends Value {
  new(this.title, Iterable<String> paragraphs)
    : paragraphs = List.unmodifiable(paragraphs);

  final String title;

  /// A point of a list starts with a dash.
  final List<String> paragraphs;

  @override
  List<Object?> get props => [title, paragraphs];
}

/// The privacy policy, read from docs/PRIVACY.md. So the app, the page behind
/// the link in Health Connect and the page in the store can never say different
/// things, which Google Play asks for.
abstract final class PrivacyPolicy {
  static const asset = 'docs/PRIVACY.md';

  static Future<List<PolicySection>> load() async =>
      parse(await rootBundle.loadString(asset, cache: false));

  /// Knows only what the policy uses: headings, paragraphs and lists. Text
  /// before the first `##` belongs to the title of the page.
  static List<PolicySection> parse(String markdown) {
    final sections = <PolicySection>[];
    var title = '';
    var paragraphs = <String>[];
    var isOpen = false;
    void finish() {
      if (paragraphs.isNotEmpty) sections.add(PolicySection(title, paragraphs));
      paragraphs = [];
      isOpen = false;
    }

    for (final raw in markdown.split('\n')) {
      final line = raw.trim();
      if (line.startsWith('#')) {
        finish();
        title = line.replaceFirst(RegExp('^#+ '), '');
      } else if (line.isEmpty) {
        isOpen = false;
      } else if (isOpen && !line.startsWith('- ')) {
        paragraphs.last = '${paragraphs.last} $line';
      } else {
        paragraphs.add(line);
        isOpen = true;
      }
    }
    finish();
    return sections;
  }
}
