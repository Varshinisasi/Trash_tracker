import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class ImageClassificationScreen extends StatefulWidget {
  const ImageClassificationScreen({super.key});

  @override
  State<ImageClassificationScreen> createState() =>
      _ImageClassificationScreenState();
}

class _ImageClassificationScreenState extends State<ImageClassificationScreen> {
  File? selectedImage;
  Uint8List? webImage;

  String result = "No image classified yet";

  final picker = ImagePicker();

  Future<void> pickImage() async {
    final picked = await picker.pickImage(source: ImageSource.gallery);

    if (picked != null) {
      if (kIsWeb) {
        webImage = await picked.readAsBytes();
      } else {
        selectedImage = File(picked.path);
      }

      setState(() {});
    }
  }

  Future<void> classifyImage() async {
    try {
      Uint8List imageBytes;

      if (kIsWeb) {
        imageBytes = webImage!;
      } else {
        imageBytes = await selectedImage!.readAsBytes();
      }

      var request = http.MultipartRequest(
        'POST',
        Uri.parse("https://jayasri0509-waste-classifier.hf.space/predict_api"),
      );

      request.files.add(
        http.MultipartFile.fromBytes('file', imageBytes, filename: "image.jpg"),
      );

      var response = await request.send();

      var responseBody = await response.stream.bytesToString();

      var jsonResponse = jsonDecode(responseBody);

      setState(() {
        result = jsonResponse["prediction"];
      });
    } catch (e) {
      print(e);

      setState(() {
        result = "Prediction failed";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 500,
        padding: const EdgeInsets.all(30),

        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              "Waste Image Classification",
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.green,
              ),
            ),

            const SizedBox(height: 30),

            /// IMAGE PREVIEW
            if (webImage != null)
              Image.memory(webImage!, height: 220)
            else if (selectedImage != null)
              Image.file(selectedImage!, height: 220)
            else
              Container(
                height: 220,
                width: double.infinity,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                ),
                child: const Text("No image selected"),
              ),

            const SizedBox(height: 25),

            /// PICK IMAGE
            ElevatedButton.icon(
              onPressed: pickImage,
              icon: const Icon(Icons.upload),
              label: const Text("Upload Image"),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 14,
                ),
              ),
            ),

            const SizedBox(height: 20),

            /// CLASSIFY BUTTON
            ElevatedButton.icon(
              onPressed: classifyImage,
              icon: const Icon(Icons.analytics),
              label: const Text("Classify Image"),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 14,
                ),
              ),
            ),

            const SizedBox(height: 30),

            /// RESULT
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: Colors.green[50],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                result,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
