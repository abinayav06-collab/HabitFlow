import 'dart:async';

import 'package:intern/services/auth_service.dart';

/// Stand-in for AuthService, so tests need no Firebase.
/// [uid] is the logged-in user (null = logged out); [error] makes every
/// call fail with that message.
class FakeAuthService implements AuthService {
  FakeAuthService({String? uid, this.error}) : _uid = uid;

  String? _uid;
  AuthException? error;

  final _changes = StreamController<String?>.broadcast();
  final calls = <({String email, String password})>[]; // signIn calls
  final signUpCalls = <({String name, String email, String password})>[];
  final resetEmails = <String>[];
  int signOutCalls = 0;

  /// Like Firebase: first the current user, then every login/logout.
  @override
  Stream<String?> userIdChanges() async* {
    yield _uid;
    yield* _changes.stream;
  }

  void _setUser(String? uid) {
    _uid = uid;
    _changes.add(uid);
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    calls.add((email: email.trim(), password: password));
    if (error != null) throw error!;
    _setUser('uid-${email.trim()}');
  }

  @override
  Future<void> signUp({
    required String email,
    required String password,
    String? name,
  }) async {
    signUpCalls.add((
      name: name ?? '',
      email: email.trim(),
      password: password,
    ));
    if (error != null) throw error!;
    _setUser('uid-${email.trim()}');
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    if (error != null) throw error!;
    _setUser(null);
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    if (error != null) throw error!;
    resetEmails.add(email);
  }

  /// Shown in the Settings profile card.
  String name = '';

  @override
  String get profileName =>
      _uid == null ? '' : (name.isNotEmpty ? name : profileEmail);

  @override
  String get profileEmail => _uid == null ? '' : _uid!.replaceFirst('uid-', '');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
