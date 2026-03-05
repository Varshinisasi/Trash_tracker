import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // 🔹 SIGN UP METHOD WITH ROLE
  Future<User?> signUp(String email, String password, String role) async {
    try {
      // Create user in Firebase Auth
      UserCredential credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      User? user = credential.user;

      if (user != null) {
        // Store user data in Firestore
        await _firestore.collection("users").doc(user.uid).set({
          "email": email,
          "role": role,
          "createdAt": Timestamp.now(),
        });

        print("User created with role: $role");
      }

      return user;
    } on FirebaseAuthException catch (e) {
      print("Signup Error: ${e.code}");
      rethrow;
    }
  }

  // 🔹 LOGIN METHOD
  Future<User?> login(String email, String password) async {
    try {
      UserCredential credential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      return credential.user;
    } on FirebaseAuthException catch (e) {
      print("Login Error: ${e.code}");
      rethrow;
    }
  }

  // 🔹 GET USER ROLE FROM FIRESTORE
  Future<String?> getUserRole(String uid) async {
    try {
      DocumentSnapshot doc = await _firestore
          .collection("users")
          .doc(uid)
          .get();

      if (doc.exists) {
        return doc["role"];
      }
      return null;
    } catch (e) {
      print("Error fetching role: $e");
      return null;
    }
  }

  // 🔹 LOGOUT METHOD
  Future<void> logout() async {
    await _auth.signOut();
  }
}
