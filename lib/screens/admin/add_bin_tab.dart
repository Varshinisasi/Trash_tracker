import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AddBinTab extends StatefulWidget {
  const AddBinTab({super.key});

  @override
  State<AddBinTab> createState() => _AddBinTabState();
}

// At the top of _AddBinTabState, add this future:
Future<String> _getWardWithMostComplaints() async {
  final snapshot = await FirebaseFirestore.instance
      .collection("complaints")
      .get();

  final Map<String, int> wardCount = {};

  for (final doc in snapshot.docs) {
    final data = doc.data();
    final ward = (data["area"] as String?)?.trim();
    if (ward != null && ward.isNotEmpty) {
      wardCount[ward] = (wardCount[ward] ?? 0) + 1;
    }
  }

  if (wardCount.isEmpty) return "N/A";
  return wardCount.entries.reduce((a, b) => a.value > b.value ? a : b).key;
}

class _AddBinTabState extends State<AddBinTab> {
  final binController = TextEditingController();
  final areaController = TextEditingController();
  final addressController = TextEditingController();
  final latController = TextEditingController();
  final lngController = TextEditingController();

  bool showForm = false;

  @override
  void dispose() {
    binController.dispose();
    areaController.dispose();
    addressController.dispose();
    latController.dispose();
    lngController.dispose();
    super.dispose();
  }

  Future<void> addBin() async {
    final binId = binController.text.trim();
    if (binId.isEmpty) return;

    await FirebaseFirestore.instance.collection("bins").doc(binId).set({
      "binId": binId,
      "area": areaController.text.trim(),
      "address": addressController.text.trim(),
      "latitude": double.tryParse(latController.text) ?? 0,
      "longitude": double.tryParse(lngController.text) ?? 0,
      "level": 0,
      "status": "Empty",
      "lastUpdated": FieldValue.serverTimestamp(),
    });

    binController.clear();
    areaController.clear();
    addressController.clear();
    latController.clear();
    lngController.clear();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text("Bin added successfully"),
        backgroundColor: Colors.green.shade600,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );

