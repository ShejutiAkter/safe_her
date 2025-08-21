import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart' as auth;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../models/user_model.dart' as model;

class AuthController extends GetxController {
  final auth.FirebaseAuth _auth = auth.FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  final Rx<auth.User?> firebaseUser = Rx<auth.User?>(null);
  final Rx<model.User?> user = Rx<model.User?>(null);
  final RxBool isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    print('AuthController: Initializing');

    // Check if there's a cached user
    final currentUser = _auth.currentUser;
    if (currentUser != null) {
      print('AuthController: Found cached user: ${currentUser.uid}');
      firebaseUser.value = currentUser;
      _getUserData(currentUser.uid);
    }

    // Bind auth state changes to firebaseUser
    firebaseUser.bindStream(_auth.authStateChanges());

    // Listen to firebaseUser changes and update user data accordingly
    ever(firebaseUser, _setInitialScreen);
  }

  void _setInitialScreen(auth.User? user) async {
    print('AuthController: _setInitialScreen called with user: ${user?.uid}');
    if (user != null) {
      // Get user data from Firestore
      await _getUserData(user.uid);
    } else {
      print('AuthController: No user found, setting user.value to null');
      this.user.value = null;
    }
    // Trigger UI update
    update();
  }

  Future<void> _getUserData(String userId) async {
    try {
      print('AuthController: Getting user data for ID: $userId');
      final doc = await _firestore.collection('users').doc(userId).get();
      if (doc.exists) {
        print('AuthController: User data found in Firestore');
        user.value = model.User.fromMap(doc.data()!);
        print(
          'AuthController: User state - isVerified: ${user.value?.isVerified}, isProfileComplete: ${user.value?.isProfileComplete}',
        );
      } else {
        print('AuthController: No user document found in Firestore');
        user.value = null;
      }
    } catch (e) {
      print('AuthController: Error getting user data: $e');
      user.value = null;
    }
  }

  // Stream of user data changes
  Stream<model.User?> userDataStream(String userId) {
    return _firestore.collection('users').doc(userId).snapshots().map((
      snapshot,
    ) {
      if (snapshot.exists) {
        return model.User.fromMap(snapshot.data()!);
      }
      return null;
    });
  }

  // Sign in with email and password
  Future<void> signInWithEmailAndPassword(String email, String password) async {
    try {
      isLoading.value = true;
      print('AuthController: Attempting to sign in with email');

      final userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (userCredential.user != null) {
        print(
          'AuthController: Firebase Auth successful, getting Firestore data',
        );
        // Get user data from Firestore
        final userData =
            await _firestore
                .collection('users')
                .doc(userCredential.user!.uid)
                .get();

        if (userData.exists) {
          print('AuthController: Firestore data found, updating user state');
          user.value = model.User.fromMap({
            ...userData.data()!,
            'id': userCredential.user!.uid,
          });
          // Trigger UI update
          update();
        } else {
          print('AuthController: No Firestore data found for user');
          user.value = null;
          throw 'User data not found';
        }
      }
    } catch (e) {
      print('AuthController: Error signing in: $e');
      rethrow;
    } finally {
      isLoading.value = false;
      update();
    }
  }

  // Sign in with Google
  Future<void> signInWithGoogle() async {
    try {
      isLoading.value = true;
      print('AuthController: Attempting Google sign in');

      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        print('AuthController: Google sign in cancelled');
        throw 'Google sign in cancelled';
      }

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;
      final credential = auth.GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final userCredential = await _auth.signInWithCredential(credential);
      if (userCredential.user != null) {
        print('AuthController: Google Auth successful, checking Firestore');
        // Check if user exists in Firestore
        final userDoc =
            await _firestore
                .collection('users')
                .doc(userCredential.user!.uid)
                .get();

        if (!userDoc.exists) {
          print(
            'AuthController: Creating new user document for Google sign-in',
          );
          // Create new user document for Google sign-in
          final newUser = model.User(
            id: userCredential.user!.uid,
            email: userCredential.user!.email ?? '',
            name: userCredential.user!.displayName ?? '',
            phoneNumber: '',
            address: '',
            profileImage: userCredential.user!.photoURL ?? '',
            isVerified: false,
            isProfileComplete: false,
            isBlocked: false,
            createdAt: DateTime.now(),
          );

          await _firestore
              .collection('users')
              .doc(userCredential.user!.uid)
              .set(newUser.toMap());

          user.value = newUser;
        } else {
          print('AuthController: Existing user found in Firestore');
          user.value = model.User.fromMap(userDoc.data()!);
        }
        // Trigger UI update
        update();
      }
    } catch (e) {
      print('AuthController: Error signing in with Google: $e');
      rethrow;
    } finally {
      isLoading.value = false;
      update();
    }
  }

  // Sign out
  Future<void> signOut() async {
    try {
      isLoading.value = true;
      print('AuthController: Starting sign out process');

      // Sign out from Google if signed in
      if (await _googleSignIn.isSignedIn()) {
        await _googleSignIn.disconnect();
        await _googleSignIn.signOut();
      }

      // Sign out from Firebase
      await _auth.signOut();

      // Clear user data
      user.value = null;

      print('AuthController: Sign out complete');
    } catch (e) {
      print('AuthController: Error during sign out: $e');
      rethrow;
    } finally {
      isLoading.value = false;
      update();
    }
  }

  // Update user verification status
  Future<void> updateUserVerification(String userId, bool isVerified) async {
    try {
      await _firestore.collection('users').doc(userId).update({
        'isVerified': isVerified,
        'verifiedAt': isVerified ? FieldValue.serverTimestamp() : null,
      });
      // Update local user data
      if (user.value != null) {
        user.value = user.value!.copyWith(isVerified: isVerified);
      }
    } catch (e) {
      print('Error updating verification status: $e');
      rethrow;
    }
  }

  // Update user profile
  Future<void> updateUserProfile(model.User updatedUser) async {
    try {
      await _firestore
          .collection('users')
          .doc(updatedUser.id)
          .update(updatedUser.toMap());
      // Update local user data
      user.value = updatedUser;
    } catch (e) {
      print('Error updating user profile: $e');
      rethrow;
    }
  }
}
