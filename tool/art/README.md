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

Draw a room in this order: `back`, decorations, guests, `front`, damage, and
`lights` after any darkening for the night.

### `rooms.json`

| Sprite | What it is |
| --- | --- |
| `<area>_<level>_back` | The room, for every `AreaId` and level 1 to 5. Two frames where a fire burns. Window panes and the garden's sky are see-through |
| `<area>_<level>_front` | What stands in front of guests, such as the desk |
| `<area>_lights` | Lit lamps and fire with their glow, the same for every level |
| `<area>_locked` | The area while it is closed |
| `<area>_<look>` | Damage for each `DamageLook` except `none`. Each one includes the lighter ones |

- Tower, bedrooms, lobby and basement have a stairs door at x = 132 to 156.
- The lobby's right side, both sides of the kitchen and the garden's left side
  are open.
- Beds are centered on x = 24, 64 and 104. Draw sleepers, then the front, then
  anyone who walks past, because the front of the bedrooms only covers sleepers.
- The innkeeper's place is behind the desk, centered on x = 82.

### `exterior.json`

Roofs sit centered on a room with their last row touching its top. `wall_left`
and `wall_right` are the outer edges of one floor. `ground` repeats sideways.

## Characters

Feet are on the last row and centered. Characters face right, so mirror them to
walk left.

| Sheet | Sprites | Size |
| --- | --- | --- |
| `guests.json` | `<guest id>_idle`, `_walk`, `_sleep` | 24x32 |
| `staff.json` | `innkeeper_idle`, `_walk`, `_sleep` | 24x32 |
| `monsters.json` | `<MonsterKind name>_idle`, `_move`, `_attack` | 48x48 |

`_sleep` is for lying in bed: it is lifted so that even a small guest's face
shows above the blanket.
