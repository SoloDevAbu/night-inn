import 'dart:io';

import 'package:night_inn/domain/guest/guest.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/night/night_score.dart';

import 'content.dart';
import 'players.dart';
import 'simulation.dart';

/// Shows how 90 nights go for each kind of player, so that a change to
/// lib/domain/balance/ can be judged. Run from the project folder:
/// `dart run tool/balance/simulate.dart`.
///
/// Every number is the median of many players. The targets are checked in
/// test/tool/balance/simulation_test.dart.
void main() {
  const days = 90;
  const players = 100;
  final content = Content.load();
  for (final kind in PlayerKind.values) {
    final runs = [
      for (var seed = 0; seed < players; seed++)
        Simulation(kind, content: content, seed: seed)..run(days),
    ];
    String median(num? Function(Simulation run) read) {
      final values = [for (final run in runs) read(run) ?? double.infinity]
        ..sort();
      final middle = values[players ~/ 2];
      return middle.isFinite ? middle.toStringAsFixed(0) : '-';
    }

    final grades = [
      for (final grade in NightGrade.values.reversed)
        '${grade.name} ${median((run) => run.grades[grade] ?? 0)}',
    ];
    final opened = [
      for (final area in AreaId.values.skip(2))
        '${area.name} ${median((run) => run.openedOn[area])}',
    ];
    final met = [
      for (final rarity in Rarity.values)
        '${rarity.name} ${median((run) => run.metOf(rarity))}',
    ];
    stdout
      ..writeln('${kind.label} (${kind.name})')
      ..writeln('  nights:     ${grades.join(', ')}')
      ..writeln(
        '  coins:      ${median((run) => run.earned[6])} in the first week, '
        '${median((run) => run.total)} in all: '
        '${median((run) => run.fromNights)} for nights, '
        '${median((run) => run.fromQuests)} for quests, '
        '${median((run) => run.fromFriends)} from friends and Plus',
      )
      ..writeln('  opened on:  ${opened.join(', ')}')
      ..writeln(
        '  inn:        ${median((run) => run.levels)} levels, '
        '${median((run) => run.leftToBuy)} coins left to spend',
      )
      ..writeln(
        '  guests:     ${median((run) => run.newGuests.take(7).reduce(_add))} '
        'after a week, ${median((run) => run.newGuests.take(30).reduce(_add))} '
        'after 30 days, ${median((run) => run.book.entries.length)} in all '
        '(${median((run) => run.yearRoundGuests)} of '
        '${content.yearRoundGuests} without festivals). ${met.join(', ')}. '
        '${median((run) => run.longestDrought)} days without a new one',
      )
      ..writeln(
        '  damage:     '
        '${median((run) => run.damage.reduce(_add) / days)} of 100 on average, '
        '${median((run) => run.spentOnRepairs)} coins for repairs',
      );
  }
}

T _add<T extends num>(T a, T b) => a + b as T;
