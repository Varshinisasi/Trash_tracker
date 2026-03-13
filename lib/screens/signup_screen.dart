import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;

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

  File? licenseImage;
  String? licenseUrl;

  final picker = ImagePicker();

  Future pickLicense() async {
    final picked = await picker.pickImage(source: ImageSource.gallery);

    if (picked != null) {
      setState(() {
        licenseImage = File(picked.path);
      });

      licenseUrl = await uploadToCloudinary(licenseImage!);
    }
  }

  Future<String?> uploadToCloudinary(File file) async {
    const cloudName = "dh1ls0psw";
    const uploadPreset = "trash_tracker_upload";

    final url = Uri.parse(
      "https://api.cloudinary.com/v1_1/$cloudName/image/upload",
    );

    var request = http.MultipartRequest("POST", url);

    request.fields["upload_preset"] = uploadPreset;

    request.files.add(await http.MultipartFile.fromPath("file", file.path));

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

    setState(() => isLoading = true);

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

  Widget roleFields() {
    if (role == "Truck Driver") {
      return Column(
        children: [
          const SizedBox(height: 15),

          TextFormField(
            controller: truckController,
            decoration: inputStyle("Truck Number"),
          ),

          const SizedBox(height: 15),

          TextFormField(
            controller: phoneController,
            decoration: inputStyle("Phone"),
          ),

          const SizedBox(height: 15),

          ElevatedButton(
            onPressed: pickLicense,
            child: const Text("Upload Driver License"),
          ),

          const SizedBox(height: 10),

          if (licenseImage != null) Image.file(licenseImage!, height: 120),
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
          ),

          const SizedBox(height: 15),

          TextFormField(
            controller: areaController,
            decoration: inputStyle("Area"),
          ),

          const SizedBox(height: 15),

          TextFormField(
            controller: phoneController,
            decoration: inputStyle("Phone"),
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
          ),
          const SizedBox(height: 15),
          TextFormField(
            controller: phoneController,
            decoration: inputStyle("Phone"),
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
                ),
                const SizedBox(height: 15),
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
                const SizedBox(height: 15),
                DropdownButtonFormField(
                  initialValue: role,
                  decoration: inputStyle("Role"),
                  items: const [
                    DropdownMenuItem(
                      value: "Resident",
                      child: Text("Resident"),
                    ),
                    DropdownMenuItem(value: "Officer", child: Text("Officer")),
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
                    onPressed: signUp,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: const Text("Create Account"),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
