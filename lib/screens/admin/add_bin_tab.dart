import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/location_service.dart'; // Make sure your location service is imported

// ─── THEME ───────────────────────────────────────────────────────────────────
const _bg = Color(0xFFF0F4F0);
const _surface = Color(0xFFFFFFFF);
const _accent = Color(0xFF2D6A4F);
const _accentLight = Color(0xFFD8F3DC);
const _textPrimary = Color(0xFF1B2D22);
const _textSecondary = Color(0xFF6B7C72);
const _border = Color(0xFFD9E8DC);

const _organicColor = Color(0xFF40916C);
const _organicLight = Color(0xFFD8F3DC);
const _recyclableColor = Color(0xFF1D6FA4);
const _recyclableLight = Color(0xFFDBEEFB);
const _nonRecyclableColor = Color(0xFFB5451B);
const _nonRecyclableLight = Color(0xFFFDECE6);

const _emptyColor = Color(0xFF52B788);
const _fillingColor = Color(0xFFE9A319);
const _fullColor = Color(0xFFD62828);

// ─── SUB-BIN MODEL ────────────────────────────────────────────────────────────
class SubBin {
  final String type;
  final int level;
  const SubBin({required this.type, required this.level});

  Color get color {
    switch (type) {
      case "Organic":
        return _organicColor;
      case "Recyclable":
        return _recyclableColor;
      default:
        return _nonRecyclableColor;
    }
  }

  Color get bgColor {
    switch (type) {
      case "Organic":
        return _organicLight;
      case "Recyclable":
        return _recyclableLight;
      default:
        return _nonRecyclableLight;
    }
  }

  IconData get icon {
    switch (type) {
      case "Organic":
        return Icons.eco_rounded;
      case "Recyclable":
        return Icons.recycling_rounded;
      default:
        return Icons.delete_sweep_outlined;
    }
  }

  String get status {
    if (level >= 90) return "Full";
    if (level >= 20) return "Filling";
    return "Empty";
  }

  Color get statusColor {
    if (level >= 90) return _fullColor;
    if (level >= 20) return _fillingColor;
    return _emptyColor;
  }
}

// ─── HELPERS ─────────────────────────────────────────────────────────────────
Future<String> _getWardWithMostComplaints() async {
  final snapshot = await FirebaseFirestore.instance
      .collection("complaints")
      .get();
  final Map<String, int> wardCount = {};
  for (final doc in snapshot.docs) {
    final ward = (doc.data()["area"] as String?)?.trim();
    if (ward != null && ward.isNotEmpty) {
      wardCount[ward] = (wardCount[ward] ?? 0) + 1;
    }
  }
  if (wardCount.isEmpty) return "N/A";
  return wardCount.entries.reduce((a, b) => a.value > b.value ? a : b).key;
}

List<SubBin> _extractSubBins(Map<String, dynamic> data) {
  final s = data["subBins"] as Map<String, dynamic>? ?? {};
  return [
    SubBin(type: "Organic", level: ((s["organic"]?["level"]) ?? 0) as int),
    SubBin(
      type: "Recyclable",
      level: ((s["recyclable"]?["level"]) ?? 0) as int,
    ),
    SubBin(
      type: "Non-Recyclable",
      level:
          ((s["nonRecyclable"]?["level"] ?? s["hazardous"]?["level"]) ?? 0)
              as int,
    ),
  ];
}

// ─── MAIN WIDGET ─────────────────────────────────────────────────────────────
class AddBinTab extends StatelessWidget {
  const AddBinTab({super.key});

