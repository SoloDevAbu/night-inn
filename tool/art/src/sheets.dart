import 'exterior.dart';
import 'rooms/rooms.dart';
import 'sheet.dart';

/// Every sheet in assets/sprites/.
List<Sheet> buildSheets() => [
  Sheet.pack('exterior', exteriorSprites(), width: 512),
  Sheet.pack('rooms', roomSprites(), width: 1920),
];
