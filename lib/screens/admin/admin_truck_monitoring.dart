import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

class AdminTruckMonitoring extends StatefulWidget {
  const AdminTruckMonitoring({super.key});

  @override
  State<AdminTruckMonitoring> createState() => _AdminTruckMonitoringState();
}

class _AdminTruckMonitoringState extends State<AdminTruckMonitoring> {
  final MapController _mapController = MapController();

  // ── Data
  List<_TruckMarker> _trucks = [];
  List<_BinMarker> _bins = [];

  // ── Filter
  String? _selectedZone;
  List<String> _zones = [];

  // ── Streams
  StreamSubscription? _truckSub;
  StreamSubscription? _binSub;

  // ── Side panel
  String? _selectedTruckId;

  @override
  void initState() {
    super.initState();
    _subscribeData();
    _loadZones();
  }

  @override
  void dispose() {
    _truckSub?.cancel();
    _binSub?.cancel();
    super.dispose();
  }

  // ─────────────────────────────────────────────
  //  DATA
  // ─────────────────────────────────────────────

  Future<void> _loadZones() async {
    final snap = await FirebaseFirestore.instance
        .collection("trucks")
        .where("shiftStarted", isEqualTo: true)
        .get();
    final zones =
        snap.docs
            .map((d) => (d.data()["zone"] ?? "").toString())
            .where((z) => z.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
    if (mounted) setState(() => _zones = zones);
  }

  // In admin_truck_monitoring_page.dart, update the _subscribeData method:

  void _subscribeData() {
    // ── Trucks - only show active shifts
    Query truckQuery = FirebaseFirestore.instance
        .collection("trucks")
        .where("shiftStarted", isEqualTo: true);

    if (_selectedZone != null && _selectedZone!.isNotEmpty) {
      truckQuery = truckQuery.where("zone", isEqualTo: _selectedZone);
    }

    _truckSub = truckQuery.snapshots().listen((snap) {
      final list = <_TruckMarker>[];
      for (final doc in snap.docs) {
        final d = doc.data() as Map<String, dynamic>;
        final lat = (d["latitude"] as num?)?.toDouble();
        final lng = (d["longitude"] as num?)?.toDouble();
        final currentRequestId = d["currentRequestId"] as String?;

        if (lat == null || lng == null) continue;

        list.add(
          _TruckMarker(
            id: doc.id,
            truckNumber: d["truckNumber"] ?? "",
            driverName: d["driverName"] ?? "–",
            zone: d["zone"] ?? "–",
            ward: d["ward"] ?? "–",
            position: LatLng(lat, lng),
            isOnPickup: currentRequestId != null,
            currentRequestId: currentRequestId,
          ),
        );
      }
      if (mounted) setState(() => _trucks = list);
    });

    // ── Bins - include pickup_requested status
    Query binQuery = FirebaseFirestore.instance.collection("bins");
    if (_selectedZone != null && _selectedZone!.isNotEmpty) {
      binQuery = binQuery.where("zone", isEqualTo: _selectedZone);
    }

    _binSub = binQuery.snapshots().listen((snap) {
      final list = <_BinMarker>[];
      for (final doc in snap.docs) {
        final d = doc.data() as Map<String, dynamic>;
        final lat = (d["latitude"] as num?)?.toDouble();
        final lng = (d["longitude"] as num?)?.toDouble();
        if (lat == null || lng == null) continue;

        // Calculate max fill level from subBins
        final subBins = d["subBins"] as Map<String, dynamic>? ?? {};
        int maxFill = 0;
        subBins.forEach((key, value) {
          final level = (value["level"] as num?)?.toInt() ?? 0;
          if (level > maxFill) maxFill = level;
        });

        String status = d["status"] ?? "active";
        if (d["pickupRequested"] == true) {
          status = "pickup_requested";
        } else if (maxFill >= 90) {
          status = "full";
        }

        list.add(
          _BinMarker(
            binId: d["binId"] ?? doc.id,
            ward: d["ward"] ?? "–",
            zone: d["zone"] ?? "–",
            address: d["address"] ?? "",
            status: status,
            maxFill: maxFill,
            position: LatLng(lat, lng),
            pickupRequested: d["pickupRequested"] ?? false,
          ),
        );
      }
      if (mounted) setState(() => _bins = list);
    });
  }

  void _applyZoneFilter(String? zone) {
    _truckSub?.cancel();
    _binSub?.cancel();
    setState(() => _selectedZone = zone);
    _subscribeData();
  }

  // ─────────────────────────────────────────────
  //  BUILD
  // ─────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // ── Toolbar
        Container(
          color: Colors.grey.shade100,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              const Text(
                "Live Map",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
              const SizedBox(width: 16),

              // Zone filter
              DropdownButton<String?>(
                value: _selectedZone,
                hint: const Text("All Zones"),
                underline: const SizedBox(),
                isDense: true,
                items: [
                  const DropdownMenuItem(value: null, child: Text("All Zones")),
                  ..._zones.map(
                    (z) => DropdownMenuItem(value: z, child: Text(z)),
                  ),
                ],
                onChanged: _applyZoneFilter,
              ),

              const Spacer(),

              // Legend
              _legendDot(Colors.blue, "Idle truck"),
              const SizedBox(width: 12),
              _legendDot(Colors.green, "On pickup"),
              const SizedBox(width: 12),
              _legendDot(Colors.red, "Bin full"),
              const SizedBox(width: 12),
              _legendDot(Colors.teal, "Bin OK"),
            ],
          ),
        ),

