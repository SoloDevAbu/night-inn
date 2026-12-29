# Sprites

All sprites are original and drawn in code, in `tool/art/src/`. This writes them
to `assets/sprites/` as one image and one JSON file per sheet, which
`PixelSpriteSheet.load` reads:

```sh
dart run tool/art/build.dart
```

`test/tool/art/art_test.dart` fails if the files there do not match the code, or
if something that the game needs has no sprite. Never edit the files by hand,
and look at every changed image before you commit it.

## The inn

The inn is a side-view cutaway. A room is 160x96 pixels, which is 10x6 tiles of
16. The wall ends at y = 80, and the last row of everyone's feet touches y = 88.
Tower, bedrooms, lobby and basement are stacked. The kitchen is right of the
lobby and the garden right of the kitchen.

Draw a room in this order: `back`, the `back` of its damage, `lights`,
decorations, guests, `front`, the `front` of its damage. Darken the room for the
night before you draw the `lights`.

### `rooms.json`

| Sprite | What it is |
| --- | --- |
| `<area>_<level>_back` | The room, for every `AreaId` and level 1 to 5. Two frames where a fire burns. Window panes and the garden's sky are see-through |
| `<area>_<level>_front` | What stands in front of guests, such as the desk |
| `<area>_lights` | Lit lamps and fire with their glow, the same for every level. Two frames where a fire burns: show the same frame as `back` |
| `<area>_locked` | The area while it is closed |
| `<area>_<look>_back` | Marks on the wall and floor for each `DamageLook` except `none`. Each look includes the lighter ones |
| `<area>_<look>_front` | The rubble that lies in front of everyone |

- Tower, bedrooms, lobby and basement have a stairs door at x = 132 to 156.
- The lobby's right side, both sides of the kitchen and the garden's left side
  are open.
- Beds are centered on x = 24, 64 and 104. Draw sleepers, then the front, then
  anyone who walks past, because the front of the bedrooms only covers sleepers. The top row of
  a sleeper's frame is y = 55, one higher than for someone standing, or else
  their feet show below the blanket.
- The innkeeper's place is behind the desk, centered on x = 82.

### `exterior.json`

`roof_bedrooms` and `roof_tower` sit centered on their room with the last row
touching its top. `roof_kitchen` starts at the kitchen's left edge, so that it
leans on the main building. The `_lights` sprites have the size of their roof
and hold only its lit window. Clouds come in night and `_day` colors. `wall_left` and `wall_right` are the outer edges of one floor. `ground` repeats sideways.

## Characters

Stand the last row of the frame on the floor. Whoever walks has their feet there,
and ghosts and other floating guests hover a few pixels above it. Characters are
centered and face right, so mirror them to walk left.

| Sheet | Sprites | Size |
| --- | --- | --- |
| `guests.json` | `<guest id>_idle`, `_walk`, `_sleep` | 24x32 |
| `staff.json` | `innkeeper_idle`, `_walk`, `_sleep` | 24x32 |
| `monsters.json` | `<MonsterKind name>_idle`, `_move`, `_attack` | 48x48 |

`_sleep` is for lying in bed, with closed eyes. It is lifted to the top of its
frame, so that even a small guest shows above the blanket.

To add a guest, write it into a list in `src/guests/` under its id. The guests
of the festivals are in `seasonal.dart` there.

## `furniture.json`

Decorations, named so that each can be used as a `Decoration` id. Their sizes
are whole tiles. The pieces in `floorPieces` in `src/furniture.dart` stand with
their last row on the floor, and those in `wallPieces` hang on the wall. `src/packs.dart` has the pieces of
the decoration packs. `src/seasonal.dart` has those of the festivals.

## `festivals.json`

What the inn looks like during a seasonal event, for every id in
`assets/content/events/events.json`. Drawn in `src/festivals.dart`.

| Sprite | What it is |
| --- | --- |
| `<id>_garland` | Hangs from the ceiling of every indoor room, 160 wide |
| `<id>_garland_lights` | The parts of it that shine in the dark, at the same place |
| `<id>_yard_left`, `<id>_yard_right` | Stand beside the inn, below the sign and right of the garden |
| `<id>_drift` | What floats through the air, in all the ways it turns. Only for some |
| `<id>_ground` | What lies on the grass. Repeats sideways. Only for some |

How things move through the air is in `lib/game/events/festival_look.dart`.
