import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'dart:async'; // Add this for StreamSubscription

class TruckMonitorPage extends StatefulWidget {
  const TruckMonitorPage({super.key});

  @override
  State<TruckMonitorPage> createState() => _TruckMonitorPageState();
}

// ─── OFFICER NOTIFICATION LISTENER ─────────────────────────────────────────
class _OfficerNotificationListener extends StatelessWidget {
  final Widget child;
  const _OfficerNotificationListener({required this.child});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return child;

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection("officer_notifications")
          .where("officerId", isEqualTo: uid)
          .where("read", isEqualTo: false)
          .orderBy("timestamp", descending: true)
          .limit(5)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
          return Badge(
            label: Text('${snapshot.data!.docs.length}'),
            child: child,
          );
        }
        return child;
      },
    );
  }
}

// ─── OFFICER NOTIFICATIONS PAGE ───────────────────────────────────────────
class OfficerNotificationsPage extends StatelessWidget {
  const OfficerNotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Notifications"),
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
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("All notifications marked as read"),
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
      Navigator.pop(context);
    } else if (type == "bin_cleared" && data["binId"] != null) {
      // Handle bin cleared notification
    }
  }

  Color _getTypeColor(String? type) {
    switch (type) {
      case "pickup_assigned":
        return Colors.green;
      case "bin_cleared":
        return Colors.blue;
      case "bin_full":
        return Colors.red;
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
      case "bin_full":
        return Icons.delete;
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

// ─── MAIN PAGE STATE ─────────────────────────────────────────────────────
class _TruckMonitorPageState extends State<TruckMonitorPage> {
  String? _officerZone;
  String? _selectedTruckId;
  String? _selectedBinId;
  int _unreadCount = 0;

  // Separate lists for trucks and bins
  List<Map<String, dynamic>> _trucks = [];
  List<Map<String, dynamic>> _bins = [];

  // Stream subscriptions
  StreamSubscription? _truckSubscription;
  StreamSubscription? _binSubscription;

  @override
  void initState() {
    super.initState();
    _loadOfficerZone();
    _listenToUnreadNotifications();
  }

  @override
  void dispose() {
    _truckSubscription?.cancel();
    _binSubscription?.cancel();
    super.dispose();
  }

  Future<void> _loadOfficerZone() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final doc = await FirebaseFirestore.instance
        .collection("users")
        .doc(uid)
        .get();

    if (doc.exists && mounted) {
      final zone = (doc["area"] ?? "").toString().trim().toLowerCase();

      setState(() {
        _officerZone = zone;
      });

      _subscribeToData(zone);
    }
  }

  void _subscribeToData(String? zone) {
    // Subscribe to trucks
    Query truckQuery = FirebaseFirestore.instance
        .collection("trucks")
        .where("shiftStarted", isEqualTo: true);

    _truckSubscription = truckQuery.snapshots().listen((snapshot) {
      if (mounted) {
        setState(() {
          _trucks = snapshot.docs
              .map((doc) {
                final data = doc.data() as Map<String, dynamic>;

                final truckZone = (data["zone"] ?? "")
                    .toString()
                    .trim()
                    .toLowerCase();

                if (_officerZone != null && truckZone != _officerZone) {
                  return null;
                }

                return {'id': doc.id, ...data};
              })
              .whereType<Map<String, dynamic>>() // remove nulls
              .toList();
        });
      }
    });
    // Subscribe to bins in the same zone
    Query binQuery = FirebaseFirestore.instance.collection("bins");
    print("Officer area: $zone");

    _binSubscription = binQuery.snapshots().listen((snapshot) {
      if (mounted) {
        setState(() {
          _bins = snapshot.docs
              .map((doc) {
                final data = doc.data() as Map<String, dynamic>;

                final binZone = (data["ward"] ?? "")
                    .toString()
                    .trim()
                    .toLowerCase();

                // Filter zone here (case-insensitive)
                if (_officerZone != null &&
                    binZone != _officerZone!.toLowerCase()) {
                  return null;
                }

                int maxFill = 0;
                final subBins = data["subBins"] as Map<String, dynamic>? ?? {};

                subBins.forEach((key, value) {
                  final level = (value["level"] as num?)?.toInt() ?? 0;
                  if (level > maxFill) maxFill = level;
                });

                return {
                  'id': doc.id,
                  'binId': data["binId"] ?? doc.id,
                  'latitude': data["latitude"],
                  'longitude': data["longitude"],
                  'address': data["address"] ?? "",
                  'ward': data["ward"] ?? "",
                  'zone': data["zone"] ?? "",
                  'maxFill': maxFill,
                  'subBins': subBins,
                };
              })
              .whereType<Map<String, dynamic>>() // remove nulls
              .toList();
        });
      }
    });
  }

  Widget _legendItem(IconData icon, Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            color: color, // This expects Color, not String
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon, // This expects IconData, not MaterialColor
            color: Colors.white,
            size: 12,
          ),
        ),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 11)),
      ],
    );
  }

  void _listenToUnreadNotifications() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    FirebaseFirestore.instance
        .collection("officer_notifications")
        .where("officerId", isEqualTo: uid)
        .where("read", isEqualTo: false)
        .snapshots()
        .listen((snapshot) {
          if (mounted) {
            setState(() {
              _unreadCount = snapshot.docs.length;
            });
          }
        });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Truck Monitor"),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        actions: [
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.notifications),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const OfficerNotificationsPage(),
                    ),
                  );
                },
              ),
              if (_unreadCount > 0)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 16,
                      minHeight: 16,
                    ),
                    child: Text(
                      _unreadCount > 9 ? '9+' : '$_unreadCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Zone info bar
          if (_officerZone != null)
            Container(
              color: Colors.green.shade50,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(
                children: [
                  const Icon(Icons.grid_view, size: 14, color: Colors.green),
                  const SizedBox(width: 6),
                  Text(
                    "Showing zone: $_officerZone",
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.green.shade800,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    "${_trucks.length} trucks · ${_bins.length} bins",
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.green.shade800,
                    ),
                  ),
                ],
              ),
            ),

          // Legend
          // ── Legend
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              children: [
                _legendItem(Icons.local_shipping, Colors.green, "On pickup"),
                const SizedBox(width: 16),
                _legendItem(Icons.local_shipping, Colors.blue, "Idle"),
                const SizedBox(width: 16),
                _legendItem(Icons.delete_outline, Colors.red, "Bin full"),
                const SizedBox(width: 16),
                _legendItem(Icons.delete_outline, Colors.teal, "Bin OK"),
              ],
            ),
          ),

          // Map
          Expanded(
            flex: 2,
            child: FlutterMap(
              options: MapOptions(
                initialCenter: const LatLng(11.0168, 76.9558),
                initialZoom: 13,
                onTap: (_, __) {
                  setState(() {
                    _selectedTruckId = null;
                    _selectedBinId = null;
                  });
                },
              ),
              children: [
                TileLayer(
                  urlTemplate: "https://tile.openstreetmap.org/{z}/{x}/{y}.png",
                  userAgentPackageName: "com.example.trashtracker",
                ),

                // Bin markers
                MarkerLayer(
                  markers: _bins
                      .map((bin) {
                        final lat = bin["latitude"] as double?;
                        final lng = bin["longitude"] as double?;
                        if (lat == null || lng == null) return null;

                        final isFull = bin["maxFill"] >= 90;
                        final isSelected = bin['id'] == _selectedBinId;

                        return Marker(
                          width: isSelected ? 44 : 36,
                          height: isSelected ? 44 : 36,
                          point: LatLng(lat, lng),
                          child: GestureDetector(
                            onTap: () {
                              setState(() {
                                _selectedBinId = bin['id'];
                                _selectedTruckId = null;
                              });
                              _showBinInfo(context, bin);
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                color: isFull ? Colors.red : Colors.teal,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isSelected
                                      ? Colors.orange
                                      : Colors.white,
                                  width: isSelected ? 3 : 2,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: (isFull ? Colors.red : Colors.teal)
                                        .withOpacity(0.5),
                                    blurRadius: 8,
                                  ),
                                ],
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.delete_outline,
                                    color: Colors.white,
                                    size: isSelected ? 18 : 14,
                                  ),
                                  Text(
                                    "${bin["maxFill"]}%",
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 8,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      })
                      .whereType<Marker>()
                      .toList(),
                ),

                // Truck markers
                MarkerLayer(
                  markers: _trucks
                      .map((truck) {
                        final lat = truck["latitude"] as double?;
                        final lng = truck["longitude"] as double?;
                        if (lat == null || lng == null) return null;

                        final isOnPickup = truck["currentTaskId"] != null;
                        final isSelected = truck['id'] == _selectedTruckId;

                        return Marker(
                          width: isSelected ? 52 : 42,
                          height: isSelected ? 52 : 42,
                          point: LatLng(lat, lng),
                          child: GestureDetector(
                            onTap: () {
                              setState(() {
                                _selectedTruckId = truck['id'];
                                _selectedBinId = null;
                              });
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                color: isOnPickup ? Colors.green : Colors.blue,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isSelected
                                      ? Colors.orange
                                      : Colors.white,
                                  width: isSelected ? 3 : 2,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color:
                                        (isOnPickup
                                                ? Colors.green
                                                : Colors.blue)
                                            .withOpacity(0.5),
                                    blurRadius: 8,
                                  ),
                                ],
                              ),
                              child: Icon(
                                Icons.local_shipping,
                                color: Colors.white,
                                size: isSelected ? 26 : 22,
                              ),
                            ),
                          ),
                        );
                      })
                      .whereType<Marker>()
                      .toList(),
                ),
              ],
            ),
          ),

          // Selected item detail strip
          if (_selectedTruckId != null)
            _buildSelectedTruckDetail()
          else if (_selectedBinId != null)
            _buildSelectedBinDetail(),

          // Data table
          Expanded(
            flex: 1,
            child: _trucks.isEmpty && _bins.isEmpty
                ? const Center(
                    child: Text(
                      "No active trucks or bins in your zone",
                      style: TextStyle(color: Colors.grey),
                    ),
                  )
                : DefaultTabController(
                    length: 2,
                    child: Column(
                      children: [
                        const TabBar(
                          tabs: [
                            Tab(text: "TRUCKS"),
                            Tab(text: "BINS"),
                          ],
                          labelColor: Colors.green,
                          unselectedLabelColor: Colors.grey,
                          indicatorColor: Colors.green,
                        ),
                        Expanded(
                          child: TabBarView(
                            children: [
                              // Trucks table
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: SingleChildScrollView(
                                  child: DataTable(
                                    headingRowColor: WidgetStateProperty.all(
                                      Colors.grey.shade100,
                                    ),
                                    columns: const [
                                      DataColumn(label: Text("Truck")),
                                      DataColumn(label: Text("Driver")),
                                      DataColumn(label: Text("Zone")),
                                      DataColumn(label: Text("Ward")),
                                      DataColumn(label: Text("Status")),
                                    ],
                                    rows: _trucks.map((truck) {
                                      final isOnPickup =
                                          truck["currentTaskId"] != null;
                                      final isSelected =
                                          truck['id'] == _selectedTruckId;

                                      return DataRow(
                                        color: WidgetStateProperty.resolveWith((
                                          states,
                                        ) {
                                          if (isSelected)
                                            return Colors.orange.shade50;
                                          if (isOnPickup)
                                            return Colors.green.shade50;
                                          return null;
                                        }),
                                        onSelectChanged: (_) {
                                          setState(() {
                                            _selectedTruckId = truck['id'];
                                            _selectedBinId = null;
                                          });
                                        },
                                        cells: [
                                          DataCell(
                                            Text(truck["truckNumber"] ?? "–"),
                                          ),
                                          DataCell(
                                            Text(truck["driverName"] ?? "–"),
                                          ),
                                          DataCell(Text(truck["zone"] ?? "–")),
                                          DataCell(Text(truck["ward"] ?? "–")),
                                          DataCell(
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 3,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: isOnPickup
                                                    ? Colors.green.withOpacity(
                                                        0.1,
                                                      )
                                                    : Colors.blue.withOpacity(
                                                        0.1,
                                                      ),
                                                borderRadius:
                                                    BorderRadius.circular(20),
                                              ),
                                              child: Text(
                                                isOnPickup
                                                    ? "On Pickup"
                                                    : "Idle",
                                                style: TextStyle(
                                                  color: isOnPickup
                                                      ? Colors.green
                                                      : Colors.blue,
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      );
                                    }).toList(),
                                  ),
                                ),
                              ),

                              // Bins table
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: SingleChildScrollView(
                                  child: DataTable(
                                    headingRowColor: WidgetStateProperty.all(
                                      Colors.grey.shade100,
                                    ),
                                    columns: const [
                                      DataColumn(label: Text("Bin ID")),
                                      DataColumn(label: Text("Zone")),
                                      DataColumn(label: Text("Ward")),
                                      DataColumn(label: Text("Fill Level")),
                                      DataColumn(label: Text("Status")),
                                    ],
                                    rows: _bins.map((bin) {
                                      final isFull = bin["maxFill"] >= 90;
                                      final isSelected =
                                          bin['id'] == _selectedBinId;

                                      return DataRow(
                                        color: WidgetStateProperty.resolveWith((
                                          states,
                                        ) {
                                          if (isSelected)
                                            return Colors.orange.shade50;
                                          if (isFull) return Colors.red.shade50;
                                          return null;
                                        }),
                                        onSelectChanged: (_) {
                                          setState(() {
                                            _selectedBinId = bin['id'];
                                            _selectedTruckId = null;
                                          });
                                        },
                                        cells: [
                                          DataCell(Text(bin["binId"] ?? "–")),
                                          DataCell(Text(bin["zone"] ?? "–")),
                                          DataCell(Text(bin["ward"] ?? "–")),
                                          DataCell(Text("${bin["maxFill"]}%")),
                                          DataCell(
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 3,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: isFull
                                                    ? Colors.red.withOpacity(
                                                        0.1,
                                                      )
                                                    : Colors.teal.withOpacity(
                                                        0.1,
                                                      ),
                                                borderRadius:
                                                    BorderRadius.circular(20),
                                              ),
                                              child: Text(
                                                isFull ? "Full" : "OK",
                                                style: TextStyle(
                                                  color: isFull
                                                      ? Colors.red
                                                      : Colors.teal,
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      );
                                    }).toList(),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectedTruckDetail() {
    final truck = _trucks.firstWhere(
      (t) => t['id'] == _selectedTruckId,
      orElse: () => _trucks.isNotEmpty ? _trucks.first : {},
    );

    if (truck.isEmpty) return const SizedBox();

    final isOnPickup = truck["currentTaskId"] != null;

    return Container(
      color: Colors.orange.shade50,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Icon(
            Icons.local_shipping,
            color: isOnPickup ? Colors.green : Colors.blue,
          ),
          const SizedBox(width: 10),
          Text(
            "${truck["truckNumber"] ?? "–"}  ·  ${truck["driverName"] ?? "–"}",
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(width: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: isOnPickup ? Colors.green : Colors.blue,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              isOnPickup ? "On Active Pickup" : "Idle",
              style: const TextStyle(color: Colors.white, fontSize: 12),
            ),
          ),
          if (isOnPickup) ...[
            const SizedBox(width: 12),
            _ActivePickupChip(taskId: truck["currentTaskId"]),
          ],
          const Spacer(),
          IconButton(
            icon: const Icon(Icons.close, size: 18),
            onPressed: () => setState(() => _selectedTruckId = null),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectedBinDetail() {
    final bin = _bins.firstWhere(
      (b) => b['id'] == _selectedBinId,
      orElse: () => _bins.isNotEmpty ? _bins.first : {},
    );

    if (bin.isEmpty) return const SizedBox();

    final isFull = bin["maxFill"] >= 90;

    return Container(
      color: Colors.orange.shade50,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Icon(Icons.delete_outline, color: isFull ? Colors.red : Colors.teal),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  "Bin: ${bin["binId"]}",
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  bin["address"] ?? "",
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: isFull ? Colors.red : Colors.teal,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              "${bin["maxFill"]}% Full",
              style: const TextStyle(color: Colors.white, fontSize: 12),
            ),
          ),
          const Spacer(),
          IconButton(
            icon: const Icon(Icons.close, size: 18),
            onPressed: () => setState(() => _selectedBinId = null),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }

  void _showBinInfo(BuildContext context, Map<String, dynamic> bin) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text("🗑️ Bin: ${bin["binId"]}"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _infoRow("Address", bin["address"]),
            _infoRow("Ward", bin["ward"]),
            _infoRow("Zone", bin["zone"]),
            _infoRow("Fill Level", "${bin["maxFill"]}%"),
            const Divider(),
            const Text(
              "Sub-bin Levels:",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            ...(bin["subBins"] as Map<String, dynamic>).entries.map(
              (entry) => _infoRow(
                entry.key,
                "${entry.value["level"]}% (${entry.value["status"]})",
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Close"),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 80,
          child: Text(
            "$label:",
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        Expanded(child: Text(value)),
      ],
    ),
  );
}

/// Fetches and shows bin ID for the active pickup task
class _ActivePickupChip extends StatelessWidget {
  final String? taskId;
  const _ActivePickupChip({required this.taskId});

  @override
  Widget build(BuildContext context) {
    if (taskId == null) return const SizedBox();

    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance
          .collection("pickup_tasks")
          .doc(taskId)
          .get(),
      builder: (context, snap) {
        if (!snap.hasData) return const SizedBox();

        final d = snap.data!.data() as Map<String, dynamic>? ?? {};
        final binLocation = d["ward"] as Map<String, dynamic>?;

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.delete_outline, size: 14, color: Colors.grey),
            const SizedBox(width: 4),
            Text(
              "Bin: ${d["binId"] ?? "–"}",
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            if (binLocation != null) ...[
              const SizedBox(width: 8),
              const Icon(Icons.location_on, size: 14, color: Colors.grey),
              const SizedBox(width: 4),
              Text(
                binLocation["ward"] ?? "",
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ],
        );
      },
    );
  }
}
