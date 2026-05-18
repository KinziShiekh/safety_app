import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';

class AuthController extends GetxController {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final isLoggedIn = false.obs;
  final isLoading = false.obs;
  final errorMessage = ''.obs;

  @override
  void onInit() {
    super.onInit();
    checkLoginStatus();
  }

  Future<void> checkLoginStatus() async {
    _auth.authStateChanges().listen((User? user) {
      isLoggedIn.value = user != null;
    });
  }

  Future<bool> login(String email, String password) async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return true;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') {
        errorMessage.value = 'No user found for that email.';
      } else if (e.code == 'wrong-password') {
        errorMessage.value = 'Wrong password provided.';
      } else if (e.code == 'invalid-email') {
        errorMessage.value = 'Invalid email address.';
      } else {
        errorMessage.value = e.message ?? 'Login failed';
      }
      return false;
    } catch (e) {
      errorMessage.value = 'Login failed: ${e.toString()}';
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  Future<bool> signup(String name, String email, String password) async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      final UserCredential userCredential =
          await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final user = userCredential.user;
      if (user == null) {
        errorMessage.value = 'Signup failed: user not found after creation.';
        return false;
      }

      // FIX: Update display name in an isolated try/catch and reload the user
      // afterward. Calling updateDisplayName immediately on the credential's
      // user object without a reload triggers a PigeonUserDetails type cast
      // error in firebase_auth ^5.x due to a stale Pigeon channel response.
      try {
        await user.updateDisplayName(name);
        await user.reload(); // forces the user object to re-sync cleanly
      } catch (displayNameError) {
        // Non-fatal: display name can be updated later; don't block signup.
        print('Display name update error: $displayNameError');
      }

      // Save user data to Firestore (separate operation)
      try {
        await _firestore.collection('users').doc(user.uid).set({
          'uid': user.uid,
          'name': name,
          'email': email.trim(),
          'createdAt': FieldValue.serverTimestamp(),
        });
      } catch (firestoreError) {
        // Non-fatal: Firestore save failed, but auth succeeded.
        print('Firestore save error: $firestoreError');
      }

      return true;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'weak-password') {
        errorMessage.value = 'The password provided is too weak.';
      } else if (e.code == 'email-already-in-use') {
        errorMessage.value = 'An account already exists for that email.';
      } else if (e.code == 'invalid-email') {
        errorMessage.value = 'Invalid email address.';
      } else {
        errorMessage.value = e.message ?? 'Signup failed';
      }
      return false;
    } catch (e) {
      errorMessage.value = 'Signup failed: ${e.toString()}';
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> logout() async {
    try {
      await _auth.signOut();
      Get.offAllNamed('/splash');
    } catch (e) {
      errorMessage.value = 'Logout failed: ${e.toString()}';
    }
  }

  String? getUserName() {
    return _auth.currentUser?.displayName;
  }

  String? getUserEmail() {
    return _auth.currentUser?.email;
  }
}