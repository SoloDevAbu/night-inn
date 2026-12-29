import 'exterior.dart';
import 'festivals.dart';
import 'furniture.dart';
import 'guests/common.dart';
import 'guests/doll.dart';
import 'guests/grand.dart';
import 'guests/rare.dart';
import 'guests/seasonal.dart';
import 'guests/staff.dart';
import 'guests/uncommon.dart';
import 'monsters.dart';
import 'rooms/rooms.dart';
import 'sheet.dart';

/// Every sheet in assets/sprites/.
List<Sheet> buildSheets() => [
  Sheet.pack('exterior', exteriorSprites(), width: 512),
  Sheet.pack('festivals', festivalSprites(), width: 512),
  Sheet.pack('furniture', furnitureSprites(), width: 512),
  Sheet.pack('guests', [
    for (final guests in [
      commonGuests,
      uncommonGuests,
      rareGuests,
      grandGuests,
      seasonalGuests,
    ])
      ..._characters(guests),
  ], width: 960),
  Sheet.pack('monsters', monsterSprites(), width: 576),
  Sheet.pack('rooms', roomSprites(), width: 1920),
  Sheet.pack('staff', _characters(staff), width: 240),
];

List<Sprite> _characters(Map<String, DrawDoll> characters) => [
  for (final MapEntry(key: id, value: draw) in characters.entries)
    ...dollSprites(id, draw),
];
