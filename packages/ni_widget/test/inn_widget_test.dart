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
    imageLabel: 'The inn at night with three lit windows',
    imagePath: '/widget/inn.png',
  );

  setUp(() {
    phone = FakeInnWidget();
    widget = create(phone);
  });

  test('keeps content for a widget that is placed later', () async {
    expect(await widget.update(content), WidgetUpdate.notPlaced);
    expect(phone.content, content);
    expect(await widget.requestPin(), isTrue);
    expect(await widget.update(content), WidgetUpdate.updated);
  });

  test('accepts that the user places no widget', () async {
    phone.acceptsPin = false;
    expect(await widget.requestPin(), isTrue);
    expect(await widget.update(content), WidgetUpdate.notPlaced);
  });

  test('does not offer a widget if the launcher cannot', () async {
    phone.canPin = false;
    expect(await widget.canRequestPin(), isFalse);
    expect(await widget.requestPin(), isFalse);
  });

  test('says when the phone has no widgets', () async {
    phone.isSupported = false;
    expect(await widget.canRequestPin(), isFalse);
    expect(await widget.update(content), WidgetUpdate.unsupported);
  });
}

class _Host extends WidgetHostApi {
  new(this._phone);

  final FakeInnWidget _phone;

  @override
  Future<WidgetUpdate> update(InnWidgetContent content) =>
      _phone.update(content);

  @override
  Future<bool> canRequestPin() => _phone.canRequestPin();

  @override
  Future<bool> requestPin() => _phone.requestPin();
}
