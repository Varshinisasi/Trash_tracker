import 'dart:convert';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import '../services/auth_service.dart';
import 'login_screen.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final usernameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  final phoneController = TextEditingController();
  final locationController = TextEditingController();

  final employeeIdController = TextEditingController();
  final areaController = TextEditingController();

  final truckController = TextEditingController();

  final AuthService _authService = AuthService();
  final _formKey = GlobalKey<FormState>();

  String role = "Resident";
  bool isLoading = false;

  final picker = ImagePicker();

  XFile? licenseImageFile;
  Uint8List? licenseImageBytes;

  String? licenseUrl;

  String? mandatoryValidator(String? value, String fieldName) {
    if (value == null || value.trim().isEmpty) {
      return "$fieldName is required";
    }
    return null;
  }

  void showError(String message) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Error"),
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

  Future pickLicense() async {
    final picked = await picker.pickImage(source: ImageSource.gallery);

    if (picked != null) {
      licenseImageFile = picked;

      if (kIsWeb) {
        licenseImageBytes = await picked.readAsBytes();
      }

      setState(() {});

      licenseUrl = await uploadToCloudinary(picked);
    }
  }

  Future<bool> emailAlreadyExists(String email) async {
    final query = await FirebaseFirestore.instance
        .collection("users")
        .where("email", isEqualTo: email)
        .get();

    return query.docs.isNotEmpty;
  }

  Future<String?> uploadToCloudinary(XFile file) async {
    const cloudName = "dh1ls0psw";
    const uploadPreset = "trash_tracker_upload";

    final url = Uri.parse(
      "https://api.cloudinary.com/v1_1/$cloudName/image/upload",
    );

    var request = http.MultipartRequest("POST", url);

    request.fields["upload_preset"] = uploadPreset;

    if (kIsWeb) {
      var bytes = await file.readAsBytes();
      request.files.add(
        http.MultipartFile.fromBytes("file", bytes, filename: file.name),
      );
    } else {
      request.files.add(await http.MultipartFile.fromPath("file", file.path));
    }

    var response = await request.send();

    if (response.statusCode == 200) {
      var responseData = await response.stream.bytesToString();
      var jsonData = json.decode(responseData);

      return jsonData["secure_url"];
    }

    return null;
  }

  void signUp() async {
    if (!_formKey.currentState!.validate()) return;

    if (role == "Truck Driver" && licenseUrl == null) {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text("Missing Document"),
          content: const Text("Please upload Driver License to continue."),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("OK"),
            ),
          ],
        ),
      );
      return;
    }

    setState(() => isLoading = true);

    final email = emailController.text.trim();

    bool exists = await emailAlreadyExists(email);

    if (exists) {
      showError("An account with this email already exists");
      setState(() => isLoading = false);
      return;
    }

    Map<String, dynamic> extraData = {};

    if (role == "Resident") {
      extraData = {
        "name": usernameController.text,
        "location": locationController.text,
        "phone": phoneController.text,
      };
    }

    if (role == "Officer") {
      extraData = {
        "name": usernameController.text,
        "employeeId": employeeIdController.text,
        "area": areaController.text,
        "phone": phoneController.text,
      };
    }

    if (role == "Truck Driver") {
      extraData = {
        "name": usernameController.text,
        "truckNumber": truckController.text,
        "phone": phoneController.text,
        "licenseImage": licenseUrl,
      };
    }

    try {
      final user = await _authService.signUp(
        email: emailController.text,
        password: passwordController.text,
        role: role,
        extraData: extraData,
      );

      setState(() => isLoading = false);

      if (user != null) {
        await user.sendEmailVerification();

        showDialog(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text("Verify Email"),
            content: const Text(
              "A verification email has been sent. Please verify your email before logging in.",
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                  );
                },
                child: const Text("OK"),
              ),
            ],
          ),
        );
      }
    } on FirebaseAuthException catch (e) {
      setState(() => isLoading = false);

      if (e.code == 'email-already-in-use') {
        showError("Email already registered");
      } else if (e.code == 'invalid-email') {
        showError("Invalid email format");
      } else {
        showError(e.message ?? "Signup failed");
      }
    }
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

  Widget licenseUploadField() {
    return GestureDetector(
      onTap: pickLicense,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade400),
        ),
        child: Row(
          children: [
            const Icon(Icons.upload_file, color: Colors.green),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                licenseImageFile == null
                    ? "Upload Driver License"
                    : licenseImageFile!.name,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: licenseImageFile == null ? Colors.grey : Colors.black,
                ),
              ),
            ),
            if (licenseImageFile != null)
              const Icon(Icons.check_circle, color: Colors.green),
          ],
        ),
      ),
    );
  }

  Widget roleFields() {
    if (role == "Truck Driver") {
      return Column(
        children: [
          const SizedBox(height: 15),

          TextFormField(
            controller: truckController,
            decoration: inputStyle("Truck Number"),
            validator: (v) => mandatoryValidator(v, "Truck Number"),
          ),

          const SizedBox(height: 15),

          TextFormField(
            controller: phoneController,
            decoration: inputStyle("Phone"),
            validator: (v) => mandatoryValidator(v, "Phone"),
          ),

          const SizedBox(height: 15),

          licenseUploadField(), // ⭐ THIS WAS MISSING
        ],
      );
    }

    if (role == "Officer") {
      return Column(
        children: [
          const SizedBox(height: 15),

          TextFormField(
            controller: employeeIdController,
            decoration: inputStyle("Employee ID"),
            validator: (v) => mandatoryValidator(v, "Employee ID"),
          ),

          const SizedBox(height: 15),

          TextFormField(
            controller: areaController,
            decoration: inputStyle("Area"),
            validator: (v) => mandatoryValidator(v, "Area"),
          ),

          const SizedBox(height: 15),

          TextFormField(
            controller: phoneController,
            decoration: inputStyle("Phone"),
            validator: (v) => mandatoryValidator(v, "Phone"),
          ),
        ],
      );
    }

    if (role == "Resident") {
      return Column(
        children: [
          const SizedBox(height: 15),

          TextFormField(
            controller: locationController,
            decoration: inputStyle("Location"),
            validator: (v) => mandatoryValidator(v, "Location"),
          ),

          const SizedBox(height: 15),

          TextFormField(
            controller: phoneController,
            decoration: inputStyle("Phone"),
            validator: (v) => mandatoryValidator(v, "Phone"),
          ),
        ],
      );
    }

    return const SizedBox();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff2f7f5),
      body: Center(
        child: Container(
          width: 420,
          padding: const EdgeInsets.all(30),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 15)],
          ),
          child: SingleChildScrollView(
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
                    controller: usernameController,
                    decoration: inputStyle("Full Name"),
                    validator: (v) => mandatoryValidator(v, "Full Name"),
                  ),

                  const SizedBox(height: 15),

                  TextFormField(
                    controller: emailController,
                    decoration: inputStyle("Email"),
                    validator: (v) => mandatoryValidator(v, "Email"),
                  ),

                  const SizedBox(height: 15),

                  TextFormField(
                    controller: passwordController,
                    obscureText: true,
                    decoration: inputStyle("Password"),
                    validator: (v) => mandatoryValidator(v, "Password"),
                  ),

                  const SizedBox(height: 15),

                  DropdownButtonFormField(
                    value: role,
                    decoration: inputStyle("Role"),
                    items: const [
                      DropdownMenuItem(
                        value: "Resident",
                        child: Text("Resident"),
                      ),
                      DropdownMenuItem(
                        value: "Officer",
                        child: Text("Officer"),
                      ),
                      DropdownMenuItem(
                        value: "Truck Driver",
                        child: Text("Truck Driver"),
                      ),
                    ],
                    onChanged: (v) {
                      setState(() => role = v!);
                    },
                  ),

                  roleFields(),

                  const SizedBox(height: 25),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: isLoading ? null : signUp,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: isLoading
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text("Create Account"),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
