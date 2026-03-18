import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:latlong2/latlong.dart';

class DriverPickupScreen extends StatelessWidget {
  final String? truckId;
  const DriverPickupScreen({super.key, this.truckId});

  Future<void> _navigate(double lat, double lng) async {
    final url =
        "https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=driving";
    if (await canLaunchUrl(Uri.parse(url))) {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _accept(
    BuildContext context,
    String requestId,
    Map<String, dynamic> data,
  ) async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final batch = FirebaseFirestore.instance.batch();

    final driverDoc = await FirebaseFirestore.instance
        .collection("users")
        .doc(uid)
        .get();
    final driverName = driverDoc["name"] ?? "Driver";

    String? actualTruckId = truckId;
    if (actualTruckId == null) {
      final truckQuery = await FirebaseFirestore.instance
          .collection("trucks")
          .where("driverId", isEqualTo: uid)
          .where("shiftStarted", isEqualTo: true)
          .limit(1)
          .get();
      if (truckQuery.docs.isNotEmpty) {
        actualTruckId = truckQuery.docs.first.id;
      }
    }

    final taskId = FirebaseFirestore.instance
        .collection("pickup_tasks")
        .doc()
        .id;

    // Create pickup task
    batch.set(
      FirebaseFirestore.instance.collection("pickup_tasks").doc(taskId),
      {
        "taskId": taskId,
        "binId": data["binId"],
        "driverId": uid,
        "driverName": driverName,
        "truckId": actualTruckId,
        "status": "assigned",
        "assignedAt": FieldValue.serverTimestamp(),
        "binLocation": {
          "latitude": data["latitude"],
          "longitude": data["longitude"],
          "address": data["address"],
          "ward": data["ward"],
          "zone": data["zone"],
        },
        "pickupRequestId": requestId,
      },
    );

    // Update pickup request
    batch.update(
      FirebaseFirestore.instance.collection("pickup_requests").doc(requestId),
      {
        "status": "assigned",
        "assignedDriver": uid,
        "assignedDriverName": driverName,
        "taskId": taskId,
        "acceptedAt": FieldValue.serverTimestamp(),
      },
    );

    // Update truck
    if (actualTruckId != null) {
      batch.update(
        FirebaseFirestore.instance.collection("trucks").doc(actualTruckId),
        {
          "currentTaskId": taskId,
          "status": "on_pickup",
          "destinationLat": data["latitude"],
          "destinationLng": data["longitude"],
        },
      );
    }

    // Update driver stats
    batch.set(
      FirebaseFirestore.instance.collection("driver_stats").doc(uid),
      {"accepted": FieldValue.increment(1)},
      SetOptions(merge: true),
    );

    await batch.commit();

    // Notify officer
    final ward = data["ward"] ?? "";
    final officerSnap = await FirebaseFirestore.instance
        .collection("users")
        .where("role", isEqualTo: "officer")
        .where("ward", isEqualTo: ward)
        .limit(1)
        .get();

    if (officerSnap.docs.isNotEmpty) {
      await FirebaseFirestore.instance.collection("officer_notifications").add({
        "officerId": officerSnap.docs.first.id,
        "title": "🚛 Pickup Assigned",
        "body": "Driver $driverName assigned to Bin ${data["binId"]}",
        "binId": data["binId"],
        "taskId": taskId,
        "driverName": driverName,
        "truckId": actualTruckId,
        "ward": ward,
        "timestamp": FieldValue.serverTimestamp(),
        "read": false,
        "type": "pickup_assigned",
      });
    }

    if (context.mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => DriverActiveTaskScreen(
            taskId: taskId,
            binId: data["binId"],
            binLocation: LatLng(
              (data["latitude"] as num).toDouble(),
              (data["longitude"] as num).toDouble(),
            ),
            address: data["address"],
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Pickup Requests"),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection("pickup_requests")
            .where("status", isEqualTo: "pending")
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data!.docs
              .where(
                (d) => !List<String>.from(
                  d["rejectedDrivers"] ?? [],
                ).contains(uid),
              )
              .toList();

          if (docs.isEmpty) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.inbox, size: 60, color: Colors.grey),
                  SizedBox(height: 12),
                  Text(
                    "No pending pickup requests",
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

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 3,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _chip(data["binId"] ?? "Bin", Colors.green),
                          const Spacer(),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on,
                            size: 14,
                            color: Colors.grey,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              data["address"] ?? "",
                              style: const TextStyle(
                                color: Colors.grey,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(
                            Icons.grid_view,
                            size: 13,
                            color: Colors.grey,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            "Zone: ${data["zone"] ?? "–"}  ·  Ward: ${data["ward"] ?? "–"}",
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              icon: const Icon(Icons.check),
                              label: const Text("Accept"),
                              onPressed: () => _accept(context, doc.id, data),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.red,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              icon: const Icon(Icons.close),
                              label: const Text("Reject"),
                              onPressed: () =>
                                  _showRejectDialog(context, doc.id, data),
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

  Future<void> _showRejectDialog(
    BuildContext context,
    String requestId,
    Map<String, dynamic> data,
  ) async {
    final reasonCtrl = TextEditingController();
    String? selectedReason;
    const reasons = [
      "Truck full",
      "Out of route",
      "Mechanical issue",
      "Already on another pickup",
      "Other",
    ];

    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text("Reject Pickup"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("Select a reason:"),
              const SizedBox(height: 8),
              ...reasons.map(
                (r) => RadioListTile<String>(
                  value: r,
                  groupValue: selectedReason,
                  title: Text(r),
                  dense: true,
                  onChanged: (v) => setS(() => selectedReason = v),
                ),
              ),
              if (selectedReason == "Other")
                TextField(
                  controller: reasonCtrl,
                  decoration: const InputDecoration(
                    hintText: "Describe…",
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 2,
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text("CANCEL"),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              onPressed: selectedReason == null
                  ? null
                  : () {
                      final reason = selectedReason == "Other"
                          ? reasonCtrl.text.trim()
                          : selectedReason!;
                      Navigator.pop(ctx, reason);
                    },
              child: const Text("CONFIRM"),
            ),
          ],
        ),
      ),
    );

    if (result != null && result.isNotEmpty) {
      await _reject(context, requestId, data, result);
    }
  }

  Future<void> _reject(
    BuildContext context,
    String requestId,
    Map<String, dynamic> data,
    String reason,
  ) async {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    await FirebaseFirestore.instance
        .collection("pickup_requests")
        .doc(requestId)
        .update({
          "rejectedDrivers": FieldValue.arrayUnion([uid]),
          "rejectionReasons.$uid": reason,
        });

    await FirebaseFirestore.instance.collection("driver_stats").doc(uid).set({
      "rejected": FieldValue.increment(1),
    }, SetOptions(merge: true));

    // Notify next driver
    final zone = data["zone"] ?? "";
    final rejectedList = List<String>.from(data["rejectedDrivers"] ?? [])
      ..add(uid);

    final driversSnap = await FirebaseFirestore.instance
        .collection("trucks")
        .where("zone", isEqualTo: zone)
        .where("shiftStarted", isEqualTo: true)
        .get();

    for (final truck in driversSnap.docs) {
      final dId = truck["driverId"];
      if (dId != null && !rejectedList.contains(dId)) {
        await FirebaseFirestore.instance
            .collection("driver_notifications")
            .add({
              "driverId": dId,
              "title": "New Bin Pickup Request",
              "body": "Bin ${data["binId"]} needs pickup at ${data["address"]}",
              "requestId": requestId,
              "binId": data["binId"],
              "address": data["address"],
              "zone": zone,
              "ward": data["ward"],
              "latitude": data["latitude"],
              "longitude": data["longitude"],
              "timestamp": FieldValue.serverTimestamp(),
              "read": false,
            });
        break;
      }
    }

    if (context.mounted) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text("Pickup Rejected"),
          content: Text("You have rejected this pickup. Reason: $reason"),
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

  Widget _chip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

// Active Task Screen
class DriverActiveTaskScreen extends StatefulWidget {
  final String taskId;
  final String binId;
  final LatLng binLocation;
  final String address;

  const DriverActiveTaskScreen({
    super.key,
    required this.taskId,
    required this.binId,
    required this.binLocation,
    required this.address,
  });

  @override
  State<DriverActiveTaskScreen> createState() => _DriverActiveTaskScreenState();
}

class _DriverActiveTaskScreenState extends State<DriverActiveTaskScreen> {
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _markAsInProgress();
  }

  Future<void> _markAsInProgress() async {
    await FirebaseFirestore.instance
        .collection("pickup_tasks")
        .doc(widget.taskId)
        .update({
          "status": "in_progress",
          "startedAt": FieldValue.serverTimestamp(),
        });
  }

  Future<void> _navigateToBin() async {
    final url =
        "https://www.google.com/maps/dir/?api=1&destination=${widget.binLocation.latitude},${widget.binLocation.longitude}&travelmode=driving";
    if (await canLaunchUrl(Uri.parse(url))) {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _markAsCleared() async {
    setState(() => _isLoading = true);

    final uid = FirebaseAuth.instance.currentUser!.uid;
    final batch = FirebaseFirestore.instance.batch();

    try {
      // Update pickup task as completed
      batch.update(
        FirebaseFirestore.instance
            .collection("pickup_tasks")
            .doc(widget.taskId),
        {"status": "completed", "completedAt": FieldValue.serverTimestamp()},
      );

      // Update truck status back to idle
      final truckQuery = await FirebaseFirestore.instance
          .collection("trucks")
          .where("driverId", isEqualTo: uid)
          .where("shiftStarted", isEqualTo: true)
          .limit(1)
          .get();

      if (truckQuery.docs.isNotEmpty) {
        final truckId = truckQuery.docs.first.id;
        batch.update(
          FirebaseFirestore.instance.collection("trucks").doc(truckId),
          {
            "currentTaskId": null,
            "status": "idle",
            "destinationLat": null,
            "destinationLng": null,
          },
        );
      }

      // Update driver stats
      batch.set(
        FirebaseFirestore.instance.collection("driver_stats").doc(uid),
        {"completed": FieldValue.increment(1)},
        SetOptions(merge: true),
      );

      await batch.commit();

      // Notify officer
      final taskDoc = await FirebaseFirestore.instance
          .collection("pickup_tasks")
          .doc(widget.taskId)
          .get();
      final taskData = taskDoc.data() as Map<String, dynamic>;
      final ward = taskData["binLocation"]?["ward"] ?? "";

      final officerSnap = await FirebaseFirestore.instance
          .collection("users")
          .where("role", isEqualTo: "officer")
          .where("ward", isEqualTo: ward)
          .limit(1)
          .get();

      if (officerSnap.docs.isNotEmpty) {
        await FirebaseFirestore.instance
            .collection("officer_notifications")
            .add({
              "officerId": officerSnap.docs.first.id,
              "title": "✅ Bin Cleared",
              "body": "Bin ${widget.binId} has been cleared",
              "binId": widget.binId,
              "taskId": widget.taskId,
              "timestamp": FieldValue.serverTimestamp(),
              "read": false,
              "type": "bin_cleared",
            });
      }

      if (mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text("Success"),
            content: const Text("✅ Bin cleared successfully!"),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.popUntil(context, (route) => route.isFirst);
                },
                child: const Text("OK"),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text("Error"),
            content: Text("Failed to clear bin: $e"),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text("OK"),
              ),
            ],
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Active Pickup Task"),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.green.shade100,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.delete_outline,
                            color: Colors.green,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Bin: ${widget.binId}",
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                widget.address,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey[600],
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 30),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.blue.shade200),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.timer, size: 16, color: Colors.blue),
                          SizedBox(width: 6),
                          Text(
                            "Status: In Progress",
                            style: TextStyle(
                              color: Colors.blue,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 30),
            Expanded(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: double.infinity,
                      height: 60,
                      child: ElevatedButton.icon(
                        onPressed: _navigateToBin,
                        icon: const Icon(Icons.navigation, size: 24),
                        label: const Text(
                          "Navigate to Bin",
                          style: TextStyle(fontSize: 16),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 60,
                      child: ElevatedButton.icon(
                        onPressed: _isLoading ? null : _markAsCleared,
                        icon: _isLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.check_circle, size: 24),
                        label: Text(
                          _isLoading ? "Processing..." : "✓ Mark as Cleared",
                          style: const TextStyle(fontSize: 16),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
