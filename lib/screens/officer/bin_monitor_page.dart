import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class BinMonitoringPage extends StatelessWidget {
  const BinMonitoringPage({super.key});

  Future<String> getOfficerArea() async {
    final user = FirebaseAuth.instance.currentUser;

    final doc = await FirebaseFirestore.instance
        .collection("users")
        .doc(user!.uid)
        .get();

    return doc["area"];
  }

  Color getStatusColor(int level) {
    if (level > 90) return Colors.red;
    if (level > 70) return Colors.orange;
    if (level > 30) return Colors.yellow.shade700;
    return Colors.green;
  }

  String getStatusText(int level) {
    if (level > 90) return "Overflow";
    if (level > 70) return "Full";
    if (level > 30) return "Half";
    return "Empty";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Bin Monitoring")),

      body: FutureBuilder<String>(
        future: getOfficerArea(),

        builder: (context, areaSnapshot) {
          if (!areaSnapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final officerArea = areaSnapshot.data!;

          return StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection("bins")
                .where("area", isEqualTo: officerArea)
                .snapshots(),

            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final bins = snapshot.data!.docs;

              if (bins.isEmpty) {
                return const Center(child: Text("No bins in your area"));
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: bins.length,

                itemBuilder: (context, index) {
                  final data = bins[index].data() as Map<String, dynamic>;

                  final level = data["level"] ?? 0;
                  final statusColor = getStatusColor(level);

                  return Card(
                    margin: const EdgeInsets.only(bottom: 15),

                    child: Padding(
                      padding: const EdgeInsets.all(16),

                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Bin ${data["binId"]}",
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),

                          const SizedBox(height: 4),

                          Text(data["address"] ?? ""),

                          const SizedBox(height: 12),

                          LinearProgressIndicator(
                            value: level / 100,
                            minHeight: 8,
                            backgroundColor: Colors.grey.shade200,
                            valueColor: AlwaysStoppedAnimation(statusColor),
                          ),

                          const SizedBox(height: 6),

                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,

                            children: [
                              Text("$level% full"),

                              Text(
                                getStatusText(level),
                                style: TextStyle(
                                  color: statusColor,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
