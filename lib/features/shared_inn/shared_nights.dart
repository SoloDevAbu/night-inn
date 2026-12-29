import 'package:night_inn/data/night/night_repository.dart';
import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/data/settings/settings_store.dart';
import 'package:night_inn/domain/balance/shared_inn_balance.dart';
import 'package:night_inn/domain/core/utc.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/time/local_time_zone.dart';
import 'package:night_inn/features/shared_inn/shared_inn_server.dart';

/// Tells the shared inn what the nights of the user do to it.
final class SharedNights {
  new({
    required this._server,
    required this._settings,
    required this._nights,
    required this._clock,
    required this._zone,
  });

  /// The user and the date of each night that the server knows.
  static const settingKey = 'shared_inn.nights';

  /// The server takes no older ones.
  static const _days = 7;

  final SharedInnServer _server;
  final SettingsStore _settings;
  final NightRepository _nights;
  final UtcClock _clock;
  final LocalTimeZone _zone;
  Future<void> _last = Future.value();

  /// Sends the settled nights of [me] that the server does not know yet. The
  /// rooms of [inn] decide what they pay. Returns whether any of them counted.
  Future<bool> report(String me, Inn inn) {
    // One after the other, or two would send the same night.
    final result = _last.then((_) => _report(me, inn));
    _last = result.then((_) {}, onError: (_) {});
    return result;
  }

  Future<bool> _report(String me, Inn inn) async {
    final today = _zone.dateAt(_clock());
    final first = today.addDays(-_days);
    final sent = switch (_settings.read(settingKey)) {
      final List<Object?> list => list.whereType<String>().toSet(),
      _ => <String>{},
    };
    final keys = {
      for (var day = 0; day <= _days; day++) '$me|${first.addDays(day)}',
    };
    var counted = false;
    // By date, because a date can come twice after a flight west. The first
    // night counts, as on the server.
    for (final record in await _nights.loadHistory(first, today)) {
      final date = record.night.plan.date;
      final key = '$me|$date';
      final result = record.result;
      if (result == null || sent.contains(key)) continue;
      final reply = await _server.addNight(
        date,
        SharedInnBalance.night(result.grade, inn),
      );
      // Again with the next night, or when the app starts.
      if (reply.problem == BackendProblem.refused) continue;
      if (reply is! Done<bool>) return counted;
      counted |= reply.value;
      sent.add(key);
      // Only what can still be asked for, and what others on this phone did.
      await _settings.write(settingKey, [
        for (final key in sent)
          if (keys.contains(key) || !key.startsWith('$me|')) key,
      ]);
    }
    return counted;
  }
}
