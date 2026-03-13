import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class OfficerComplaintsPage extends StatefulWidget {
  const OfficerComplaintsPage({super.key});

  @override
  State<OfficerComplaintsPage> createState() => _OfficerComplaintsPageState();
}

class _OfficerComplaintsPageState extends State<OfficerComplaintsPage> {
  String selectedStatus = "pending";

  Future<String> getOfficerArea() async {
    final user = FirebaseAuth.instance.currentUser;

    final doc = await FirebaseFirestore.instance
        .collection("users")
        .doc(user!.uid)
        .get();

    return doc["area"];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Area Complaints")),

      body: FutureBuilder<String>(
        future: getOfficerArea(),

        builder: (context, areaSnapshot) {
          if (!areaSnapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final officerArea = areaSnapshot.data!;

          return Column(
            children: [
              /// STATUS FILTER TABS
              Padding(
                padding: const EdgeInsets.all(10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    statusCard("pending"),
                    statusCard("in_progress"),
                    statusCard("resolved"),
                  ],
                ),
              ),

              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection("complaints")
                      .orderBy("timestamp", descending: true)
                      .snapshots(),

                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final complaints = snapshot.data!.docs.where((doc) {
                      final data = doc.data() as Map<String, dynamic>;

                      return data["area"] == officerArea &&
                          data["status"] == selectedStatus;
                    }).toList();

                    if (complaints.isEmpty) {
                      return const Center(child: Text("No complaints"));
                    }

                    return ListView.builder(
                      itemCount: complaints.length,
                      padding: const EdgeInsets.all(12),

                      itemBuilder: (context, index) {
                        final doc = complaints[index];
                        final data = doc.data() as Map<String, dynamic>;

                        final imageUrl = data["imageUrl"];
                        final category = data["category"];
                        final description = data["description"];
                        final address = data["address"];
                        final status = data["status"];

                        return Card(
                          margin: const EdgeInsets.only(bottom: 15),

                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              /// IMAGE
                              if (imageUrl != null)
                                Container(
                                  height: 200,
                                  color: Colors.grey.shade100,
                                  child: Image.network(
                                    imageUrl,
                                    fit: BoxFit.contain,
                                  ),
                                ),

                              Padding(
                                padding: const EdgeInsets.all(12),

                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      category,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),

                                    const SizedBox(height: 5),

                                    Text(description),

                                    const SizedBox(height: 5),

                                    Text(
                                      address,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey,
                                      ),
                                    ),

                                    const SizedBox(height: 10),

                                    /// STATUS BUTTONS
                                    Row(
                                      children: [
                                        if (status == "pending")
                                          ElevatedButton(
                                            onPressed: () {
                                              updateStatus(
                                                doc.id,
                                                "in_progress",
                                              );
                                            },
                                            child: const Text("Start Work"),
                                          ),

                                        const SizedBox(width: 10),

                                        if (status != "resolved")
                                          ElevatedButton(
                                            onPressed: () {
                                              updateStatus(doc.id, "resolved");
                                            },
                                            child: const Text("Resolve"),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget statusCard(String status) {
    bool selected = selectedStatus == status;

    return GestureDetector(
      onTap: () {
        setState(() {
          selectedStatus = status;
        });
      },

      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),

        decoration: BoxDecoration(
          color: selected ? Colors.green : Colors.grey.shade200,
          borderRadius: BorderRadius.circular(20),
        ),

        child: Text(
          status.replaceAll("_", " ").toUpperCase(),
          style: TextStyle(color: selected ? Colors.white : Colors.black),
        ),
      ),
    );
  }

  Future<void> updateStatus(String complaintId, String status) async {
    final complaintRef = FirebaseFirestore.instance
        .collection("complaints")
        .doc(complaintId);

    /// Get complaint data
    final complaintDoc = await complaintRef.get();
    final data = complaintDoc.data() as Map<String, dynamic>;

    final userId = data["userId"];

    /// 1️⃣ Update complaint status
    await complaintRef.update({"status": status});

    /// 2️⃣ Prepare notification message
    String message = "";

    if (status == "in_progress") {
      message = "Your complaint is now being worked on.";
    }

    if (status == "resolved") {
      message = "Your complaint has been resolved.";
    }

    /// 3️⃣ Add notification document
    await FirebaseFirestore.instance.collection("notifications").add({
      "userId": userId,
      "complaintId": complaintId,
      "message": message,
      "timestamp": FieldValue.serverTimestamp(),
      "read": false,
    });
  }
}
