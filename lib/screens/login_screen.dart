import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import 'signup_screen.dart';
import 'resident/dashboard_screen.dart';
import 'officer/officer_dashboard.dart';
import 'driver/dashboard.dart';
import 'admin/admin_dashboard.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  final AuthService _authService = AuthService();

  final _formKey = GlobalKey<FormState>();

  bool isLoading = false;

  void showError(String message) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Login Error"),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("OK"),
          ),
        ],
      ),
    );
  }

  /// EMAIL LOGIN
  void login() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => isLoading = true);

    try {
      final user = await _authService.login(
        emailController.text.trim(),
        passwordController.text.trim(),
      );

      if (user != null) {
        await navigateByRole(user.uid);
      }
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') {
        showError("No account found with this email.");
      } else if (e.code == 'wrong-password') {
        showError("Incorrect password.");
      } else if (e.code == 'invalid-email') {
        showError("Invalid email format.");
      } else {
        showError(e.message ?? "Login failed");
      }
    }

    setState(() => isLoading = false);
  }

  /// GOOGLE LOGIN
  Future<void> googleLogin() async {
    setState(() => isLoading = true);

    try {
      final user = await _authService.signInWithGoogle();

      if (user != null) {
        /// check if user exists in firestore
        final doc = await FirebaseFirestore.instance
            .collection("users")
            .doc(user.uid)
            .get();

        if (!doc.exists) {
          /// new google user -> create record
          await FirebaseFirestore.instance
              .collection("users")
              .doc(user.uid)
              .set({
                "name": user.displayName,
                "email": user.email,
                "role": "Resident",
                "approved": true,
              });
        }

        await navigateByRole(user.uid);
      }
    } catch (e) {
      showError("Google sign in failed");
    }

    setState(() => isLoading = false);
  }

  /// NAVIGATE BASED ON ROLE
  Future<void> navigateByRole(String uid) async {
    final user = FirebaseAuth.instance.currentUser;

    await user?.reload();
    final refreshedUser = FirebaseAuth.instance.currentUser;

    /// 1️⃣ Get user data from Firestore first
    final doc = await FirebaseFirestore.instance
        .collection("users")
        .doc(uid)
        .get();

    String role = doc["role"];
    bool approved = doc["approved"];

    /// 2️⃣ Skip email verification for Admin
    if (role != "Admin") {
      if (!(refreshedUser?.emailVerified ?? false)) {
        showError("Please verify your email before logging in.");
        return;
      }
    }

    /// 3️⃣ Check admin approval (except Admin)
    if (role != "Admin" && role != "Resident" && !approved) {
      showError("Your account is waiting for admin approval.");
      return;
    }

    Widget nextScreen;

    /// 4️⃣ Navigate based on role
    if (role == "Officer") {
      nextScreen = const OfficerDashboard();
    } else if (role == "Admin") {
      nextScreen = const AdminDashboard();
    } else if (role == "Resident") {
      nextScreen = const DashboardScreen();
    } else {
      nextScreen = const DriverDashboard();
    }

    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => nextScreen),
    );
  }

  InputDecoration inputStyle(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: Colors.grey.shade100,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff2f7f5),

      body: Stack(
        children: [
          Center(
            child: Container(
              width: 400,
              padding: const EdgeInsets.all(30),

              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 15)],
              ),

              child: Form(
                key: _formKey,

                child: Column(
                  mainAxisSize: MainAxisSize.min,

                  children: [
                    const Text(
                      "Trash Tracker",
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                        color: Colors.green,
                      ),
                    ),

                    const SizedBox(height: 30),

                    TextFormField(
                      controller: emailController,
                      decoration: inputStyle("Email"),
                    ),

                    const SizedBox(height: 15),

                    TextFormField(
                      controller: passwordController,
                      obscureText: true,
                      decoration: inputStyle("Password"),
                    ),

                    const SizedBox(height: 25),

                    /// LOGIN BUTTON
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: login,

                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color.fromARGB(
                            255,
                            106,
                            198,
                            108,
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),

                        child: const Text("Login"),
                      ),
                    ),

                    const SizedBox(height: 15),

                    /// GOOGLE BUTTON
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.login),

                        label: const Text("Sign in with Google"),

                        onPressed: googleLogin,
                      ),
                    ),

                    const SizedBox(height: 10),

                    TextButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const SignUpScreen(),
                          ),
                        );
                      },
                      child: const Text("Create Account"),
                    ),
                  ],
                ),
              ),
            ),
          ),

          if (isLoading)
            Container(
              color: Colors.black.withOpacity(0.3),
              child: const Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }
}
