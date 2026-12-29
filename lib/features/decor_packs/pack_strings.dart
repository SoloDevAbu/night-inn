abstract final class PackStrings {
  static const title = 'Decoration packs';
  static const teaser = 'Whole sets of furniture, bought once';

  static const intro =
      'Six pieces in every pack, for any inn from the first day on. You pay '
      'once and keep them forever. The shop for coins stays as it is.';

  static const yours = 'This one is yours.';
  static const decorate = 'Decorate with it';
  static String buy(String price) => 'Buy for $price';
  static const asking = 'Asking for the price...';
  static const notForSale = 'Not for sale right now.';

  static String bought(String pack) =>
      '$pack is yours! The pieces are in your storage.';
  static String pending(String pack) =>
      'Your payment is still on its way. $pack arrives by itself after that.';
  static const restored = 'Your packs are back in your storage.';
  static const nothingToRestore =
      'This Google account has not bought any packs.';

  static const loading = 'Unpacking the boxes...';
  static const failed = 'The boxes are stuck. Everything you own is safe.';
}
