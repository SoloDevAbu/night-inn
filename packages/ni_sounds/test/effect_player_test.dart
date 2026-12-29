import 'package:flutter_test/flutter_test.dart';
import 'package:ni_sounds/ni_sounds.dart';
import 'package:ni_sounds/ni_sounds_fake.dart';
import 'package:ni_sounds/src/messages.g.dart';

/// The same expectations for the fake and for the native client, whose Android
/// side is played by the fake.
void main() {
  group('fake', () => _contract((phone) => phone));
  group('native', () => _contract((phone) => NativeEffectPlayer(_Host(phone))));
}

void _contract(EffectPlayer Function(FakeEffectPlayer phone) create) {
  late FakeEffectPlayer phone;
  late EffectPlayer player;

  setUp(() {
    phone = FakeEffectPlayer();
    player = create(phone);
  });

  test('plays what is loaded', () async {
    await player.prepare(['tap.wav', 'bell.wav']);
    expect(await player.play('tap.wav'), isTrue);
    expect(await player.play('other.wav'), isFalse);
    expect(phone.played, ['tap.wav']);
  });

  test('is silent after a release until it is prepared again', () async {
    await player.prepare(['tap.wav']);
    await player.release();
    expect(await player.play('tap.wav'), isFalse);
    await player.prepare(['tap.wav']);
    expect(await player.play('tap.wav'), isTrue);
  });

  test('says so when the phone keeps it quiet', () async {
    await player.prepare(['tap.wav']);
    phone.isSilenced = true;
    expect(await player.play('tap.wav'), isFalse);
    expect(phone.played, isEmpty);
  });
}

class _Host extends EffectsHostApi {
  new(this._phone);

  final FakeEffectPlayer _phone;

  @override
  Future<void> prepare(List<String> assets) => _phone.prepare(assets);

  @override
  Future<bool> play(String asset) => _phone.play(asset);

  @override
  Future<void> release() => _phone.release();
}
