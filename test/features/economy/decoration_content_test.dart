import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/inn/placement_rules.dart';
import 'package:night_inn/features/economy/economy.dart';

import '../../../tool/art/src/furniture.dart';
import 'support.dart';

void main() {
  final catalog = readCatalog();

  test('has every piece of furniture that has a picture', () {
    expect(
      {for (final item in catalog.items) item.id},
      {...floorPieces.keys, ...wallPieces.keys},
    );
  });

  test('sizes and places match the pictures', () {
    for (final item in catalog.items) {
      final piece = floorPieces[item.id] ?? wallPieces[item.id]!;
      expect(
        item.footprint,
        Footprint(
          columns: piece.columns,
          rows: piece.rows,
          mount: floorPieces.containsKey(item.id) ? Mount.floor : Mount.wall,
        ),
        reason: item.id,
      );
    }
  });

  test('every piece fits into each of its rooms', () {
    for (final item in catalog.items) {
      for (final area in item.decoration.areas) {
        expect(
          PlacementRules.firstFree(item.footprint, area, const []),
          isNotNull,
          reason: '${item.id} ${area.name}',
        );
      }
    }
  });

  test('every room has something of its own and something cheap', () {
    for (final area in AreaId.values) {
      final prices = [
        for (final item in catalog.forCoins)
          if (item.decoration.areas.contains(area)) item.price,
      ];
      expect(prices.length, greaterThanOrEqualTo(10), reason: area.name);
      expect(prices, contains(lessThanOrEqualTo(30)), reason: area.name);
    }
  });

  test('names are unique and texts are clean', () {
    expect({
      for (final item in catalog.items) item.name,
    }, hasLength(catalog.items.length));
    for (final item in catalog.items) {
      for (final text in [item.name, item.look]) {
        expect(text.trim(), text);
        expect(text, isNotEmpty);
        expect(text, isNot(endsWith('.')), reason: item.id);
      }
    }
  });

  group('parse', () {
    Map<String, Object?> lamp() => {
      'id': 'lamp',
      'name': 'Lamp',
      'price': 5,
      'mount': 'wall',
      'columns': 1,
      'rows': 1,
      'areas': ['lobby'],
      'look': 'A lamp',
    };
    DecorationCatalog parse(List<Object?> items) =>
        DecorationCatalog.parse(jsonEncode({'decorations': items}));

    test('reads a good file', () {
      expect(parse([lamp()])['lamp']!.price, 5);
      expect(parse([lamp()])['other'], isNull);
    });

    test('a piece in a pack has no price in coins', () {
      final catalog = parse([
        lamp(),
        lamp()
          ..remove('price')
          ..['id'] = 'moon'
          ..['pack'] = 'spooky',
      ]);
      expect([for (final item in catalog.forCoins) item.id], ['lamp']);
      expect([for (final item in catalog.inPack('spooky')) item.id], ['moon']);
      expect(catalog.inPack('other'), isEmpty);
    });

    test('a piece of an event is not sold all year', () {
      final catalog = parse([
        lamp(),
        lamp()
          ..['id'] = 'moon'
          ..['event'] = 'harvest',
      ]);
      expect([for (final item in catalog.forCoins) item.id], ['lamp']);
      expect(
        [for (final item in catalog.inEvent('harvest')) item.id],
        ['moon'],
      );
      expect(catalog.inEvent('other'), isEmpty);
    });

    test('names what is wrong', () {
      for (final (key, value) in <(String, Object?)>[
        ('id', null),
        ('price', 0),
        ('price', null),
        ('pack', 'spooky'),
        ('event', 3),
        ('mount', 'ceiling'),
        ('columns', 11),
        ('rows', 6),
        ('areas', <String>[]),
        ('areas', ['lobby', 'attic']),
      ]) {
        expect(
          () => parse([lamp()..[key] = value]),
          throwsFormatException,
          reason: '$key $value',
        );
      }
      expect(
        () => parse([
          lamp()
            ..remove('price')
            ..['pack'] = 'spooky'
            ..['event'] = 'harvest',
        ]),
        throwsFormatException,
      );
      expect(() => parse([lamp(), lamp()]), throwsFormatException);
      expect(() => DecorationCatalog.parse('[]'), throwsFormatException);
    });
  });
}
