import 'package:night_inn/data/remote/saved_game.dart';
import 'package:night_inn/domain/core/value.dart';

/// Who the server thinks this phone belongs to.
final class Account extends Value {
  const new({required this.id, this.email});

  final String id;

  /// Null for a guest: a user who has not made an account yet. Nobody can get
  /// a guest's data back once the phone has lost it.
  final String? email;

  bool get isGuest => email == null;

  @override
  List<Object?> get props => [id, email];
}

/// Why the server did not do what it was asked.
enum BackendProblem {
  /// No connection, or the server has trouble. Trying again later helps.
  unreachable,

  /// Too many tries. Waiting helps.
  tooMany,

  /// The account is gone or this phone was signed out of it.
  signedOut,

  wrongCode,
  badEmail,

  /// The server will not accept this, however often it is sent.
  refused,
}

/// What came back from the server.
sealed class Reply<T> {
  const new();

  /// Null if it worked.
  BackendProblem? get problem;
}

final class Done<T> extends Reply<T> {
  const new(this.value);

  final T value;

  @override
  BackendProblem? get problem => null;
}

final class Failed<T> extends Reply<T> {
  const new(this.problem, [this.code]);

  @override
  final BackendProblem problem;

  /// The server's own name for the error. Its message is left out on purpose,
  /// because it can quote what was sent. Null if there was no answer.
  final String? code;
}

enum CodePurpose {
  /// Adds an email to the guest's data, which stays as it is.
  keepGuest,

  /// Opens the account that belongs to the email, or makes a new one.
  signIn,
}

/// A code that is on its way to an email address.
final class CodeRequest extends Value {
  const new(this.purpose, this.email);

  final CodePurpose purpose;
  final String email;

  @override
  List<Object?> get props => [purpose, email];
}

/// The server, as far as the account and the backup need it.
abstract interface class Backend {
  /// Null while signed out. Known without a connection.
  Account? get account;

  /// The account now and after each change.
  Stream<Account?> get accounts;

  Future<Reply<void>> signInAsGuest();

  /// Sends a code to [email]. A guest keeps their data if the address is new,
  /// and otherwise signs in to the account that has it.
  Future<Reply<CodeRequest>> requestCode(String email);

  Future<Reply<void>> confirmCode(CodeRequest request, String code);

  /// Always signs out this phone, even if the server cannot be told.
  Future<void> signOut();

  /// Fails if this phone itself was signed out. From then on, the server
  /// refuses what the others send.
  Future<Reply<void>> signOutOtherPhones();

  /// Deletes the account with everything that the server has about it, then
  /// signs out.
  Future<Reply<void>> deleteAccount();

  /// The backup, by topic. Empty if there is none.
  Future<Reply<Map<SaveTopic, Map<String, Object?>>>> loadSaves();

  Future<Reply<void>> putSave(
    String userId,
    SaveTopic topic,
    Map<String, Object?> payload,
  );

  /// Replaces what friends see of the inn.
  Future<Reply<void>> putInn(String userId, Map<String, Object?> inn);
}
