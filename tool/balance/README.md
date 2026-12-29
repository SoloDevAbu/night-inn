# Balance

The numbers that decide how generous the game is are in `lib/domain/balance/`.
This plays 90 nights with them, with the real rules and content, for several
kinds of player:

```sh
dart run tool/balance/simulate.dart
```

The players are in `players.dart`. How they sleep is a guess, not a measurement.
Whoever has real numbers should put them there.

What the game should feel like is written down as targets in
`test/tool/balance/simulation_test.dart`, such as "the kitchen opens in the first
week". After changing a number, run both.

Not in here: festival decorations, the shared inn, and gifts that friends pay
for.
