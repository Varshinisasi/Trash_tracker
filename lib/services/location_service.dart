import 'package:geolocator/geolocator.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class LocationService {
  Future<Map<String, dynamic>?> getLocationData() async {
    try {
      print("DEBUG: Checking if location service enabled");

      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        print("ERROR: Location services disabled");
        return null;
      }

      print("DEBUG: Checking permission");
      LocationPermission permission = await Geolocator.checkPermission();
      print("DEBUG: Current permission: $permission");

      if (permission == LocationPermission.denied) {
        print("DEBUG: Requesting permission");
        permission = await Geolocator.requestPermission();
        print("DEBUG: Permission after request: $permission");
      }

      if (permission == LocationPermission.deniedForever) {
        print("ERROR: Location permission permanently denied");
        return null;
      }

      print("DEBUG: Getting current position");
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      double latitude = position.latitude;
      double longitude = position.longitude;
      print("DEBUG: Latitude = $latitude");
      print("DEBUG: Longitude = $longitude");

      // Try geocoding with fallback
      return await _getLocationWithGeocoding(latitude, longitude);
    } catch (e) {
      print("LOCATION ERROR: $e");
      return null;
    }
  }

  Future<Map<String, dynamic>> _getLocationWithGeocoding(
    double latitude,
    double longitude,
  ) async {
    try {
      final url =
          "https://nominatim.openstreetmap.org/reverse?lat=$latitude&lon=$longitude&format=json";

      final response = await http.get(
        Uri.parse(url),
        headers: {"User-Agent": "flutter-app"},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        final address = data["display_name"] ?? "Unknown";

        final addressData = data["address"] ?? {};

        String area =
            addressData["suburb"] ??
            addressData["neighbourhood"] ??
            addressData["village"] ??
            addressData["town"] ??
            "Unknown";

        String city =
            addressData["city"] ??
            addressData["town"] ??
            addressData["village"] ??
            "";

        String state = addressData["state"] ?? "";
        String country = addressData["country"] ?? "";

        print("DEBUG: Address = $address");
        print("DEBUG: Area = $area");

        return {
          "latitude": latitude,
          "longitude": longitude,
          "address": address,
          "area": area,
          "city": city,
          "state": state,
          "country": country,
        };
      }
    } catch (e) {
      print("REVERSE GEOCODE ERROR: $e");
    }

    return {
      "latitude": latitude,
      "longitude": longitude,
      "address": "Lat: $latitude, Lng: $longitude",
      "area": "Unknown",
    };
  }

  String _safeTrim(String? value) {
    if (value == null || value.trim().isEmpty) return '';
    return value.trim();
  }
}
