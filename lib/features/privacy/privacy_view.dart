import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/privacy/privacy_policy.dart';
import 'package:night_inn/features/privacy/privacy_strings.dart';

/// The whole privacy policy. Needs nothing from the rest of the app, because
/// Health Connect opens it without that.
class PrivacyScreen extends StatefulWidget {
  const new({this.first, super.key});

  /// The heading of the section to show before the others.
  final String? first;

  @override
  State<PrivacyScreen> createState() => _PrivacyScreenState();
}

class _PrivacyScreenState extends State<PrivacyScreen> {
  List<PolicySection> _sections = const [];
  bool _hasFailed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final all = await PrivacyPolicy.load();
      if (!mounted) return;
      setState(
        () => _sections = [
          ...all.where((section) => section.title == widget.first),
          ...all.where((section) => section.title != widget.first),
        ],
      );
    } on Object catch (error, stack) {
      if (mounted) setState(() => _hasFailed = true);
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'night_inn',
          context: ErrorDescription('while opening the privacy policy'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => PixelScreen(
    title: PrivacyStrings.title,
    child: _hasFailed
        ? const Padding(
            padding: EdgeInsets.all(PixelMetrics.gap),
            child: PixelText(PrivacyStrings.failed),
          )
        : ListView.separated(
            padding: const EdgeInsets.all(PixelMetrics.gapSmall),
            itemCount: _sections.length,
            separatorBuilder: (_, _) =>
                const SizedBox(height: PixelMetrics.gap),
            itemBuilder: (_, index) => _Section(_sections[index]),
          ),
  );
}

class _Section extends StatelessWidget {
  const new(this.section);

  final PolicySection section;

  @override
  Widget build(BuildContext context) => PixelPanel(
    title: section.title,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, paragraph) in section.paragraphs.indexed) ...[
          if (index > 0) const SizedBox(height: PixelMetrics.gapSmall),
          PixelText(paragraph),
        ],
      ],
    ),
  );
}
