import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/settings/settings_strings.dart';

/// The licenses of everything in the app, by the name of what they cover.
final FutureProvider<Map<String, List<LicenseEntry>>> licensesProvider =
    FutureProvider.autoDispose<Map<String, List<LicenseEntry>>>((_) async {
      final byPackage = <String, List<LicenseEntry>>{};
      await for (final license in LicenseRegistry.licenses) {
        for (final package in license.packages) {
          (byPackage[package] ??= []).add(license);
        }
      }
      final names = byPackage.keys.toList()
        ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
      return {for (final name in names) name: byPackage[name]!};
    });

class LicensesScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final packages = ref.watch(licensesProvider).value?.keys.toList();
    return PixelScreen(
      title: SettingsStrings.licenses,
      child: packages == null
          ? const _Loading()
          : PixelListView(
              itemCount: packages.length,
              itemBuilder: (context, index) => PixelListRow(
                title: packages[index],
                trailing: const PixelIcon(PixelGlyph.right),
                onTap: () => context.push(
                  '/settings/licenses/${Uri.encodeComponent(packages[index])}',
                ),
              ),
            ),
    );
  }
}

class LicenseTextScreen extends ConsumerWidget {
  const new({required this.package, super.key});

  final String package;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final licenses = ref.watch(licensesProvider).value;
    final paragraphs = [
      for (final license in licenses?[package] ?? const <LicenseEntry>[])
        ...license.paragraphs,
    ];
    return PixelScreen(
      title: package,
      child: licenses == null
          ? const _Loading()
          : ListView.builder(
              padding: const EdgeInsets.all(PixelMetrics.gapSmall),
              itemCount: paragraphs.length,
              itemBuilder: (_, index) => Padding(
                padding: const EdgeInsets.only(bottom: PixelMetrics.gap),
                child: PixelText(paragraphs[index].text),
              ),
            ),
    );
  }
}

class _Loading extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(PixelMetrics.gap),
    child: PixelText(SettingsStrings.licensesLoading),
  );
}
