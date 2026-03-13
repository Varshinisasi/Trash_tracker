import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class PendingApprovalsTab extends StatelessWidget {
  const PendingApprovalsTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),

      child: StreamBuilder(
        stream: FirebaseFirestore.instance
            .collection("users")
            .where("approved", isEqualTo: false)
            .snapshots(),

        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final users = snapshot.data!.docs;

          if (users.isEmpty) {
            return const Center(child: Text("No pending approvals"));
          }

          return ListView.builder(
            itemCount: users.length,

            itemBuilder: (context, index) {
              final data = users[index].data();

              String name = data["name"] ?? "No Name";
              String email = data["email"] ?? "No Email";
              String role = data["role"] ?? "Unknown";

              return Card(
                margin: const EdgeInsets.symmetric(vertical: 10),

                child: Padding(
                  padding: const EdgeInsets.all(16),

                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,

                    children: [
                      Text("Name: $name"),
                      Text("Email: $email"),
                      Text("Role: $role"),

                      const SizedBox(height: 10),

                      Row(
                        children: [
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(
                                0xFF4CAF50,
                              ), // theme green
                              foregroundColor: Colors.black,
                              elevation: 2,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 10,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),

                            onPressed: () {
                              FirebaseFirestore.instance
                                  .collection("users")
                                  .doc(users[index].id)
                                  .update({"approved": true});
                            },

                            child: const Text(
                              "Approve",
                              style: TextStyle(fontWeight: FontWeight.normal),
                            ),
                          ),
                          const SizedBox(width: 10),

                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(
                                0xFFE57373,
                              ), // soft red
                              foregroundColor: Colors.black,
                              elevation: 2,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 10,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),

                            onPressed: () {
                              FirebaseFirestore.instance
                                  .collection("users")
                                  .doc(users[index].id)
                                  .delete();
                            },

                            child: const Text(
                              "Reject",
                              style: TextStyle(fontWeight: FontWeight.normal),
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
      ),
    );
  }
}
