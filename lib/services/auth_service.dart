import 'package:firebase_auth/firebase_auth.dart' as auth;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../models/user_model.dart' as model;

class AuthService {
  final auth.FirebaseAuth _auth = auth.FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  // Get current user
  auth.User? get currentUser => _auth.currentUser;

  // Stream of auth changes
  Stream<auth.User?> get authStateChanges => _auth.authStateChanges();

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

  // Get user data
  Future<model.User?> getUserData(String userId) async {
    try {
      final doc = await _firestore.collection('users').doc(userId).get();
      if (doc.exists) {
        return model.User.fromMap(doc.data()!);
      }
      return null;
    } catch (e) {
      print('Error getting user data: $e');
      return null;
    }
  }

  // Register with email and password
  Future<model.User?> registerWithEmailAndPassword(
    String email,
    String password,
  ) async {
    try {
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (userCredential.user != null) {
        // Create initial user document
        final user = model.User(
          id: userCredential.user!.uid,
          email: email,
          name: '',
          phoneNumber: '',
          address: '',
          profileImage: '',
          isVerified: false,
          isBlocked: false,
          createdAt: DateTime.now(),
        );

        // Save user to Firestore
        await _firestore
            .collection('users')
            .doc(userCredential.user!.uid)
            .set(user.toMap());

        return user;
      }
    } catch (e) {
      rethrow;
    }
    return null;
  }

  Future<model.User?> signUpWithGoogle() async {
    try {
      // Sign out first to ensure clean state
      await _auth.signOut();

      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return null;

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final credential = auth.GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final userCredential = await _auth.signInWithCredential(credential);
      final user = userCredential.user;

      if (user != null) {
        final userDoc = await _firestore.collection('users').doc(user.uid).get();

        if (!userDoc.exists) {
          // 🆕 New user → create a new document
          final newUser = model.User(
            id: user.uid,
            email: user.email ?? '',
            name: user.displayName ?? '',
            phoneNumber: '',
            address: '',
            profileImage: user.photoURL ?? '',
            isVerified: false,
            isProfileComplete: false,
            isBlocked: false,
            createdAt: DateTime.now(),
          );

          await _firestore.collection('users').doc(user.uid).set(newUser.toMap());
          return newUser; // → Navigate to CompleteProfileScreen
        } else {
          // Existing user
          return model.User.fromMap({
            ...userDoc.data()!,
            'id': user.uid,
          }); // → Could be used to check verification or blocked status
        }
      }
    } catch (e) {
      print('Error signing up with Google: $e');
      rethrow;
    }

    return null;
  }


  // Sign in with email and password
  Future<model.User?> signInWithEmailAndPassword(
    String email,
    String password,
  ) async {
    try {
      // Sign out first to ensure clean state
      await _auth.signOut();

      final userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (userCredential.user != null) {
        // Get user data from Firestore
        final userData =
            await _firestore
                .collection('users')
                .doc(userCredential.user!.uid)
                .get();

        if (userData.exists) {
          return model.User.fromMap({
            ...userData.data()!,
            'id': userCredential.user!.uid,
          });
        }
      }
      return null;
    } catch (e) {
      print('Error signing in: $e');
      rethrow;
    }
  }

  // Sign in with Google
  Future<model.User?> signInWithGoogle() async {
    try {
      // Sign out first to ensure clean state
      await _auth.signOut();

      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return null;

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final credential = auth.GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final userCredential = await _auth.signInWithCredential(credential);
      final user = userCredential.user;

      if (user != null) {
        final userDoc = await _firestore.collection('users').doc(user.uid).get();

        if (!userDoc.exists) {
          final newUser = model.User(
            id: user.uid,
            email: user.email ?? '',
            name: user.displayName ?? '',
            phoneNumber: '',
            address: '',
            profileImage: user.photoURL ?? '',
            isVerified: false,
            isProfileComplete: false,
            isBlocked: false,
            createdAt: DateTime.now(),
          );

          await _firestore.collection('users').doc(user.uid).set(newUser.toMap());
          return newUser;
        } else {
          return model.User.fromMap({
            ...userDoc.data()!,
            'id': user.uid, // ✅ critical fix
          });
        }
      }
    } catch (e) {
      print('Error signing in with Google: $e');
      rethrow;
    }
    return null;
  }


  // Sign out
  Future<void> signOut() async {
    try {
      // Sign out from Google first if signed in
      if (await _googleSignIn.isSignedIn()) {
        await _googleSignIn.disconnect();
        await _googleSignIn.signOut();
      }

      // Sign out from Firebase
      await _auth.signOut();

      // Clear Firestore cache
      try {
        await _firestore.terminate();
        await _firestore.clearPersistence();
      } catch (e) {
        print('Error clearing Firestore cache: $e');
      }
    } catch (e) {
      print('Error during sign out: $e');
      rethrow;
    }
  }

  // Update user verification status
  Future<void> updateUserVerification(String userId, bool isVerified) async {
    await _firestore.collection('users').doc(userId).update({
      'isVerified': isVerified,
      'verifiedAt': isVerified ? FieldValue.serverTimestamp() : null,
    });
  }

  // Update user profile
  Future<void> updateUserProfile(model.User user) async {
    await _firestore.collection('users').doc(user.id).update(user.toMap());
  }
}
