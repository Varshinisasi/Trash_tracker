import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class BinMonitoringPage extends StatefulWidget {
  const BinMonitoringPage({super.key});

  @override
  State<BinMonitoringPage> createState() => _BinMonitoringPageState();
}

class _BinMonitoringPageState extends State<BinMonitoringPage> {
  String? _officerArea; // your schema uses "area", not "ward"
  bool _showFullOnly = false;
  bool _areaLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadOfficerArea();
  }

  Future<void> _loadOfficerArea() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (mounted) setState(() => _areaLoaded = true);
      return;
    }

    final doc = await FirebaseFirestore.instance
        .collection("users")
        .doc(user.uid)
        .get();

    if (mounted) {
      // Your schema has "area" (e.g. "Ward 66"), fall back to "ward" if ever added
      final area = (doc["area"] ?? doc["ward"])?.toString().trim();
      setState(() {
        _officerArea = area;
        _areaLoaded = true;
      });

      debugPrint("[BinMonitor] uid        = ${user.uid}");
      debugPrint("[BinMonitor] area field = $_officerArea");
      debugPrint("[BinMonitor] full doc   = ${doc.data()}");
    }
  }

  // ── Original helpers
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

  /// Reads fill level from your actual schema:
  /// bins.subBins.organic.level / .recyclable.level / .nonrecyclable.level
  /// Falls back to top-level "level" field if subBins not present.
  int _maxFill(Map<String, dynamic> data) {
    // ── New schema: subBins map
    final subBins = data["subBins"] as Map<String, dynamic>?;
    if (subBins != null && subBins.isNotEmpty) {
      int max = 0;
      for (final sub in subBins.values) {
        final lvl =
            ((sub as Map<String, dynamic>)["level"] as num?)?.toInt() ?? 0;
        if (lvl > max) max = lvl;
      }
      return max;
    }

    // ── Legacy schema: fillLevels map
    final fillLevels = data["fillLevels"] as Map<String, dynamic>?;
    if (fillLevels != null && fillLevels.isNotEmpty) {
      return fillLevels.values
          .map((v) => (v as num).toInt())
          .fold(0, (a, b) => a > b ? a : b);
    }

    // ── Oldest schema: single "level" field
    return (data["level"] as num?)?.toInt() ?? 0;
  }

  @override
  Widget build(BuildContext context) {
    if (!_areaLoaded) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_officerArea == null || _officerArea!.isEmpty) {
      return _noAreaState();
    }

    return Column(
      children: [
        // ── Filter bar
        Container(
          color: Colors.grey.shade50,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              const Icon(Icons.location_city, size: 14, color: Colors.grey),
              const SizedBox(width: 6),
              Text(
                "Area: $_officerArea",
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
              const Spacer(),
              const Text("Full only", style: TextStyle(fontSize: 12)),
              const SizedBox(width: 4),
              Switch(
                value: _showFullOnly,
                activeColor: Colors.red,
                onChanged: (v) => setState(() => _showFullOnly = v),
              ),
            ],
          ),
        ),

        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection("bins")
                .where("ward", isEqualTo: _officerArea)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return _errorWidget(snapshot.error.toString());
              }

              var bins = snapshot.data?.docs ?? [];

              if (bins.isEmpty) {
                return _noBinsState();
              }

              // Apply full-only filter
              if (_showFullOnly) {
                bins = bins.where((doc) {
                  final d = doc.data() as Map<String, dynamic>;
                  return _maxFill(d) >= 90;
                }).toList();

                if (bins.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.check_circle,
                          size: 64,
                          color: Colors.green,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          "All bins in $_officerArea are OK 🎉",
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  );
                }
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: bins.length,
                itemBuilder: (context, index) {
                  final data = bins[index].data() as Map<String, dynamic>;
                  final maxFill = _maxFill(data);
                  final statusColor = getStatusColor(maxFill);

                  return Card(
                    margin: const EdgeInsets.only(bottom: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: maxFill >= 90 ? 4 : 1,
                    child: Container(
                      decoration: maxFill >= 90
                          ? BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.red, width: 1.5),
                            )
                          : null,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Header row
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  "Bin ${data["binId"] ?? ""}",
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                _statusChip(data["status"] ?? "active"),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              data["address"] ?? "",
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 13,
                              ),
                            ),

                            const SizedBox(height: 12),

                            // Overall progress bar (original)
                            LinearProgressIndicator(
                              value: maxFill / 100,
                              minHeight: 8,
                              backgroundColor: Colors.grey.shade200,
                              valueColor: AlwaysStoppedAnimation(statusColor),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text("$maxFill% full"),
                                Text(
                                  getStatusText(maxFill),
                                  style: TextStyle(
                                    color: statusColor,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),

                            // Per-sub-bin breakdown
                            if (data["subBins"] != null) ...[
                              const SizedBox(height: 14),
                              Text(
                                "Sub-bin Breakdown",
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                              const SizedBox(height: 8),
                              ..._subBinBars(
                                data["subBins"] as Map<String, dynamic>,
                              ),
                            ],

                            // Full alert banner
                            if (maxFill >= 90) ...[
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.red.shade50,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: Colors.red.shade200,
                                  ),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.warning_rounded,
                                      color: Colors.red,
                                      size: 14,
                                    ),
                                    SizedBox(width: 6),
                                    Text(
                                      "Pickup request raised",
                                      style: TextStyle(
                                        color: Colors.red,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  List<Widget> _subBinBars(Map<String, dynamic> subBins) {
    final colorMap = {
      "organic": Colors.brown,
      "recyclable": Colors.blue,
      "nonrecyclable": Colors.orange.shade700,
    };

    return subBins.entries.map((entry) {
      final subData = entry.value as Map<String, dynamic>? ?? {};
      final level = (subData["level"] as num?)?.toInt() ?? 0;
      final color = colorMap[entry.key.toLowerCase()] ?? Colors.grey;
      final label = entry.key[0].toUpperCase() + entry.key.substring(1);

      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Label + Percentage Row
            Row(
              children: [
                SizedBox(
                  width: 90, // fixed width for label
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Stack(
                    children: [
                      // Background bar
                      Container(
                        height: 6,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade200,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      // Filled bar
                      FractionallySizedBox(
                        widthFactor: level / 100,
                        child: Container(
                          height: 6,
                          decoration: BoxDecoration(
                            color: level >= 90
                                ? Colors.red
                                : level >= 70
                                ? Colors.orange
                                : color,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 30,
                  child: Text(
                    "$level%",
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: level >= 90
                          ? FontWeight.bold
                          : FontWeight.w500,
                      color: level >= 90 ? Colors.red : Colors.black87,
                    ),
                    textAlign: TextAlign.right,
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }).toList();
  }

  Widget _statusChip(String status) {
    final colorMap = {
      "active": Colors.green,
      "Full": Colors.red,
      "Filling": Colors.orange,
      "pickup_requested": Colors.orange,
      "accepted": Colors.blue,
      "Empty": Colors.green,
    };

    final color = colorMap[status] ?? Colors.grey;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.7), width: 1.2),
      ),
      child: Text(
        status.replaceAll("_", " ").toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.3,
        ),
      ),
    );
  }

  Widget _noAreaState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.location_city, size: 64, color: Colors.orange.shade200),
            const SizedBox(height: 16),
            const Text(
              "No area assigned",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              "Your user document does not have an 'area' field.\n"
              "The admin needs to set it in Firestore → users → your doc.",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade500),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              icon: const Icon(Icons.refresh),
              label: const Text("Retry"),
              onPressed: () {
                setState(() => _areaLoaded = false);
                _loadOfficerArea();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _noBinsState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.delete_outline, size: 64, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            const Text(
              "No bins found",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              "No bins with area = \"$_officerArea\".\n\n"
              "Check that the bin's 'area' field matches exactly.",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade500),
            ),
          ],
        ),
      ),
    );
  }

  Widget _errorWidget(String detail) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 12),
            const Text(
              "Firestore error",
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              detail,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, color: Colors.grey),
            ),
            const SizedBox(height: 8),
            const Text(
              "If this says 'requires an index', tap the link\nin your Flutter console to create it.",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Colors.orange),
            ),
          ],
        ),
      ),
    );
  }
}
