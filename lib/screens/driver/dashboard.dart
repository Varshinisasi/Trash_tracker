import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'driver_pickups.dart';
import 'driver_notifications.dart';
import 'driver_pickup_history_page.dart';
import '../../services/location_service.dart';

class DriverDashboard extends StatefulWidget {
  const DriverDashboard({super.key});

  @override
  State<DriverDashboard> createState() => _DriverDashboardState();
}

class _DriverDashboardState extends State<DriverDashboard> {
  int completed = 0, accepted = 0, rejected = 0;
  int stateRank = 0;
  bool shiftStarted = false;
  String? activeTruckId;

  List<DocumentSnapshot> trucks = [];
  String? selectedTruckId;

  // Full location map
  Map<String, dynamic>? _locationData;
  LatLng? currentLatLng;
  String driverName = "Driver";

  bool _showDebug = true;

  final LocationService _locationService = LocationService();
  final MapController _mapController = MapController();
  StreamSubscription? _statsSub;

  @override
  void initState() {
    super.initState();
    _loadDriverInfo();
    _detectLocationAndTrucks();
    _subscribeStats();
    _checkForActiveTask();
  }

  @override
  void dispose() {
    _locationService.stopLiveTracking();
    _statsSub?.cancel();
    super.dispose();
  }

  // Check if driver already has an active task
  Future<void> _checkForActiveTask() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    final taskSnapshot = await FirebaseFirestore.instance
        .collection("pickup_tasks")
        .where("driverId", isEqualTo: uid)
        .where("status", whereIn: ["assigned", "in_progress"])
        .limit(1)
        .get();

