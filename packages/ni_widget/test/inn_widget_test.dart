import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:ni_widget/ni_widget.dart';
import 'package:ni_widget/ni_widget_fake.dart';
import 'package:ni_widget/src/messages.g.dart';

/// Runs the same expectations against the fake and against the native client,
/// whose Android side is played by the fake. So the two cannot drift apart, and
/// everything that crosses to Android and back is checked.
void main() {
  group('fake', () => _contract((phone) => phone));
  group('native', () => _contract((phone) => NativeInnWidget(_Host(phone))));
}

void _contract(InnWidget Function(FakeInnWidget phone) create) {
  late FakeInnWidget phone;
  late InnWidget widget;

  final content = InnWidgetContent(
    title: 'Night Inn',
    message: '3 guests are staying',
    label: 'The inn at night with three lit windows',
    picture: 'night',
  );

  final morningContent = InnWidgetContent(
    title: 'Night Inn',
    message: 'See who came',
    label: 'The inn at sunrise',
  );
  final night = InnWidgetPicture(
    png: Uint8List.fromList([1, 2, 3]),
    focusLeft: 4,
    focusTop: 5,
    focusWidth: 6,
    focusHeight: 7,
  );
  final pictures = {'night': night};
  final morning = DateTime.utc(2026, 12, 29, 1, 30);
  final entries = [
    InnWidgetEntry(from: DateTime.utc(2026, 12, 28, 17), content: content),
    InnWidgetEntry(from: morning, content: morningContent),
  ];

  late DateTime now;

  setUp(() {
    now = DateTime.utc(2026, 12, 28, 17);
    phone = FakeInnWidget(now: () => now);
    widget = create(phone);
  });

  test('keeps content for a widget that is placed later', () async {
    expect(
      await widget.update(entries, pictures: pictures),
      WidgetUpdate.notPlaced,
    );
    expect(phone.content, content);
    expect(await widget.requestPin(), isTrue);
    expect(
      await widget.update(entries, pictures: pictures),
      WidgetUpdate.updated,
    );
  });

  test('changes at the right moment without another update', () async {
    await widget.update(entries, pictures: pictures);
    now = morning.subtract(const Duration(milliseconds: 1));
    expect(phone.content, content);
    expect(phone.picture, night);
    now = morning;
    expect(phone.content, morningContent);
    expect(phone.picture, isNull);
  });

  test('shows the first entry at once', () async {
    now = DateTime.utc(2026, 12, 28);
    await widget.update(entries, pictures: pictures);
    expect(phone.content, content);
  });

  test('refuses entries that leave open what to show', () async {
    await expectLater(widget.update([]), throwsArgumentError);
    await expectLater(
      widget.update(entries.reversed.toList(), pictures: pictures),
      throwsArgumentError,
    );
    await expectLater(
      widget.update([entries.first, entries.first], pictures: pictures),
      throwsArgumentError,
    );
  });

  test('refuses an entry whose picture is missing', () async {
    await expectLater(widget.update(entries), throwsArgumentError);
  });

  test('accepts that the user places no widget', () async {
    phone.acceptsPin = false;
    expect(await widget.requestPin(), isTrue);
    expect(
      await widget.update(entries, pictures: pictures),
      WidgetUpdate.notPlaced,
    );
  });

  test('does not offer a widget if the launcher cannot', () async {
    phone.canPin = false;
    expect(await widget.canRequestPin(), isFalse);
    expect(await widget.requestPin(), isFalse);
  });

  test('says when the phone has no widgets', () async {
    phone.isSupported = false;
    expect(await widget.canRequestPin(), isFalse);
    expect(
      await widget.update(entries, pictures: pictures),
      WidgetUpdate.unsupported,
    );
  });
}

class _Host extends WidgetHostApi {
  new(this._phone);

  final FakeInnWidget _phone;

  @override
  Future<WidgetUpdate> update(
    List<EntryMessage> entries,
    Map<String, InnWidgetPicture> pictures,
  ) => _phone.update([
    for (final entry in entries)
      InnWidgetEntry(
        from: DateTime.fromMillisecondsSinceEpoch(entry.fromMs, isUtc: true),
        content: entry.content,
      ),
  ], pictures: pictures);

  @override
  Future<bool> canRequestPin() => _phone.canRequestPin();

  @override
  Future<bool> requestPin() => _phone.requestPin();
}
