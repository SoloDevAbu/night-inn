import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/settings/settings_strings.dart';

/// Shows the inn's name and lets the user change it.
class InnNameRow extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = ref.watch(innProvider).value?.name;
    return PixelListRow(
      title: SettingsStrings.innName,
      subtitle: name,
      trailing: const PixelIcon(PixelGlyph.right),
      onTap: name == null ? null : () => _rename(context, ref, name),
    );
  }

  Future<void> _rename(BuildContext context, WidgetRef ref, String name) async {
    // Read now, because this row may be gone when the dialog closes.
    final repository = ref.read(innRepositoryProvider);
    final newName = await showPixelDialog<String>(
      context: context,
      builder: (_) => _InnNameDialog(name: name),
    );
    if (newName != null) await repository.change((inn) => inn.rename(newName));
  }
}

class _InnNameDialog extends StatefulWidget {
  const new({required this.name});

  final String name;

  @override
  State<_InnNameDialog> createState() => _InnNameDialogState();
}

class _InnNameDialogState extends State<_InnNameDialog> {
  /// Fits on the sign of the inn.
  static const _maxLength = 24;

  late final _controller = TextEditingController(text: widget.name);
  bool _isEmpty = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final name = _controller.text.trim();
    if (name.isEmpty) return setState(() => _isEmpty = true);
    Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) {
    return PixelDialog(
      title: SettingsStrings.innNameTitle,
      actions: [
        PixelButton(label: SettingsStrings.save, onPressed: _save),
        PixelButton(
          label: SettingsStrings.cancel,
          kind: PixelButtonKind.secondary,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
      child: PixelTextField(
        controller: _controller,
        label: SettingsStrings.innName,
        hint: SettingsStrings.innNameHint,
        error: _isEmpty ? SettingsStrings.innNameEmpty : null,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        inputFormatters: [LengthLimitingTextInputFormatter(_maxLength)],
        onChanged: (_) {
          if (_isEmpty) setState(() => _isEmpty = false);
        },
        onSubmitted: (_) => _save(),
      ),
    );
  }
}
