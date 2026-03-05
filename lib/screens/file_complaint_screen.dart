import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class FileComplaintScreen extends StatefulWidget {
  const FileComplaintScreen({super.key});

  @override
  State<FileComplaintScreen> createState() => _FileComplaintScreenState();
}

class _FileComplaintScreenState extends State<FileComplaintScreen> {
  File? _selectedImage;
  Uint8List? _webImage;
  final picker = ImagePicker();
  final TextEditingController descriptionController = TextEditingController();
  bool isLoading = false;

  // 📸 Pick Image
  Future<void> pickImage() async {
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null) {
      if (kIsWeb) {
        _webImage = await pickedFile.readAsBytes();
      } else {
        _selectedImage = File(pickedFile.path);
      }

      setState(() {});
    }
  }

  Future<String?> uploadToCloudinary(Uint8List imageBytes) async {
    const cloudName = "dh1ls0psw";
    const uploadPreset = "trash_tracker_upload";

    final url = Uri.parse(
      "https://api.cloudinary.com/v1_1/$cloudName/image/upload",
    );

    var request = http.MultipartRequest("POST", url);

    request.fields['upload_preset'] = uploadPreset;

    request.files.add(
      http.MultipartFile.fromBytes(
        'file',
        imageBytes,
        filename: "complaint.jpg",
      ),
    );

    var response = await request.send();

    if (response.statusCode == 200) {
      var responseData = await response.stream.bytesToString();
      var jsonData = json.decode(responseData);

      return jsonData["secure_url"];
    } else {
      return null;
    }
  }

  // ☁️ Submit Complaint
  Future<void> submitComplaint() async {
    if (_selectedImage == null &&
        _webImage == null &&
        descriptionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please add a photo or write a complaint"),
        ),
      );
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;
      String? imageUrl;

      // ✅ Upload image to Cloudinary
      if (_webImage != null) {
        imageUrl = await uploadToCloudinary(_webImage!);
      } else if (_selectedImage != null) {
        Uint8List imageBytes = await _selectedImage!.readAsBytes();
        imageUrl = await uploadToCloudinary(imageBytes);
      }

      // ✅ Save complaint to Firestore
      await FirebaseFirestore.instance.collection("complaints").add({
        "userId": user!.uid,
        "description": descriptionController.text.trim(),
        "imageUrl": imageUrl,
        "status": "pending",
        "timestamp": FieldValue.serverTimestamp(),
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Complaint submitted successfully")),
      );

      setState(() {
        _selectedImage = null;
        _webImage = null;
        descriptionController.clear();
      });
    } catch (e) {
      print(e);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Error submitting complaint")),
      );
    }

    setState(() {
      isLoading = false;
    });
  }

  @override
  void dispose() {
    descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("File Complaint")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // 📝 Description Field
            TextField(
              controller: descriptionController,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: "Describe your complaint",
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 20),

            // 📸 Image Preview
            if (_webImage != null)
              Image.memory(_webImage!, height: 200)
            else if (_selectedImage != null)
              Image.file(_selectedImage!, height: 200)
            else
              const Text("No image selected"),

            const SizedBox(height: 20),

            ElevatedButton(
              onPressed: pickImage,
              child: const Text("Take Photo (Optional)"),
            ),

            const SizedBox(height: 20),

            isLoading
                ? const CircularProgressIndicator()
                : ElevatedButton(
                    onPressed: submitComplaint,
                    child: const Text("Submit Complaint"),
                  ),
          ],
        ),
      ),
    );
  }
}
