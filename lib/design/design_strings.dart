/// Every word that the UI kit itself says. Screens pass in all other text.
abstract final class DesignStrings {
  static const closeDialog = 'Close dialog';
  static const back = 'Back';
  static const cancel = 'Cancel';
  static const hour = 'Hour';
  static const minute = 'Minute';
  static const am = 'AM';
  static const pm = 'PM';
  static const cut = 'Cut';
  static const copy = 'Copy';
  static const paste = 'Paste';
  static const selectAll = 'Select all';
  static String increase(String part) => '$part up';
  static String decrease(String part) => '$part down';

  /// For screen readers, when the same control stands on a screen twice. Ends
  /// with the words on the control, so that voice control finds it.
  static String partOf(String whole, String part) => '$whole. $part';
  static String percent(int value) => '$value%';
}
