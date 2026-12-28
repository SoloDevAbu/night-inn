import '../colors.dart';
import 'doll.dart';

/// The ones who run the inn.
final Map<String, DrawDoll> staff = {
  // A round, friendly ghost in a waistcoat and nightcap, with a lantern.
  'innkeeper': (d) {
    ghostBody(d, Tones.ghost, top: 6);
    d.body
      ..form(Tones.wine, (m) {
        m
          ..rect(5, 17, 14, 8, 1)
          ..poly([(10, 17), (15, 17), (12, 23)], 0);
      })
      ..dots([(12, 22), (12, 24)], Ink.gold[3])
      ..shape([(4, 10), (8, 3), (15, 3), (20, 10)], Tones.navy)
      ..form(Tones.navy, (m) => m.path([(7, 5), (4, 8), (3, 12)], 1, thick: 2))
      ..rect(4, 9, 16, 2, Ink.gray[6])
      ..ball(1, 12 + d.sway, 4, 4, Tones.gold)
      ..rect(9, 16, 7, 1, Ink.gray[4])
      ..rect(8, 15, 3, 1, Ink.gray[4])
      ..rect(14, 15, 3, 1, Ink.gray[4])
      ..box(18, 18, 5, 2, Tones.brass)
      ..rect(19, 20, 3, 4, d.sway == 0 ? Ink.gold[4] : Ink.gold[3])
      ..box(18, 24, 5, 2, Tones.brass)
      ..rect(20, 16, 1, 2, Ink.gold[2]);
    d
      ..eyes(10, 14, 12)
      ..blush(7, 16, 14);
  },
};
