import 'package:night_inn/data/remote/saved_game.dart';
import 'package:night_inn/domain/economy/wallet.dart';
import 'package:night_inn/domain/guest/guest.dart';
import 'package:night_inn/domain/inn/decoration.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/streak/streak.dart';
import 'package:night_inn/domain/time/local_date.dart';

/// An inn that somebody has played with for a while.
SavedGame savedGame({String name = 'Bat Towers', int coins = 120}) => SavedGame(
  inn: Inn(
    id: 'inn-old',
    name: name,
    seed: 4294967295,
    areas: [
      Area(AreaId.lobby, level: 3, damage: 20),
      Area(AreaId.bedrooms),
      Area(AreaId.kitchen, level: 2),
    ],
  ),
  decorations: const [
    OwnedDecoration(
      id: 'd1',
      decorationId: 'lamp',
      placement: Placement(area: AreaId.lobby, x: 3, y: 0),
    ),
    OwnedDecoration(id: 'd2', decorationId: 'rug'),
  ],
  book: GuestBook([
    GuestEntry(
      guestId: 'sleepy_ghost',
      firstVisit: LocalDate(2026, 5, 1),
      lastVisit: LocalDate(2026, 5, 20),
      visits: 4,
    ),
    GuestEntry(
      guestId: 'bat',
      firstVisit: LocalDate(2026, 5, 21),
      lastVisit: LocalDate(2026, 5, 21),
      visits: 1,
    ),
  ]),
  wallet: Wallet(coins),
  streak: Streak(current: 5, best: 9, candles: 1),
);