  Future<void> _deleteBin(BuildContext context, String binId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => _DeleteDialog(binId: binId),
    );
    if (confirmed != true || !context.mounted) return;
    await FirebaseFirestore.instance.collection("bins").doc(binId).delete();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("Bin \"$binId\" deleted"),
        backgroundColor: _nonRecyclableColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  void _openAddDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _AddBinDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection("bins")
            .orderBy("binId")
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: _accent),
            );
          }
          final bins = snapshot.data!.docs;

          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: _buildHeader(context)),
              SliverToBoxAdapter(child: _buildStats(bins)),
              SliverToBoxAdapter(child: _buildListLabel(bins.length)),
              bins.isEmpty
                  ? SliverToBoxAdapter(child: _buildEmptyState())
                  : SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
                      sliver: SliverGrid(
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                              maxCrossAxisExtent: 420,
                              mainAxisSpacing: 20,
                              crossAxisSpacing: 20,
                              childAspectRatio: 1.6,
                            ),
                        delegate: SliverChildBuilderDelegate((context, index) {
                          final bin = bins[index];
                          return _BinCard(
                            bin: bin,
                            onDelete: (id) => _deleteBin(context, id),
                          );
                        }, childCount: bins.length),
                      ),
                    ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: _accentLight,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.delete_rounded,
                        color: _accent,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      "Bin Management",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: _textPrimary,
                        fontFamily: 'Georgia',
                        letterSpacing: -0.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                const Padding(
                  padding: EdgeInsets.only(left: 4),
                  child: Text(
                    "Each bin set: Organic · Recyclable · Non-Recyclable",
                    style: TextStyle(fontSize: 12, color: _textSecondary),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          ElevatedButton.icon(
            onPressed: () => _openAddDialog(context),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text("Add Bin"),
            style: ElevatedButton.styleFrom(
              backgroundColor: _accent,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              textStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStats(List<QueryDocumentSnapshot> bins) {
    final total = bins.length;
    final fullBins = bins.where((b) {
      final subs = _extractSubBins(b.data() as Map<String, dynamic>);
      return subs.any((s) => s.level >= 90);
    }).length;
    final alerts = bins.where((b) {
      final subs = _extractSubBins(b.data() as Map<String, dynamic>);
      return subs.any((s) => s.level >= 100);
    }).length;

    final chips = [
      _StatData(
        "Total Bins",
        "$total",
        Icons.delete_outline_rounded,
        _accent,
        _accentLight,
      ),
      _StatData(
        "Need Attention",
        "$fullBins",
        Icons.warning_amber_rounded,
        _fillingColor,
        const Color(0xFFFFF3CD),
      ),
      _StatData(
        "Overflow",
        "$alerts",
        Icons.error_outline_rounded,
        _fullColor,
        const Color(0xFFFDE8E8),
      ),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 400) {
            return Column(
              children: chips
                  .map(
                    (c) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _StatChip(data: c, fullWidth: true),
                    ),
                  )
                  .toList(),
            );
          }
          return Row(
            children: chips
                .map(
                  (c) => Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: _StatChip(data: c),
                    ),
                  ),
                )
                .toList(),
          );
        },
      ),
    );
  }

  Widget _buildListLabel(int count) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
      child: Row(
        children: [
          const Text(
            "Active Bins",
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: _textPrimary,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: _accentLight,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              "$count",
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: _accent,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(48),
        child: Column(
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: _accentLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.delete_outline_rounded,
                color: _accent,
                size: 36,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              "No bins yet",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: _textPrimary,
                fontFamily: 'Georgia',
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              "Tap \"Add Bin\" to register your first bin set.",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: _textSecondary,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── ADD BIN DIALOG ───────────────────────────────────────────────────────────
class _AddBinDialog extends StatefulWidget {
  const _AddBinDialog();

  @override
  State<_AddBinDialog> createState() => _AddBinDialogState();
}

class _AddBinDialogState extends State<_AddBinDialog> {
  final _binIdCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _binIdCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final binId = _binIdCtrl.text.trim();
    final address = _addressCtrl.text.trim();

    if (binId.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Please enter a Bin ID")));
      return;
    }

    if (address.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Please enter an address")));
      return;
    }

    setState(() => _saving = true);

    final locationService = LocationService();

    try {
      // 1️⃣ Get location from the entered address (NOT current device location)
      final locationData = await locationService.getLocationFromAddress(
        address,
      );

      if (locationData['latitude'] == 0.0 && locationData['longitude'] == 0.0) {
        throw "Unable to geocode the address. Please check the address and try again.";
      }

      // 2️⃣ Save bin to Firestore with the geocoded coordinates
      await FirebaseFirestore.instance.collection("bins").doc(binId).set({
        "binId": binId,
        "address": address,
        "latitude": locationData['latitude'],
        "longitude": locationData['longitude'],
        "ward": locationData['ward'],
        "zone": locationData['zone'],
        "city": locationData['city'],
        "state": locationData['state'],
        "country": locationData['country'],
        "pincode": locationData['pincode'],
        "lastUpdated": FieldValue.serverTimestamp(),
        "subBins": {
          "organic": {"level": 0, "status": "Empty"},
          "recyclable": {"level": 0, "status": "Empty"},
          "nonRecyclable": {"level": 0, "status": "Empty"},
        },
      });

      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: const [
              Icon(Icons.check_circle_outline, color: Colors.white),
              SizedBox(width: 10),
              Text("Bin added successfully"),
            ],
          ),
          backgroundColor: _accent,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.all(16),
        ),
      );
    } catch (e) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Failed to add bin: $e"),
          backgroundColor: _nonRecyclableColor,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: _accentLight,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.add_box_outlined,
                        color: _accent,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "New Bin Set",
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: _textPrimary,
                              fontFamily: 'Georgia',
                            ),
                          ),
                          Text(
                            "Organic · Recyclable · Non-Recyclable",
                            style: TextStyle(
                              fontSize: 11,
                              color: _textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: _textSecondary,
                        size: 20,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Divider(height: 1, color: _border),
                const SizedBox(height: 20),

                // ── Fields ────────────────────────────────────────────
                _Field(
                  ctrl: _binIdCtrl,
                  label: "Bin ID",
                  icon: Icons.tag_rounded,
                ),
                const SizedBox(height: 10),
                _Field(
                  ctrl: _addressCtrl,
                  label: "Area / Address",
                  icon: Icons.location_on_rounded,
                ),
                const SizedBox(height: 16),

                // ── Sub-bin legend ────────────────────────────────────
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: _bg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _SubBinLegend(
                        color: _organicColor,
                        label: "Organic",
                        icon: Icons.eco_rounded,
                      ),
                      _SubBinLegend(
                        color: _recyclableColor,
                        label: "Recyclable",
                        icon: Icons.recycling_rounded,
                      ),
                      _SubBinLegend(
                        color: _nonRecyclableColor,
                        label: "Non-Recyclable",
                        icon: Icons.delete_sweep_outlined,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // ── Submit ────────────────────────────────────────────
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: _border),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
                        ),
                        child: const Text(
                          "Cancel",
                          style: TextStyle(
                            color: _textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        onPressed: _saving ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _accent,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: _accent.withOpacity(0.5),
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        child: _saving
                            ? const SizedBox(
                                height: 18,
                                width: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.add_rounded, size: 17),
                                  SizedBox(width: 7),
                                  Text("Add Bin Set"),
                                ],
                              ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── BIN CARD ─────────────────────────────────────────────────────────────────
// ─── BIN CARD ─────────────────────────────────────────────────────────────────
class _BinCard extends StatelessWidget {
  final QueryDocumentSnapshot bin;
  final void Function(String) onDelete;
  const _BinCard({required this.bin, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final data = bin.data() as Map<String, dynamic>;
    final binId = data["binId"] as String? ?? "";
    final address = data["address"] as String? ?? "";
    final subBins = _extractSubBins(data);

    return Card(
      elevation: 3,
      shadowColor: Colors.black12,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Container(
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _border),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 8, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          binId,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: _textPrimary,
                          ),
                        ),
                        if (address.isNotEmpty)
                          Text(
                            address,
                            style: const TextStyle(
                              fontSize: 12,
                              color: _textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => onDelete(binId),
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: _nonRecyclableColor,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              height: 1,
              color: _border,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Row(
                children: subBins
                    .map(
                      (s) => Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: _SubBinTile(subBin: s),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── SUB-BIN TILE ─────────────────────────────────────────────────────────────
class _SubBinTile extends StatelessWidget {
  final SubBin subBin;
  const _SubBinTile({required this.subBin});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: subBin.bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: subBin.color.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(subBin.icon, size: 13, color: subBin.color),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  subBin.type,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: subBin.color,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: subBin.level / 100,
              minHeight: 5,
              backgroundColor: subBin.color.withOpacity(0.15),
              valueColor: AlwaysStoppedAnimation(subBin.statusColor),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "${subBin.level}%",
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: subBin.statusColor,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                decoration: BoxDecoration(
                  color: subBin.statusColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  subBin.status,
                  style: TextStyle(
                    fontSize: 9,
                    color: subBin.statusColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── SUB-BIN ROW (mobile) ─────────────────────────────────────────────────────
class _SubBinRow extends StatelessWidget {
  final SubBin subBin;
  const _SubBinRow({required this.subBin});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: subBin.bgColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: subBin.color.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Icon(subBin.icon, size: 15, color: subBin.color),
          const SizedBox(width: 8),
          Text(
            subBin.type,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: subBin.color,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: subBin.level / 100,
                minHeight: 5,
                backgroundColor: subBin.color.withOpacity(0.15),
                valueColor: AlwaysStoppedAnimation(subBin.statusColor),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            "${subBin.level}%",
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: subBin.statusColor,
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: subBin.statusColor.withOpacity(0.15),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              subBin.status,
              style: TextStyle(
                fontSize: 10,
                color: subBin.statusColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── SUPPORTING WIDGETS ───────────────────────────────────────────────────────
class _StatData {
  final String label, value;
  final IconData icon;
  final Color color, bgColor;
  const _StatData(this.label, this.value, this.icon, this.color, this.bgColor);
}

class _StatChip extends StatelessWidget {
  final _StatData data;
  final bool fullWidth;
  const _StatChip({required this.data, this.fullWidth = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: fullWidth ? double.infinity : null,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: data.color.withOpacity(0.2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: data.bgColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(data.icon, color: data.color, size: 16),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                data.value,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: data.color,
                  height: 1,
                ),
              ),
              Text(
                data.label,
                style: TextStyle(
                  fontSize: 11,
                  color: data.color.withOpacity(0.6),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SubBinLegend extends StatelessWidget {
  final Color color;
  final String label;
  final IconData icon;
  const _SubBinLegend({
    required this.color,
    required this.label,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _Field extends StatelessWidget {
  final TextEditingController ctrl;
  final String label;
  final IconData icon;
  final bool isNumber;
  const _Field({
    required this.ctrl,
    required this.label,
    required this.icon,
    this.isNumber = false,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: ctrl,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      style: const TextStyle(fontSize: 14, color: _textPrimary),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(fontSize: 13, color: _textSecondary),
        prefixIcon: Icon(icon, size: 17, color: _textSecondary),
        filled: true,
        fillColor: _bg,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: _border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: _border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: _accent, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
      ),
    );
  }
}

class _DeleteDialog extends StatelessWidget {
  final String binId;
  const _DeleteDialog({required this.binId});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: _nonRecyclableLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.delete_forever_rounded,
                color: _nonRecyclableColor,
                size: 27,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              "Delete Bin Set?",
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: _textPrimary,
                fontFamily: 'Georgia',
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "Bin \"$binId\" and all its sub-bin data will be permanently removed.",
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: _textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context, false),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: _border),
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      "Cancel",
                      style: TextStyle(
                        color: _textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context, true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _nonRecyclableColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      "Delete",
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
