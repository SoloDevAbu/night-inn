import 'package:shared_preferences/shared_preferences.dart';

/// The user's choices, all loaded at startup so that reading never waits.
final class SettingsStore {
  new _(this._preferences, this._values);

  static Future<SettingsStore> open() async {
    final preferences = SharedPreferencesAsync();
    return SettingsStore._(preferences, await preferences.getAll());
  }

  final SharedPreferencesAsync _preferences;

  /// Only what is really on the phone. SharedPreferencesWithCache also keeps
  /// values that it failed to save.
  final Map<String, Object?> _values;

  /// Null if nothing is saved under [key].
  Object? read(String key) => _values[key];

  /// Throws if the phone could not save [value], and then keeps the old one.
  Future<void> write(String key, Object value) async {
    await switch (value) {
      bool() => _preferences.setBool(key, value),
      int() => _preferences.setInt(key, value),
      double() => _preferences.setDouble(key, value),
      String() => _preferences.setString(key, value),
      List<String>() => _preferences.setStringList(key, value),
      _ => throw ArgumentError('$key has a type that cannot be saved'),
    };
    _values[key] = value;
  }
}
