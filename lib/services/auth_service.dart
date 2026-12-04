import 'package:firebase_auth/firebase_auth.dart';

/// Thrown by AuthService with a short message that can go straight on screen.
class AuthException implements Exception {
  const AuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Email and password login with Firebase.
/// Every method throws an [AuthException] with a friendly message on error.
class AuthService {
  AuthService({FirebaseAuth? auth}) : _authOverride = auth;

  final FirebaseAuth? _authOverride;

  /// FirebaseAuth is only touched when needed, after Firebase.initializeApp().
  FirebaseAuth get _auth => _authOverride ?? FirebaseAuth.instance;

  /// The logged-in user, or null when nobody is logged in.
  User? get currentUser => _auth.currentUser;

  /// Name for the Settings profile: the display name, or the email when
  /// no name was saved. Empty when nobody is logged in.
  String get profileName {
    final user = currentUser;
    if (user == null) return '';
    final name = user.displayName?.trim() ?? '';
    return name.isNotEmpty ? name : (user.email ?? '');
  }

  /// Email of the logged-in user ('' when logged out).
  String get profileEmail => currentUser?.email ?? '';

  /// Fires with the user on login (and on app start if still logged in),
  /// and with null on logout.
  Stream<User?> authStateChanges() => _auth.authStateChanges();

  /// Same as authStateChanges, but only the user id (uid) or null.
  Stream<String?> userIdChanges() =>
      authStateChanges().map((user) => user?.uid);

  /// Creates an account and logs it in. [name] is saved as the display name.
  Future<void> signUp({
    required String email,
    required String password,
    String? name,
  }) async {
    await _run(() async {
      final result = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      if (name != null && name.trim().isNotEmpty) {
        try {
          await result.user?.updateDisplayName(name.trim());
        } catch (_) {
          // The account was created; a missing name is not worth failing for.
        }
      }
    });
  }

  /// Logs in with email and password.
  Future<void> signIn({required String email, required String password}) =>
      _run(
        () => _auth.signInWithEmailAndPassword(
          email: email.trim(),
          password: password,
        ),
      );

  /// Logs out.
  Future<void> signOut() => _run(() => _auth.signOut());

  /// Emails a "reset your password" link to [email].
  Future<void> sendPasswordReset(String email) =>
      _run(() => _auth.sendPasswordResetEmail(email: email.trim()));

  /// Runs a Firebase call and turns any error into an AuthException.
  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
    } on FirebaseAuthException catch (e) {
      throw AuthException(friendlyMessage(e.code));
    } catch (_) {
      throw const AuthException('Something went wrong. Please try again.');
    }
  }

  /// Short, friendly text for a Firebase error code.
  static String friendlyMessage(String code) {
    switch (code) {
      case 'wrong-password':
        return 'Wrong password. Please try again.';
      case 'invalid-credential':
      case 'INVALID_LOGIN_CREDENTIALS':
        // Newer Firebase projects use this one code for both a wrong
        // password and an unknown email, to protect user privacy.
        return 'Wrong email or password. Please try again.';
      case 'user-not-found':
        return 'No account found with this email.';
      case 'email-already-in-use':
        return 'This email is already registered. Try logging in.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'network-request-failed':
        return 'No internet connection. Please check it and try again.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'user-disabled':
        return 'This account has been disabled.';
      default:
        return 'Something went wrong. Please try again.';
    }
  }
}
