import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class TruckTrackingPage extends StatelessWidget {
  const TruckTrackingPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Truck Tracking")),

      body: StreamBuilder(
        stream: FirebaseFirestore.instance.collection("trucks").snapshots(),

        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          var docs = snapshot.data!.docs;

          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,

            child: DataTable(
              columns: const [
                DataColumn(label: Text("Truck")),
                DataColumn(label: Text("Driver")),
                DataColumn(label: Text("Phone")),
                DataColumn(label: Text("Latitude")),
                DataColumn(label: Text("Longitude")),
              ],

              rows: docs.map((doc) {
                return DataRow(
                  cells: [
                    DataCell(Text(doc["truckNumber"])),

                    DataCell(
                      GestureDetector(
                        child: Text(doc["driverName"]),
                        onTap: () {
                          showDialog(
                            context: context,
                            builder: (_) => AlertDialog(
                              title: Text(doc["driverName"]),
                              content: Text(
                                "Truck: ${doc["truckNumber"]}\nPhone: ${doc["phone"]}",
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                    DataCell(Text(doc["phone"])),
                    DataCell(Text(doc["latitude"].toString())),
                    DataCell(Text(doc["longitude"].toString())),
                  ],
                );
              }).toList(),
            ),
          );
        },
      ),
    );
  }
}