        // ── Map + side panel
        Expanded(
          child: Row(
            children: [
              // ── MAP
              Expanded(
                child: FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: const LatLng(11.0168, 76.9558), // Coimbatore
                    initialZoom: 13,
                  ),
                  children: [
                    // OSM tile layer — free, no API key
                    TileLayer(
                      urlTemplate:
                          "https://tile.openstreetmap.org/{z}/{x}/{y}.png",
                      userAgentPackageName: "com.example.wastemanagement",
                    ),

                    // ── Bin markers
                    MarkerLayer(
                      markers: _bins.map((bin) {
                        final isFull = bin.maxFill >= 90;
                        return Marker(
                          point: bin.position,
                          width: 40,
                          height: 40,
                          child: GestureDetector(
                            onTap: () => _showBinInfo(bin),
                            child: _buildBinIcon(bin.maxFill, bin.status),
                          ),
                        );
                      }).toList(),
                    ),

                    // ── Truck markers
                    MarkerLayer(
                      markers: _trucks.map((truck) {
                        return Marker(
                          point: truck.position,
                          width: 50,
                          height: 50,
                          child: GestureDetector(
                            onTap: () =>
                                setState(() => _selectedTruckId = truck.id),
                            child: _buildTruckIcon(truck.isOnPickup),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),

              // ── SIDE PANEL
              if (_selectedTruckId != null)
                _TruckDetailPanel(
                  truck: _trucks.firstWhere(
                    (t) => t.id == _selectedTruckId,
                    orElse: () => _trucks.first,
                  ),
                  onClose: () => setState(() => _selectedTruckId = null),
                ),
            ],
          ),
        ),

        // ── Bottom status bar
        _BottomStatusBar(trucks: _trucks, bins: _bins),
      ],
    );
  }

  // ─────────────────────────────────────────────
  //  MARKER WIDGETS
  // ─────────────────────────────────────────────

  Widget _buildTruckIcon(bool isOnPickup) {
    return Container(
      decoration: BoxDecoration(
        color: isOnPickup ? Colors.green : Colors.blue,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2.5),
        boxShadow: [
          BoxShadow(
            color: (isOnPickup ? Colors.green : Colors.blue).withOpacity(0.4),
            blurRadius: 8,
          ),
        ],
      ),
      child: Icon(
        Icons.local_shipping,
        color: Colors.white,
        size: isOnPickup ? 22 : 20,
      ),
    );
  }

  Widget _buildBinIcon(int fillPct, String status) {
    Color color;
    IconData icon;
    if (fillPct >= 90 || status == "pickup_requested") {
      color = Colors.red;
      icon = Icons.delete;
    } else if (fillPct >= 70) {
      color = Colors.orange;
      icon = Icons.delete_outline;
    } else {
      color = Colors.teal;
      icon = Icons.delete_outline;
    }

    return Container(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [BoxShadow(color: color.withOpacity(0.4), blurRadius: 6)],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: Colors.white, size: 16),
          Text(
            "$fillPct%",
            style: const TextStyle(
              color: Colors.white,
              fontSize: 8,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  void _showBinInfo(_BinMarker bin) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text("🗑️ Bin: ${bin.binId}"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _infoRow("Address", bin.address),
            _infoRow("Ward", bin.ward),
            _infoRow("Zone", bin.zone),
            _infoRow("Status", bin.status),
            _infoRow("Max Fill", "${bin.maxFill}%"),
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
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      children: [
        Text("$label: ", style: const TextStyle(fontWeight: FontWeight.bold)),
        Expanded(child: Text(value)),
      ],
    ),
  );

  Widget _legendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────
//  TRUCK DETAIL SIDE PANEL
// ─────────────────────────────────────────────────────────────────
class _TruckDetailPanel extends StatelessWidget {
  final _TruckMarker truck;
  final VoidCallback onClose;
  const _TruckDetailPanel({required this.truck, required this.onClose});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 240,
      color: Colors.grey.shade50,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // header
          Container(
            color: truck.isOnPickup ? Colors.green : Colors.blue,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                const Icon(Icons.local_shipping, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    truck.truckNumber,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white, size: 18),
                  onPressed: onClose,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _row(Icons.person, "Driver", truck.driverName),
                _row(Icons.grid_view, "Zone", truck.zone),
                _row(Icons.location_city, "Ward", truck.ward),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: truck.isOnPickup
                        ? Colors.green.withOpacity(0.1)
                        : Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        truck.isOnPickup
                            ? Icons.check_circle
                            : Icons.directions_car,
                        color: truck.isOnPickup ? Colors.green : Colors.blue,
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        truck.isOnPickup
                            ? "On Active Pickup"
                            : "Idle / Patrolling",
                        style: TextStyle(
                          color: truck.isOnPickup ? Colors.green : Colors.blue,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),

                // If on pickup show request details
                if (truck.isOnPickup) ...[
                  const SizedBox(height: 14),
                  const Text(
                    "Active Request",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  const SizedBox(height: 6),
                  _ActiveRequestInfo(truckId: truck.id),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 15, color: Colors.grey),
          const SizedBox(width: 6),
          Text(
            "$label: ",
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 12),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActiveRequestInfo extends StatelessWidget {
  final String truckId;
  const _ActiveRequestInfo({required this.truckId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection("trucks")
          .doc(truckId)
          .snapshots(),
      builder: (context, truckSnap) {
        if (!truckSnap.hasData) return const SizedBox();
        final requestId = truckSnap.data!["currentRequestId"];
        if (requestId == null) return const SizedBox();

        return FutureBuilder<DocumentSnapshot>(
          future: FirebaseFirestore.instance
              .collection("pickup_requests")
              .doc(requestId)
              .get(),
          builder: (context, reqSnap) {
            if (!reqSnap.hasData || !reqSnap.data!.exists)
              return const SizedBox();
            final d = reqSnap.data!.data() as Map<String, dynamic>;

            // Calculate ETA or show distance if available
            final destinationLat = d["latitude"] as double?;
            final destinationLng = d["longitude"] as double?;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _kv("Bin", d["binId"] ?? ""),
                _kv("Ward", d["ward"] ?? ""),
                _kv("Category", d["category"] ?? ""),
                if (d["fillLevel"] != null)
                  _kv("Fill Level", "${d["fillLevel"]}%"),
                const SizedBox(height: 8),
                // Optional: Show navigation button
                if (destinationLat != null && destinationLng != null)
                  ElevatedButton.icon(
                    onPressed: () {
                      // Open navigation
                      _navigateToBin(destinationLat, destinationLng);
                    },
                    icon: const Icon(Icons.navigation, size: 14),
                    label: const Text("Navigate to Bin"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 30),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _navigateToBin(double lat, double lng) async {
    final url =
        "https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=driving";
    if (await canLaunchUrl(Uri.parse(url))) {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    }
  }

  Widget _kv(String k, String v) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: RichText(
      text: TextSpan(
        style: const TextStyle(fontSize: 12, color: Colors.black87),
        children: [
          TextSpan(
            text: "$k: ",
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          TextSpan(text: v),
        ],
      ),
    ),
  );
}

// ─────────────────────────────────────────────────────────────────
//  BOTTOM STATUS BAR
// ─────────────────────────────────────────────────────────────────
class _BottomStatusBar extends StatelessWidget {
  final List<_TruckMarker> trucks;
  final List<_BinMarker> bins;
  const _BottomStatusBar({required this.trucks, required this.bins});

  @override
  Widget build(BuildContext context) {
    final activeTrucks = trucks.where((t) => t.isOnPickup).length;
    final idleTrucks = trucks.length - activeTrucks;
    final fullBins = bins.where((b) => b.maxFill >= 90).length;
    final okBins = bins.length - fullBins;

    return Container(
      color: Colors.grey.shade100,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Row(
        children: [
          _stat(Icons.local_shipping, "${trucks.length} Trucks", Colors.blue),
          const SizedBox(width: 20),
          _stat(Icons.check_circle, "$activeTrucks On Pickup", Colors.green),
          const SizedBox(width: 20),
          _stat(Icons.directions_car, "$idleTrucks Idle", Colors.grey),
          const VerticalDivider(width: 30),
          _stat(Icons.delete, "${bins.length} Bins", Colors.teal),
          const SizedBox(width: 20),
          _stat(Icons.warning, "$fullBins Full", Colors.red),
          const SizedBox(width: 20),
          _stat(Icons.check, "$okBins OK", Colors.teal),
        ],
      ),
    );
  }

  Widget _stat(IconData icon, String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────
//  DATA MODELS
// ─────────────────────────────────────────────────────────────────
class _TruckMarker {
  final String id, truckNumber, driverName, zone, ward;
  final LatLng position;
  final bool isOnPickup;
  final String? currentRequestId; // Add this field

  _TruckMarker({
    required this.id,
    required this.truckNumber,
    required this.driverName,
    required this.zone,
    required this.ward,
    required this.position,
    required this.isOnPickup,
    this.currentRequestId, // Make it optional with default null
  });
}

class _BinMarker {
  final String binId, ward, zone, address, status;
  final int maxFill;
  final LatLng position;
  final bool pickupRequested; // Add this field

  _BinMarker({
    required this.binId,
    required this.ward,
    required this.zone,
    required this.address,
    required this.status,
    required this.maxFill,
    required this.position,
    this.pickupRequested = false, // Default to false
  });
}
