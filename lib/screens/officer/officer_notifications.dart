import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class OfficerNotificationsPage extends StatelessWidget {
  const OfficerNotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Officer Notifications"),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.done_all),
            onPressed: () async {
              final batch = FirebaseFirestore.instance.batch();
              final snapshot = await FirebaseFirestore.instance
                  .collection("officer_notifications")
                  .where("officerId", isEqualTo: uid)
                  .where("read", isEqualTo: false)
                  .get();

              for (var doc in snapshot.docs) {
                batch.update(doc.reference, {"read": true});
              }
              await batch.commit();

              if (context.mounted) {
                showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text("Success"),
                    content: const Text("All notifications marked as read"),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text("OK"),
                      ),
                    ],
                  ),
                );
              }
            },
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection("officer_notifications")
            .where("officerId", isEqualTo: uid)
            .orderBy("timestamp", descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data!.docs;
          if (docs.isEmpty) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.notifications_none, size: 64, color: Colors.grey),
                  SizedBox(height: 12),
                  Text(
                    "No notifications yet",
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: docs.length,
            itemBuilder: (context, i) {
              final doc = docs[i];
              final data = doc.data() as Map<String, dynamic>;
              final isUnread = !(data["read"] ?? false);

              return Card(
                color: isUnread ? Colors.green[50] : Colors.white,
                margin: const EdgeInsets.only(bottom: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: isUnread
                      ? const BorderSide(color: Colors.green, width: 1.5)
                      : BorderSide.none,
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () {
                    FirebaseFirestore.instance
                        .collection("officer_notifications")
                        .doc(doc.id)
                        .update({"read": true});

                    _handleNotificationTap(context, data);
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 18,
                              backgroundColor: _getTypeColor(data["type"]),
                              child: Icon(
                                _getTypeIcon(data["type"]),
                                color: Colors.white,
                                size: 18,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                data["title"] ?? "",
                                style: TextStyle(
                                  fontWeight: isUnread
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                ),
                              ),
                            ),
                            if (isUnread)
                              Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: Colors.green,
                                  shape: BoxShape.circle,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          data["body"] ?? "",
                          style: const TextStyle(fontSize: 13),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: [
                            if (data["binId"] != null)
                              _chip(
                                Icons.delete_outline,
                                "Bin: ${data["binId"]}",
                              ),
                            if (data["ward"] != null)
                              _chip(
                                Icons.location_city,
                                "Ward: ${data["ward"]}",
                              ),
                            if (data["zone"] != null)
                              _chip(Icons.grid_view, "Zone: ${data["zone"]}"),
                            if (data["driverName"] != null)
                              _chip(
                                Icons.person,
                                "Driver: ${data["driverName"]}",
                              ),
                            if (data["truckId"] != null)
                              _chip(
                                Icons.local_shipping,
                                "Truck: ${data["truckId"]}",
                              ),
                          ],
                        ),
                        if (data["timestamp"] != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              _formatTimestamp(data["timestamp"]),
                              style: const TextStyle(
                                fontSize: 10,
                                color: Colors.grey,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _handleNotificationTap(BuildContext context, Map<String, dynamic> data) {
    final type = data["type"];

    if (type == "pickup_assigned" && data["truckId"] != null) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text("Pickup Assigned"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Driver: ${data["driverName"]}"),
              Text("Truck: ${data["truckId"]}"),
              Text("Bin: ${data["binId"]}"),
              Text("Ward: ${data["ward"]}"),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text("CLOSE"),
            ),
          ],
        ),
      );
    } else if (type == "bin_cleared" && data["binId"] != null) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text("Bin Cleared"),
          content: Text("Bin ${data["binId"]} has been cleared"),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text("OK"),
            ),
          ],
        ),
      );
    }
  }

  Color _getTypeColor(String? type) {
    switch (type) {
      case "pickup_assigned":
        return Colors.green;
      case "bin_cleared":
        return Colors.blue;
      default:
        return Colors.orange;
    }
  }

  IconData _getTypeIcon(String? type) {
    switch (type) {
      case "pickup_assigned":
        return Icons.local_shipping;
      case "bin_cleared":
        return Icons.check_circle;
      default:
        return Icons.notifications;
    }
  }

  String _formatTimestamp(dynamic timestamp) {
    if (timestamp == null) return "";
    if (timestamp is Timestamp) {
      final date = timestamp.toDate();
      final now = DateTime.now();
      final difference = now.difference(date);

      if (difference.inDays > 0) {
        return "${difference.inDays}d ago";
      } else if (difference.inHours > 0) {
        return "${difference.inHours}h ago";
      } else if (difference.inMinutes > 0) {
        return "${difference.inMinutes}m ago";
      } else {
        return "Just now";
      }
    }
    return "";
  }

  Widget _chip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: Colors.grey),
          const SizedBox(width: 3),
          Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
        ],
      ),
    );
  }
}
