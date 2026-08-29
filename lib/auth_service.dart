import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  // ----------------------------------------------------------
  // LOGIN
  // ----------------------------------------------------------

  Future<Map<String, dynamic>?> login({
    required String email,
    required String password,
    required String selectedRole,
  }) async {
    try {
      final credential =
          await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final user = credential.user;

      if (user == null) {
        throw Exception('Unable to log in.');
      }

      final document =
          await _firestore
              .collection('users')
              .doc(user.uid)
              .get();

      if (!document.exists) {
        await _auth.signOut();
        throw Exception(
          'User profile was not found.',
        );
      }

      final data = document.data();

      if (data == null) {
        await _auth.signOut();
        throw Exception(
          'User profile is empty.',
        );
      }

      final actualRole =
          data['role']?.toString().toLowerCase();

      final requestedRole =
          selectedRole.toLowerCase();

      if (actualRole != requestedRole) {
        await _auth.signOut();

        throw Exception(
          'This account is not registered as '
          '$selectedRole.',
        );
      }

      final status =
          data['status']?.toString().toLowerCase();

      if (status == 'inactive' ||
          status == 'disabled') {
        await _auth.signOut();

        throw Exception(
          'This account has been disabled.',
        );
      }

      return {
        'uid': user.uid,
        ...data,
      };
    } on FirebaseAuthException catch (e) {
      throw Exception(
        _authErrorMessage(e.code),
      );
    }
  }

  // ----------------------------------------------------------
  // LOGOUT
  // ----------------------------------------------------------

  Future<void> logout() async {
    await _auth.signOut();
  }

  // ----------------------------------------------------------
  // CURRENT USER
  // ----------------------------------------------------------

  User? get currentUser {
    return _auth.currentUser;
  }

  // ----------------------------------------------------------
  // GET USER PROFILE
  // ----------------------------------------------------------

  Future<Map<String, dynamic>?> getCurrentUserProfile() async {
    final user = _auth.currentUser;

    if (user == null) {
      return null;
    }

    final document =
        await _firestore
            .collection('users')
            .doc(user.uid)
            .get();

    return document.data();
  }

  // ----------------------------------------------------------
  // AUTH STATE
  // ----------------------------------------------------------

  Stream<User?> get authStateChanges {
    return _auth.authStateChanges();
  }

  // ----------------------------------------------------------
  // PASSWORD RESET
  // ----------------------------------------------------------

  Future<void> resetPassword(
    String email,
  ) async {
    try {
      await _auth.sendPasswordResetEmail(
        email: email.trim(),
      );
    } on FirebaseAuthException catch (e) {
      throw Exception(
        _authErrorMessage(e.code),
      );
    }
  }

  // ----------------------------------------------------------
  // FIREBASE AUTH ERROR MESSAGES
  // ----------------------------------------------------------

  String _authErrorMessage(String code) {
    switch (code) {
      case 'invalid-email':
        return 'Please enter a valid email address.';

      case 'user-not-found':
        return 'No account was found with this email.';

      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';

      case 'user-disabled':
        return 'This account has been disabled.';

      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';

      case 'network-request-failed':
        return 'Network error. Please check your internet connection.';

      default:
        return 'Login failed. Please try again.';
    }
  }
}