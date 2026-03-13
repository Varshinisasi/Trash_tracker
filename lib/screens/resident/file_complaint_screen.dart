import 'dart:io';
import 'dart:convert';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../services/location_service.dart';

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

  String selectedCategory = "Garbage Overflow";

  double? latitude;
  double? longitude;
  String address = "Location not fetched yet";
  String area = "";

  List<String> categories = [
    "Garbage Overflow",
    "Illegal Dumping",
    "Broken Bin",
    "Missed Pickup",
    "Other",
  ];

  /// 📸 Pick Image
  Future<void> pickImage() async {
    print("DEBUG: Opening image picker");

    final pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70,
      maxWidth: 1280,
      maxHeight: 1280,
    );
    if (pickedFile != null) {
      print("DEBUG: Image selected");

      if (kIsWeb) {
        _webImage = await pickedFile.readAsBytes();
        print("DEBUG: Web image bytes loaded");
      } else {
        _selectedImage = File(pickedFile.path);
        print("DEBUG: Mobile image path: ${pickedFile.path}");
      }

      setState(() {});
    } else {
      print("DEBUG: No image selected");
    }
  }

  Future<Uint8List> compressImage(Uint8List imageBytes) async {
    final compressed = await FlutterImageCompress.compressWithList(
      imageBytes,
      quality: 60,
      minWidth: 1024,
      minHeight: 1024,
    );

    print("DEBUG: Original size = ${imageBytes.length}");
    print("DEBUG: Compressed size = ${compressed.length}");

    return compressed;
  }

  /// ☁️ Upload Image to Cloudinary
  Future<String?> uploadToCloudinary(Uint8List imageBytes) async {
    print("DEBUG: Preparing image for upload");

    Uint8List finalBytes;

    if (kIsWeb) {
      /// Compression not supported on web
      print("DEBUG: Web detected - skipping compression");
      finalBytes = imageBytes;
    } else {
      /// Compress only on mobile
      print("DEBUG: Compressing mobile image");
      finalBytes = await compressImage(imageBytes);
    }

    const cloudName = "dh1ls0psw";
    const uploadPreset = "trash_tracker_upload";

    String fileName = "complaint_${DateTime.now().millisecondsSinceEpoch}.jpg";

    final url = Uri.parse(
      "https://api.cloudinary.com/v1_1/$cloudName/image/upload",
    );

    var request = http.MultipartRequest("POST", url);

    request.fields['upload_preset'] = uploadPreset;
    request.fields['folder'] = "complaints";

    request.files.add(
      http.MultipartFile.fromBytes('file', finalBytes, filename: fileName),
    );

    var response = await request.send();

    print("DEBUG: Cloudinary response: ${response.statusCode}");

    if (response.statusCode == 200) {
      var responseData = await response.stream.bytesToString();

      var jsonData = json.decode(responseData);

      String imageUrl = jsonData["secure_url"];

      print("DEBUG: Image uploaded successfully: $imageUrl");

      return imageUrl;
    } else {
      print("ERROR: Cloudinary upload failed");

      return null;
    }
  }

  /// 🚨 Submit Complaint
  Future<void> submitComplaint() async {
    print("DEBUG: Submit button pressed");

    if (_selectedImage == null &&
        _webImage == null &&
        descriptionController.text.trim().isEmpty) {
      print("ERROR: No image and no description");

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

      print("DEBUG: Current user: ${user?.uid}");

      if (user == null) {
        print("ERROR: User not logged in");

        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("User not logged in")));

        setState(() {
          isLoading = false;
        });

        return;
      }

      /// 🔹 Fetch location from service
      print("DEBUG: Fetching location");

      final locationData = await LocationService().getLocationData();

      print("DEBUG: Location data received: $locationData");

      if (locationData == null) {
        print("ERROR: Location data is NULL");

        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Unable to get location")));

        setState(() {
          isLoading = false;
        });

        return;
      }

      latitude = locationData["latitude"];
      longitude = locationData["longitude"];
      address = locationData["address"];
      area = locationData["area"];

      print("DEBUG: Latitude = $latitude");
      print("DEBUG: Longitude = $longitude");
      print("DEBUG: Address = $address");
      print("DEBUG: Area = $area");

      String? imageUrl;

      /// Upload Image
      if (_webImage != null) {
        print("DEBUG: Uploading WEB image");

        imageUrl = await uploadToCloudinary(_webImage!);
      } else if (_selectedImage != null) {
        print("DEBUG: Uploading MOBILE image");

        Uint8List imageBytes = await _selectedImage!.readAsBytes();

        imageUrl = await uploadToCloudinary(imageBytes);
      }

      print("DEBUG: Image URL = $imageUrl");

      /// Save complaint to Firestore
      print("DEBUG: Saving complaint to Firestore");

      await FirebaseFirestore.instance.collection("complaints").add({
        "userId": user.uid,
        "category": selectedCategory,
        "description": descriptionController.text.trim(),
        "imageUrl": imageUrl,
        "status": "pending",
        "latitude": latitude,
        "longitude": longitude,
        "address": address,
        "area": area,
        "timestamp": FieldValue.serverTimestamp(),
      });
      await FirebaseFirestore.instance.collection("notifications").add({
        "userId": user.uid,
        "title": "Complaint Submitted",
        "message": "Your complaint has been submitted successfully.",
        "timestamp": FieldValue.serverTimestamp(),
        "isRead": false,
      });
      print("DEBUG: Complaint successfully saved");

      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          title: const Text("Success"),
          content: const Text("Complaint submitted successfully"),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text("OK"),
            ),
          ],
        ),
      );

      setState(() {
        _selectedImage = null;
        _webImage = null;
        descriptionController.clear();
      });
    } catch (e) {
      print("ERROR OCCURRED: $e");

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
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            /// 📍 Location display
            Card(
              child: ListTile(
                leading: const Icon(Icons.location_on),
                title: Text(address),
                subtitle: Text(
                  latitude == null
                      ? "Location will be fetched on submit"
                      : "Lat: $latitude, Lng: $longitude",
                ),
              ),
            ),

            const SizedBox(height: 20),

            DropdownButtonFormField<String>(
              initialValue: selectedCategory,
              decoration: const InputDecoration(
                labelText: "Complaint Category",
                border: OutlineInputBorder(),
              ),
              items: categories.map((category) {
                return DropdownMenuItem(value: category, child: Text(category));
              }).toList(),
              onChanged: (value) {
                setState(() {
                  selectedCategory = value!;
                });
              },
            ),

            const SizedBox(height: 20),

            TextField(
              controller: descriptionController,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: "Describe your complaint",
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 20),

            if (_webImage != null)
              Image.memory(_webImage!, height: 200)
            else if (_selectedImage != null)
              Image.file(_selectedImage!, height: 200)
            else
              const Text("No image selected"),

            const SizedBox(height: 20),

            Center(
              child: Column(
                children: [
                  ElevatedButton(
                    onPressed: pickImage,
                    child: const Text("Upload Photo (Optional)"),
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
          ],
        ),
      ),
    );
  }
}
