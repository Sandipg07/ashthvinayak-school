import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

class AuthService extends ChangeNotifier {
  AuthService() {
    if (Firebase.apps.isEmpty) return;
    // Keep the signed-in user after a page reload or token refresh so the
    // workspace stays in live mode instead of falling back to demo data.
    _authSubscription = _auth.authStateChanges().listen((user) {
      if (user?.uid == _user?.uid) return;
      _user = user;
      notifyListeners();
    });
  }

  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  StreamSubscription<User?>? _authSubscription;
  User? _user;
  bool _isLoading = false;
  String? _error;

  User? get user => _user;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isAuthenticated => _user != null;

  // Login
  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    if (Firebase.apps.isEmpty) {
      _setError(
          'Firebase is not configured. Sign-in is unavailable in preview mode.');
      return false;
    }
    _setLoading(true);
    _clearError();

    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      _user = credential.user;

      // The API authorizes the Firebase session against school_memberships.
      // Firestore profile data is optional and must not block a valid API login.
      var requiresPinSetup = false;
      try {
        final userDoc =
            await _firestore.collection('users').doc(_user!.uid).get();
        requiresPinSetup = !(userDoc.data()?['security_pin_set'] ?? true);
      } catch (_) {
        // Continue to the authenticated workspace; the API remains authoritative.
      }

      notifyListeners();
      return requiresPinSetup;
    } on FirebaseAuthException catch (e) {
      _setError(_getAuthErrorMessage(e.code));
      return false;
    } catch (e) {
      _setError('An unexpected error occurred');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // Sign Up / Register School
  Future<String?> signUp({
    required String email,
    required String password,
    required String fullName,
    required String schoolCode,
  }) async {
    if (Firebase.apps.isEmpty) {
      _setError(
          'Firebase is not configured. Account creation is unavailable in preview mode.');
      return null;
    }
    _setLoading(true);
    _clearError();

    try {
      // Create Firebase Auth user
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final userId = credential.user!.uid;
      _user = credential.user;
      final schoolId = _generateSchoolIdFromCode(schoolCode);

      // Create user record in Firestore
      await _firestore.collection('users').doc(userId).set({
        'user_id': userId,
        'school_id': schoolId,
        'email': email,
        'full_name': fullName,
        'role': 'school_owner',
        'status': 'pending',
        'security_pin_set': false,
        'created_at': FieldValue.serverTimestamp(),
      });

      // Create school record
      await _firestore.collection('schools').doc(schoolId).set({
        'school_id': schoolId,
        'school_code': schoolCode,
        'school_name': '', // To be filled in onboarding
        'is_active': false,
        'superadmin_approved': false,
        'created_at': FieldValue.serverTimestamp(),
      });

      // Send verification email
      await credential.user!.sendEmailVerification();

      notifyListeners();
      return userId;
    } on FirebaseAuthException catch (e) {
      _setError(_getAuthErrorMessage(e.code));
      return null;
    } catch (e) {
      _setError('Registration failed. Please try again.');
      return null;
    } finally {
      _setLoading(false);
    }
  }

  // Security PIN Setup
  Future<bool> setupSecurityPin({
    required String userId,
    required String pin,
  }) async {
    if (Firebase.apps.isEmpty) {
      _setError(
          'Firebase is not configured. PIN setup is unavailable in preview mode.');
      return false;
    }
    _setLoading(true);
    _clearError();

    try {
      // Validate PIN (4 digits, not simple sequence)
      if (!_isValidPin(pin)) {
        _setError('PIN must be 4 digits and not a simple sequence');
        return false;
      }

      // Save PIN hash (in production, use proper encryption)
      await _firestore.collection('users').doc(userId).update({
        'security_pin': _hashPin(pin),
        'security_pin_set': true,
      });

      notifyListeners();
      return true;
    } catch (e) {
      _setError('Failed to set PIN. Please try again.');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // Password recovery email for an existing school account.
  Future<String?> sendPasswordReset(String email) async {
    if (Firebase.apps.isEmpty) {
      _setError(
          'Firebase is not configured. Password reset is unavailable in preview mode.');
      return _error;
    }
    _setLoading(true);
    _clearError();
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
      return null;
    } on FirebaseAuthException catch (e) {
      _setError(_getAuthErrorMessage(e.code));
      return _error;
    } catch (_) {
      _setError('Could not send the password reset email.');
      return _error;
    } finally {
      _setLoading(false);
    }
  }

  // Verify Security PIN
  Future<bool> verifySecurityPin({
    required String userId,
    required String pin,
  }) async {
    try {
      final userDoc = await _firestore.collection('users').doc(userId).get();
      final storedPin = userDoc.data()?['security_pin'];

      return storedPin == _hashPin(pin);
    } catch (e) {
      return false;
    }
  }

  // Logout
  Future<void> signOut() async {
    await _auth.signOut();
    _user = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  // Helper methods
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String error) {
    _error = error;
    notifyListeners();
  }

  void _clearError() {
    _error = null;
  }

  String _getAuthErrorMessage(String code) {
    switch (code) {
      case 'invalid-email':
        return 'Invalid email format';
      case 'user-disabled':
        return 'This account has been disabled';
      case 'user-not-found':
        return 'No account found with this email';
      case 'wrong-password':
        return 'Incorrect password';
      case 'email-already-in-use':
        return 'An account with this email already exists';
      case 'weak-password':
        return 'Password should be at least 6 characters';
      default:
        return 'Authentication error occurred';
    }
  }

  bool _isValidPin(String pin) {
    if (!RegExp(r'^\d{4}$').hasMatch(pin)) return false;

    final digits = pin.split('').map(int.parse).toList();

    // Check for simple sequences
    bool isSequence(List<int> list) {
      for (int i = 0; i < list.length - 1; i++) {
        if ((list[i + 1] - list[i]).abs() != 1) return false;
      }
      return true;
    }

    return !isSequence(digits) && !isSequence(digits.reversed.toList());
  }

  String _hashPin(String pin) {
    // In production, use proper cryptographic hash
    // This is a placeholder - replace with bcrypt or similar
    return pin.codeUnits.reduce((a, b) => a ^ b).toString();
  }

  String _generateSchoolIdFromCode(String code) {
    // Generate UUID-like ID from school code
    return 'sch_${code.toUpperCase()}_${DateTime.now().millisecondsSinceEpoch}';
  }

  // Check if user needs PIN setup
  Future<bool> needsPinSetup() async {
    if (_user == null) return false;

    final userDoc = await _firestore.collection('users').doc(_user!.uid).get();

    return !(userDoc.data()?['security_pin_set'] ?? false);
  }
}