    setState(() => showForm = false);
  }

  String getStatusFromLevel(int level) {
    if (level >= 90) return "Full";
    if (level >= 20) return "Filling";
    return "Empty";
  }

  Future<void> _deleteBin(BuildContext context, String binId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text(
          "Delete Bin",
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        content: Text(
          "Are you sure you want to delete bin \"$binId\"? This cannot be undone.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              "Cancel",
              style: TextStyle(color: Colors.grey.shade600),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade400,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Delete"),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await FirebaseFirestore.instance.collection("bins").doc(binId).delete();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Bin \"$binId\" deleted"),
            backgroundColor: Colors.red.shade400,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        );
      }
    }
  }

  InputDecoration _fieldDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, size: 18, color: Colors.grey.shade500),
      filled: true,
      fillColor: Colors.grey.shade50,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: Colors.green.shade400, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    );
  }

  // ── Stats — all derived from real Firestore data ──────────────────────────
  Widget _buildStats(List<QueryDocumentSnapshot> bins) {
    final total = bins.length;
    final full = bins.where((b) => (b["level"] ?? 0) >= 100).length;
    final overflow = bins.where((b) => (b["level"] ?? 0) > 90).length;

    return FutureBuilder<String>(
      future: _getWardWithMostComplaints(),
      builder: (context, snapshot) {
        final topWard = snapshot.data ?? "Loading...";

        final metrics = [
          {
            "icon": Icons.delete_outline_rounded,
            "label": "Total Bins",
            "value": "$total",
            "color": const Color(0xff4CAF50),
          },
          {
            "icon": Icons.warning_amber_rounded,
            "label": "Full Bins",
            "value": "$full",
            "color": const Color(0xffFF9800),
          },
          {
            "icon": Icons.error_outline_rounded,
            "label": "Overflow Alerts",
            "value": "$overflow",
            "color": const Color(0xffF44336),
          },
          {
            "icon": Icons.location_city_rounded,
            "label": "Most Complained Ward",
            "value": topWard,
            "color": const Color(0xff2196F3),
          },
        ];

        return Row(
          children: metrics.map((m) {
            final color = m["color"] as Color;
            return Expanded(
              child: Container(
                margin: const EdgeInsets.only(right: 12),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade100),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        m["icon"] as IconData,
                        color: color,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            m["value"] as String,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: color,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            m["label"] as String,
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade500,
                              fontWeight: FontWeight.w500,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  // ── Add bin form — constrained width ─────────────────────────────────────
  Widget _buildAddBinForm() {
    return Align(
      alignment: Alignment.topLeft,
      child: Container(
        width: 420, // constrained — doesn't take full screen
        margin: const EdgeInsets.only(bottom: 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade100),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "New Bin Details",
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Colors.grey.shade700,
                  ),
                ),
                MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    onTap: () => setState(() => showForm = false),
                    child: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: Colors.grey.shade400,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: binController,
              decoration: _fieldDecoration("Bin ID", Icons.tag_rounded),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: areaController,
              decoration: _fieldDecoration("Area / Ward", Icons.map_rounded),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: addressController,
              decoration: _fieldDecoration(
                "Address / Location",
                Icons.location_on_rounded,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: latController,
                    keyboardType: TextInputType.number,
                    decoration: _fieldDecoration(
                      "Latitude",
                      Icons.south_rounded,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: lngController,
                    keyboardType: TextInputType.number,
                    decoration: _fieldDecoration(
                      "Longitude",
                      Icons.east_rounded,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            MouseRegion(
              cursor: SystemMouseCursors.click,
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: addBin,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text("Add Bin"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xff4CAF50),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Bin list card ─────────────────────────────────────────────────────────
  // ── Bin list card ─────────────────────────────────────────────────────────
  Widget _buildBinCard(QueryDocumentSnapshot bin) {
    final data = bin.data() as Map<String, dynamic>;
    final level = (data["level"] ?? 0) as int;
    final binId = (data["binId"] ?? "") as String;
    final address = (data["address"] ?? "") as String;
    final area = (data["area"] ?? "") as String;

    // Compute the status from level
    final autoStatus = getStatusFromLevel(level);

    // Color based on level
    final levelColor = level >= 100
        ? Colors.red.shade500
        : level > 75
        ? Colors.orange.shade500
        : Colors.green.shade500;

    // Update Firestore status if it differs from stored status
    if (data["status"] != autoStatus) {
      FirebaseFirestore.instance.collection("bins").doc(binId).update({
        "status": autoStatus,
        "lastUpdated": FieldValue.serverTimestamp(),
      });
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 6,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            // Bin icon
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: levelColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.delete_rounded, color: levelColor, size: 20),
            ),
            const SizedBox(width: 14),

            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    binId,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Color(0xff1a1a1a),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    address.isNotEmpty ? address : "No address",
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                  ),
                  if (area.isNotEmpty)
                    Text(
                      "Ward: $area",
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade400,
                      ),
                    ),
                ],
              ),
            ),

            // Level + status
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  "$level%",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: levelColor,
                  ),
                ),
                const SizedBox(height: 2),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: levelColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    autoStatus,
                    style: TextStyle(
                      fontSize: 11,
                      color: levelColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(width: 12),

            // Delete button
            MouseRegion(
              cursor: SystemMouseCursors.click,
              child: IconButton(
                onPressed: () => _deleteBin(context, binId),
                icon: Icon(
                  Icons.delete_outline_rounded,
                  color: Colors.red.shade300,
                  size: 20,
                ),
                hoverColor: Colors.red.shade50,
                tooltip: "Delete bin",
                style: IconButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection("bins").snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xff4CAF50)),
            );
          }

          final bins = snapshot.data!.docs;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ──
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Bin Management",
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: Color(0xff1a1a1a),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        "Monitor and manage all waste bins",
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade500,
                        ),
                      ),
                    ],
                  ),
                  MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      child: OutlinedButton.icon(
                        onPressed: () => setState(() => showForm = !showForm),
                        icon: Icon(
                          showForm ? Icons.close_rounded : Icons.add_rounded,
                          size: 18,
                        ),
                        label: Text(showForm ? "Cancel" : "Add Bin"),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xff4CAF50),
                          backgroundColor: showForm
                              ? Colors.green.shade50
                              : Colors.transparent,
                          side: const BorderSide(
                            color: Color(0xff4CAF50),
                            width: 1.5,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          padding: const EdgeInsets.symmetric(
                            vertical: 12,
                            horizontal: 16,
                          ),
                          textStyle: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // ── Metrics row ──
              _buildStats(bins),

              const SizedBox(height: 20),

              // ── Add bin form (constrained width) ──
              if (showForm) _buildAddBinForm(),

              // ── Bin list header ──
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  "Existing Bins (${bins.length})",
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey.shade600,
                  ),
                ),
              ),

              // ── Bin list ──
              Expanded(
                child: bins.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.delete_outline_rounded,
                              size: 52,
                              color: Colors.grey.shade300,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              "No bins added yet",
                              style: TextStyle(
                                color: Colors.grey.shade400,
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: bins.length,
                        itemBuilder: (context, index) =>
                            _buildBinCard(bins[index]),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
