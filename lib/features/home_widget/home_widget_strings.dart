import 'package:night_inn/domain/inn/inn.dart';

abstract final class HomeWidgetStrings {
  static const title = 'Home screen widget';
  static const detail = 'See your inn without opening the app';
  static const byHand =
      'Hold a free spot on your home screen, choose Widgets, then Night Inn';

  // Short, because a small widget has room for two lines of about 16 letters.
  static const asleep = 'The inn is open. Sleep well!';
  static const morning = 'Good morning! See who came.';
  static const bedtimeSoon = 'Almost bedtime!';
  static const bedtime = 'Bedtime! Open the inn.';
  static const away = 'The innkeeper misses you.';

  static String guests(int count) => switch (count) {
    0 => 'Waiting for guests.',
    1 => '1 guest is staying.',
    _ => '$count guests are staying.',
  };

  static String damaged(AreaId area) => switch (area) {
    AreaId.lobby => 'The lobby needs repairs.',
    AreaId.bedrooms => 'The bedrooms need repairs.',
    AreaId.kitchen => 'The kitchen needs repairs.',
    AreaId.garden => 'The garden needs repairs.',
    AreaId.tower => 'The tower needs repairs.',
    AreaId.basement => 'The basement needs repairs.',
  };

  /// For screen readers: first the news, then what the picture shows.
  static String label(String message, String picture) => '$message $picture';
}
