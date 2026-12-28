import 'package:flutter/widgets.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/settings/settings_item.dart';
import 'package:night_inn/features/settings/settings_strings.dart';

class SettingsScreen extends StatelessWidget {
  const new({required this.items, super.key});

  final List<SettingsItem> items;

  @override
  Widget build(BuildContext context) {
    final sections = [
      for (final section in SettingsSection.values)
        if ([
              for (final item in items)
                if (item.section == section) item,
            ]
            case final rows when rows.isNotEmpty)
          (section, rows),
    ];
    return PixelScreen(
      title: SettingsStrings.title,
      child: ListView.separated(
        padding: const EdgeInsets.all(PixelMetrics.gapSmall),
        itemCount: sections.length,
        separatorBuilder: (_, _) => const SizedBox(height: PixelMetrics.gap),
        itemBuilder: (context, index) {
          final (section, rows) = sections[index];
          return PixelPanel(
            title: SettingsStrings.section(section),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, item) in rows.indexed) ...[
                  if (index > 0) const PixelDivider(),
                  Builder(builder: item.builder),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
