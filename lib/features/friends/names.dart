import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/friends/friends_strings.dart';

/// A name that someone else chose, short enough for every screen. This app
/// allows 24 characters, but the server takes 200 code points from any other
/// program, and a name must never push the way to block someone off the screen.
String shortName(String name) {
  const mostCharacters = NameDialog.maxLength;
  // One character can be many code points that each take up space.
  const mostCodePoints = 48;
  final kept = StringBuffer();
  var characters = 0;
  var codePoints = 0;
  for (final character in name.characters) {
    characters++;
    codePoints += character.runes.length;
    if (characters > mostCharacters || codePoints > mostCodePoints) {
      if (kept.isEmpty) {
        kept.write(String.fromCharCodes(name.runes.take(mostCharacters)));
      }
      return '$kept…';
    }
    kept.write(character);
  }
  return name;
}

/// Asks for a name that others will see. Closes with the name, or with null if
/// the user changed their mind.
class NameDialog extends StatefulWidget {
  const new({
    required this.title,
    required this.detail,
    required this.label,
    required this.hint,
    this.name = '',
    this.confirmLabel = FriendsStrings.save,
    super.key,
  });

  static const maxLength = 24;

  final String title;
  final String detail;
  final String label;
  final String hint;
  final String name;
  final String confirmLabel;

  @override
  State<NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<NameDialog> {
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
  Widget build(BuildContext context) => PixelDialog(
    title: widget.title,
    actions: [
      PixelButton(label: widget.confirmLabel, onPressed: _save),
      PixelButton(
        label: FriendsStrings.cancel,
        kind: PixelButtonKind.secondary,
        onPressed: () => Navigator.of(context).pop(),
      ),
    ],
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PixelText(widget.detail),
        const SizedBox(height: PixelMetrics.gap),
        PixelTextField(
          controller: _controller,
          label: widget.label,
          hint: widget.hint,
          error: _isEmpty ? FriendsStrings.nameEmpty : null,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          inputFormatters: [
            LengthLimitingTextInputFormatter(NameDialog.maxLength),
          ],
          onChanged: (_) {
            if (_isEmpty) setState(() => _isEmpty = false);
          },
          onSubmitted: (_) => _save(),
        ),
      ],
    ),
  );
}
