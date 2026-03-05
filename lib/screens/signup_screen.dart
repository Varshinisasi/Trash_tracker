import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import 'dashboard_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final usernameController = TextEditingController();
  final locationController = TextEditingController();
  final phoneController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  final AuthService _authService = AuthService();

  final _formKey = GlobalKey<FormState>();

  String role = "Resident";
  bool isLoading = false;

  // 🔹 Error popup
  void showError(String message) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Signup Error"),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("OK"),
            ),
          ],
        );
      },
    );
  }

  // 🔹 Signup function
  void signUp() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      final user = await _authService.signUp(
        emailController.text.trim(),
        passwordController.text.trim(),
        role,
      );

      if (user != null) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const DashboardScreen()),
        );
      }
    } on FirebaseAuthException catch (e) {
      String message = "Signup failed";

      if (e.code == "email-already-in-use") {
        message = "This email is already registered";
      } else if (e.code == "invalid-email") {
        message = "Invalid email format";
      } else if (e.code == "weak-password") {
        message = "Password must be at least 6 characters";
      }

      showError(message);
    } catch (e) {
      showError("Something went wrong");
    }

    setState(() {
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff2f7f5),

      body: Stack(
        children: [
          Center(
            child: SingleChildScrollView(
              child: Container(
                width: 380,
                padding: const EdgeInsets.all(30),

                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: const [
                    BoxShadow(color: Colors.black12, blurRadius: 10),
                  ],
                ),

                child: Form(
                  key: _formKey,

                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        "Trash Tracker",
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),

                      const SizedBox(height: 30),

                      // 🔹 Username
                      TextFormField(
                        controller: usernameController,
                        decoration: const InputDecoration(
                          labelText: "Username",
                          border: OutlineInputBorder(),
                        ),

                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return "Username cannot be empty";
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 15),

                      // 🔹 Location
                      TextFormField(
                        controller: locationController,
                        decoration: const InputDecoration(
                          labelText: "Location",
                          border: OutlineInputBorder(),
                        ),

                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return "Location cannot be empty";
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 15),

                      // 🔹 Phone
                      TextFormField(
                        controller: phoneController,
                        keyboardType: TextInputType.phone,

                        decoration: const InputDecoration(
                          labelText: "Phone",
                          border: OutlineInputBorder(),
                        ),

                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return "Phone number required";
                          }

                          if (value.length < 10) {
                            return "Enter valid phone number";
                          }

                          return null;
                        },
                      ),

                      const SizedBox(height: 15),

                      // 🔹 Email
                      TextFormField(
                        controller: emailController,

                        decoration: const InputDecoration(
                          labelText: "Email",
                          border: OutlineInputBorder(),
                        ),

                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return "Email cannot be empty";
                          }

                          if (!value.contains("@")) {
                            return "Enter valid email";
                          }

                          return null;
                        },
                      ),

                      const SizedBox(height: 15),

                      // 🔹 Password
                      TextFormField(
                        controller: passwordController,
                        obscureText: true,

                        decoration: const InputDecoration(
                          labelText: "Password",
                          border: OutlineInputBorder(),
                        ),

                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return "Password required";
                          }

                          if (value.length < 6) {
                            return "Password must be at least 6 characters";
                          }

                          return null;
                        },
                      ),

                      const SizedBox(height: 15),

                      // 🔹 Role
                      DropdownButtonFormField(
                        value: role,

                        decoration: const InputDecoration(
                          labelText: "Role",
                          border: OutlineInputBorder(),
                        ),

                        items: const [
                          DropdownMenuItem(
                            value: "Resident",
                            child: Text("Resident"),
                          ),
                          DropdownMenuItem(
                            value: "Truck Driver",
                            child: Text("Truck Driver"),
                          ),
                          DropdownMenuItem(
                            value: "Officer",
                            child: Text("Officer"),
                          ),
                        ],

                        onChanged: (value) {
                          setState(() {
                            role = value!;
                          });
                        },
                      ),

                      const SizedBox(height: 25),

                      // 🔹 Signup Button
                      SizedBox(
                        width: double.infinity,

                        child: ElevatedButton(
                          onPressed: isLoading ? null : signUp,

                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),

                          child: const Text(
                            "Sign Up",
                            style: TextStyle(fontSize: 16),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // 🔹 Loading overlay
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
