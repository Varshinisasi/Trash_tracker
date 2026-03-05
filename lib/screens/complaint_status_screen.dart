import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ComplaintStatusScreen extends StatelessWidget {
  const ComplaintStatusScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(title: const Text("My Complaints")),

      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection("complaints")
            .where("userId", isEqualTo: user!.uid)
            .orderBy("timestamp", descending: true)
            .snapshots(),

        builder: (context, snapshot) {
          // 🔄 LOADING
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // ❌ ERROR
          if (snapshot.hasError) {
            return Center(child: Text("Something went wrong"));
          }

          // 📭 NO DATA
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("No complaints found"));
          }

          final complaints = snapshot.data!.docs;

          return ListView.builder(
            itemCount: complaints.length,
            itemBuilder: (context, index) {
              final doc = complaints[index];
              final data = doc.data() as Map<String, dynamic>;

              final imageUrl = data["imageUrl"];
              final status = data["status"] ?? "pending";
              final description = data["description"] ?? "";

              return Card(
                margin: const EdgeInsets.all(12),
                elevation: 4,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 📝 Description
                      if (description.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Text(
                            description,
                            style: const TextStyle(fontSize: 16),
                          ),
                        ),

                      // 📸 Image
                      if (imageUrl != null)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
                            imageUrl,
                            height: 150,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),

                      const SizedBox(height: 10),

                      // 📊 Status + Actions
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            "Status: $status",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: status == "resolved"
                                  ? Colors.green
                                  : status == "pending"
                                  ? Colors.orange
                                  : Colors.blue,
                            ),
                          ),

                          if (status == "pending")
                            Row(
                              children: [
                                // ✏️ EDIT
                                IconButton(
                                  icon: const Icon(Icons.edit),
                                  onPressed: () {
                                    _editComplaint(
                                      context,
                                      doc.id,
                                      description,
                                    );
                                  },
                                ),

                                // 🗑 DELETE
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete,
                                    color: Colors.red,
                                  ),
                                  onPressed: () {
                                    _deleteComplaint(context, doc.id);
                                  },
                                ),
                              ],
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

  // ✏️ EDIT COMPLAINT
  void _editComplaint(
    BuildContext context,
    String docId,
    String oldDescription,
  ) {
    TextEditingController controller = TextEditingController(
      text: oldDescription,
    );

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Edit Complaint"),

          content: TextField(
            controller: controller,
            maxLines: 3,
            decoration: const InputDecoration(border: OutlineInputBorder()),
          ),

          actions: [
            TextButton(
              child: const Text("Cancel"),
              onPressed: () => Navigator.pop(context),
            ),

            ElevatedButton(
              child: const Text("Update"),
              onPressed: () async {
                Navigator.pop(context);

                // 🔄 SHOW LOADING
                showDialog(
                  context: context,
                  barrierDismissible: false,
                  builder: (_) =>
                      const Center(child: CircularProgressIndicator()),
                );

                await FirebaseFirestore.instance
                    .collection("complaints")
                    .doc(docId)
                    .update({"description": controller.text.trim()});

                Navigator.pop(context);
              },
            ),
          ],
        );
      },
    );
  }

  // 🗑 DELETE COMPLAINT
  void _deleteComplaint(BuildContext context, String docId) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Delete Complaint"),
          content: const Text(
            "Are you sure you want to delete this complaint?",
          ),

          actions: [
            TextButton(
              child: const Text("Cancel"),
              onPressed: () => Navigator.pop(context),
            ),

            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text("Delete"),
              onPressed: () async {
                Navigator.pop(context);

                // 🔄 SHOW LOADING
                showDialog(
                  context: context,
                  barrierDismissible: false,
                  builder: (_) =>
                      const Center(child: CircularProgressIndicator()),
                );

                await FirebaseFirestore.instance
                    .collection("complaints")
                    .doc(docId)
                    .delete();

                Navigator.pop(context);
              },
            ),
          ],
        );
      },
    );
  }
}
