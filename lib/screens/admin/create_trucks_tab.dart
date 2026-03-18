import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class CreateTrucksTab extends StatefulWidget {
  const CreateTrucksTab({super.key});

  @override
  State<CreateTrucksTab> createState() => _CreateTrucksTabState();
}

class _CreateTrucksTabState extends State<CreateTrucksTab> {
  final _formKey = GlobalKey<FormState>();
  final truckController = TextEditingController();
  final stateController = TextEditingController();
  final districtController = TextEditingController();
  final cityController = TextEditingController();
  final zoneController = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    truckController.dispose();
    stateController.dispose();
    districtController.dispose();
    cityController.dispose();
    zoneController.dispose();
    super.dispose();
  }

  Future<void> createTruck() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await FirebaseFirestore.instance.collection("trucks").add({
        "truckNumber": truckController.text.trim().toUpperCase(),
        "state": stateController.text.trim(),
        "district": districtController.text.trim(),
        "city": cityController.text.trim(),
        "zone": zoneController.text.trim(),
        "driverId": null,
        "driverName": null,
        "latitude": null,
        "longitude": null,
        "ward": null,
        "shiftStarted": false,
        "lastUpdated": null,
        "currentRequestId": null,
      });
      _formKey.currentState!.reset();
      [
        truckController,
        stateController,
        districtController,
        cityController,
        zoneController,
      ].forEach((c) => c.clear());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Truck added successfully ✓"),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red),
        );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget inputField(
    TextEditingController controller,
    String label,
    IconData icon, {
    String? hint,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        decoration: InputDecoration(
          prefixIcon: Icon(icon),
          labelText: label,
          hintText: hint,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        ),
        validator: (v) =>
            (v == null || v.trim().isEmpty) ? "$label is required" : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        child: Card(
          elevation: 4,
          child: Container(
            width: 450,
            padding: const EdgeInsets.all(30),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Register New Truck",
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 25),
                  inputField(
                    truckController,
                    "Truck Number",
                    Icons.local_shipping,
                    hint: "e.g. TN 37 AB 2045",
                  ),
                  inputField(stateController, "State", Icons.map),
                  inputField(
                    districtController,
                    "District",
                    Icons.location_city,
                  ),
                  inputField(cityController, "City", Icons.location_on),
                  inputField(
                    zoneController,
                    "Zone",
                    Icons.grid_view,
                    hint: "e.g. North Zone",
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 45,
                    child: ElevatedButton.icon(
                      icon: _loading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.add),
                      label: Text(_loading ? "Saving…" : "Create Truck"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xff4CAF50),
                      ),
                      onPressed: _loading ? null : createTruck,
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
