import 'package:ni_blocking/ni_blocking.dart';
import 'package:night_inn/domain/time/local_date.dart';

/// Drawn by test/features/blocking/closed_inn_test.dart. One image pixel is one
/// art pixel, so it must be scaled by whole numbers and without smoothing.
const String closedInnImage = 'assets/blocking/closed_inn.png';

final blockingNotice = BlockingNotice(
  title: 'The inn is open',
  message: 'Your apps are closed until morning.',
  actionLabel: 'Emergency unlock',
);

const List<(String, String)> _signs = [
  ('Shh! Guests are asleep', 'This app is closed until morning. So are you.'),
  ('Closed for the night', 'The ghost has the key, and the ghost is asleep.'),
  ('Not on my night shift', 'The scrolling will still be there tomorrow.'),
  ('The door creaks...', 'Something in the cellar heard that. Back to bed!'),
  ('Nobody is home', 'Every post in here is asleep. Try it yourself.'),
  ('Do not disturb', 'A vampire just got the baby to sleep. Tiptoe away.'),
  ('Lights out', 'The candles are paid by the hour. Good night!'),
];

/// What the block screen says all night long. The next night says something
/// else.
BlockScreen blockScreenOf(LocalDate night) {
  final days = night.daysSince(LocalDate(2026, 1, 1));
  final (title, message) = _signs[days % _signs.length];
  return BlockScreen(
    title: title,
    message: message,
    closeLabel: 'Back to bed',
    unlockLabel: 'Emergency unlock',
    imageAsset: closedInnImage,
  );
}