    if (taskSnapshot.docs.isNotEmpty && mounted) {
      final task = taskSnapshot.docs.first;
      final data = task.data() as Map<String, dynamic>;
      final binLocation = data["binLocation"] as Map<String, dynamic>?;

      if (binLocation != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => DriverActiveTaskScreen(
                taskId: task.id,
                binId: data["binId"] ?? "",
                binLocation: LatLng(
                  (binLocation["latitude"] as num).toDouble(),
                  (binLocation["longitude"] as num).toDouble(),
                ),
                address: binLocation["address"] ?? "",
              ),
            ),
          );
        });
      }
    }
  }

  Future<void> _loadDriverInfo() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final doc = await FirebaseFirestore.instance
        .collection("users")
        .doc(uid)
        .get();
    if (doc.exists && mounted) {
      setState(() => driverName = doc["name"] ?? "Driver");
    }
  }

  Future<void> _detectLocationAndTrucks() async {
    final loc = await _locationService.getLocationData();

    if (loc == null || !mounted) return;

    setState(() {
      _locationData = loc;
      currentLatLng = LatLng(
        (loc["latitude"] as num).toDouble(),
        (loc["longitude"] as num).toDouble(),
      );
    });

    await _loadTrucks(loc);
  }

  Future<void> _loadTrucks(Map<String, dynamic> loc) async {
    final city = (loc["city"] as String?)?.trim() ?? "";
    final state = (loc["state"] as String?)?.trim() ?? "";

    // Try city match first
    var snap = await FirebaseFirestore.instance
        .collection("trucks")
        .where("city", isEqualTo: city)
        .where("shiftStarted", isEqualTo: false)
        .get();

    // Then state match
    if (snap.docs.isEmpty && state.isNotEmpty) {
      snap = await FirebaseFirestore.instance
          .collection("trucks")
          .where("state", isEqualTo: state)
          .where("shiftStarted", isEqualTo: false)
          .get();
    }

    // Finally all unstarted trucks
    if (snap.docs.isEmpty) {
      snap = await FirebaseFirestore.instance
          .collection("trucks")
          .where("shiftStarted", isEqualTo: false)
          .get();
    }

    if (mounted) setState(() => trucks = snap.docs);
  }

  void _subscribeStats() {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    _statsSub = FirebaseFirestore.instance
        .collection("driver_stats")
        .doc(uid)
        .snapshots()
        .listen((doc) async {
          if (!doc.exists || !mounted) return;
          final c = (doc["completed"] as num?)?.toInt() ?? 0;
          final a = (doc["accepted"] as num?)?.toInt() ?? 0;
          final r = (doc["rejected"] as num?)?.toInt() ?? 0;
          final rank = await _calcRank(uid);
          if (mounted) {
            setState(() {
              completed = c;
              accepted = a;
              rejected = r;
              stateRank = rank;
            });
          }
        });
  }

  Future<int> _calcRank(String uid) async {
    final snap = await FirebaseFirestore.instance
        .collection("driver_stats")
        .orderBy("completed", descending: true)
        .get();
    for (int i = 0; i < snap.docs.length; i++) {
      if (snap.docs[i].id == uid) return i + 1;
    }
    return snap.docs.length + 1;
  }

  Future<void> _startShift() async {
    if (selectedTruckId == null) {
      _showDialog(
        title: "Cannot Start Shift",
        message: "Please select a truck first",
        isError: true,
      );
      return;
    }

    final uid = FirebaseAuth.instance.currentUser!.uid;
    final driverDoc = await FirebaseFirestore.instance
        .collection("users")
        .doc(uid)
        .get();
    final locData = await _locationService.getLocationData();

    await FirebaseFirestore.instance
        .collection("trucks")
        .doc(selectedTruckId)
        .update({
          "driverId": uid,
          "driverName": driverDoc["name"],
          "shiftStarted": true,
          "zone": locData?["zone"],
          "ward": locData?["ward"],
          "latitude": locData?["latitude"],
          "longitude": locData?["longitude"],
          "lastUpdated": FieldValue.serverTimestamp(),
        });

    _locationService.startLiveTracking(selectedTruckId!);
    setState(() {
      shiftStarted = true;
      activeTruckId = selectedTruckId;
    });

    _showDialog(
      title: "Shift Started",
      message:
          "Your shift has started successfully. Live tracking is now active.",
    );
  }

  Future<void> _endShift() async {
    if (activeTruckId == null) return;

    final shouldEnd = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("End Shift"),
        content: const Text("Are you sure you want to end your shift?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("CANCEL"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("END SHIFT"),
          ),
        ],
      ),
    );

    if (shouldEnd != true) return;

    _locationService.stopLiveTracking();
    await FirebaseFirestore.instance
        .collection("trucks")
        .doc(activeTruckId)
        .update({
          "driverId": null,
          "driverName": null,
          "shiftStarted": false,
          "latitude": null,
          "longitude": null,
          "zone": null,
          "ward": null,
          "lastUpdated": FieldValue.serverTimestamp(),
        });

    setState(() {
      shiftStarted = false;
      activeTruckId = null;
      selectedTruckId = null;
    });

    if (_locationData != null) _loadTrucks(_locationData!);

    _showDialog(
      title: "Shift Ended",
      message: "Your shift has ended successfully.",
    );
  }

  void _showDialog({
    required String title,
    required String message,
    bool isError = false,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isError ? "OK" : "CLOSE"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: RefreshIndicator(
        onRefresh: _detectLocationAndTrucks,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              // Header banner
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(16, 40, 16, 24),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.green, Colors.teal],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Hello, $driverName 👋",
                            style: const TextStyle(
                              fontSize: 22,
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            shiftStarted
                                ? "Shift in progress — tracking active"
                                : "Ready to start your shift?",
                            style: const TextStyle(color: Colors.white70),
                          ),
                        ],
                      ),
                    ),
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(
                            Icons.assignment,
                            color: Colors.white,
                          ),
                          tooltip: 'Requests',
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  DriverPickupScreen(truckId: activeTruckId),
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.history, color: Colors.white),
                          tooltip: 'History',
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const DriverPickupHistoryPage(),
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.notifications,
                            color: Colors.white,
                          ),
                          tooltip: 'Notifications',
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const DriverNotifications(),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Stats row
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Row(
                  children: [
                    _statCard(
                      "Completed",
                      "$completed",
                      Icons.check_circle,
                      Colors.green,
                    ),
                    _statCard(
                      "Accepted",
                      "$accepted",
                      Icons.thumb_up,
                      Colors.blue,
                    ),
                    _statCard(
                      "Rejected",
                      "$rejected",
                      Icons.cancel,
                      Colors.red,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // Rank badge
              _rankBadge(),

              const SizedBox(height: 16),

              // Debug panel (optional)
              if (_showDebug) _debugPanel(),

              const SizedBox(height: 16),

              // Map label
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    "My Current Location",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                ),
              ),

              // Map section
              _mapSection(),

              const SizedBox(height: 16),

              // Truck selector (only visible when shift not started)
              if (!shiftStarted) _truckSelector(),

              // Shift controls
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: shiftStarted
                        ? Colors.orange
                        : Colors.green,
                    minimumSize: const Size(double.infinity, 50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: Icon(
                    shiftStarted ? Icons.stop_circle : Icons.play_circle,
                  ),
                  label: Text(
                    shiftStarted ? "End Shift" : "Start Shift",
                    style: const TextStyle(fontSize: 16),
                  ),
                  onPressed: shiftStarted ? _endShift : _startShift,
                ),
              ),

              if (shiftStarted) ...[
                const SizedBox(height: 8),
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  padding: const EdgeInsets.symmetric(
                    vertical: 8,
                    horizontal: 12,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.green[50],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.green),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.location_on, color: Colors.green, size: 18),
                      SizedBox(width: 6),
                      Text(
                        "Live tracking active",
                        style: TextStyle(
                          color: Colors.green,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _debugPanel() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: const Color(0xff1e1e2e),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => setState(() => _showDebug = !_showDebug),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  const Icon(
                    Icons.bug_report,
                    color: Color(0xff89b4fa),
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    "Debug — Location & Trucks",
                    style: TextStyle(
                      color: Color(0xff89b4fa),
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    _showDebug ? Icons.expand_less : Icons.expand_more,
                    color: Colors.white54,
                    size: 18,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _mapSection() {
    if (currentLatLng == null) {
      return Container(
        height: 200,
        margin: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.grey[200],
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 10),
              Text(
                "Detecting location…",
                style: TextStyle(color: Colors.grey, fontSize: 13),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(color: Colors.black26, blurRadius: 8, offset: Offset(0, 4)),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          SizedBox(
            height: 240,
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: currentLatLng!,
                initialZoom: 14,
                minZoom: 3,
                maxZoom: 18,
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.all,
                ),
              ),
              children: [
                TileLayer(
                  urlTemplate: "https://tile.openstreetmap.org/{z}/{x}/{y}.png",
                  userAgentPackageName: "com.example.wastemanagement",
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: currentLatLng!,
                      width: 44,
                      height: 44,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.green,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                          boxShadow: const [
                            BoxShadow(color: Colors.black38, blurRadius: 8),
                          ],
                        ),
                        child: const Icon(
                          Icons.person_pin,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              children: [
                const Icon(Icons.location_on, size: 14, color: Colors.green),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _locationData?["address"] ?? "Location detected",
                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    if (currentLatLng != null) {
                      _mapController.move(currentLatLng!, 14);
                    }
                  },
                  child: const Icon(
                    Icons.my_location,
                    size: 18,
                    color: Colors.green,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _truckSelector() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 5)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Select Your Truck",
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: selectedTruckId,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.local_shipping),
              hintText: _locationData == null
                  ? "Detecting location…"
                  : trucks.isEmpty
                  ? "No trucks available"
                  : "Select a truck",
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              contentPadding: const EdgeInsets.symmetric(
                vertical: 14,
                horizontal: 12,
              ),
            ),
            items: trucks.map((t) {
              final d = t.data() as Map<String, dynamic>;
              return DropdownMenuItem(
                value: t.id,
                child: Text("${d["truckNumber"] ?? t.id}"),
              );
            }).toList(),
            onChanged: (val) => setState(() => selectedTruckId = val),
          ),
        ],
      ),
    );
  }

  Widget _statCard(String title, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        margin: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 6,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 6),
            Text(
              value,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 2),
            Text(
              title,
              style: const TextStyle(fontSize: 11, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _rankBadge() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xffFFD700), Color(0xffFFA500)],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x44FFA500),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(Icons.emoji_events, color: Colors.white, size: 40),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "State Rank",
                style: TextStyle(
                  color: Colors.white70,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                "#$stateRank",
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const Spacer(),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                "$completed Pickups",
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                "$accepted acc / $rejected rej",
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
