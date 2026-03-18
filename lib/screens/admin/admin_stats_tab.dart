import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminStatsTab extends StatelessWidget {
  const AdminStatsTab({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection("driver_stats").snapshots(),
      builder: (context, statsSnap) {
        if (!statsSnap.hasData)
          return const Center(child: CircularProgressIndicator());

        return StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection("users")
              .where("role", isEqualTo: "driver")
              .snapshots(),
          builder: (context, usersSnap) {
            if (!usersSnap.hasData)
              return const Center(child: CircularProgressIndicator());

            final statsMap = {
              for (final d in statsSnap.data!.docs)
                d.id: d.data() as Map<String, dynamic>,
            };
            final users = usersSnap.data!.docs;

            // Totals
            int totalCompleted = 0, totalAccepted = 0, totalRejected = 0;
            for (final s in statsSnap.data!.docs) {
              final d = s.data() as Map<String, dynamic>;
              totalCompleted += (d["completed"] as num?)?.toInt() ?? 0;
              totalAccepted += (d["accepted"] as num?)?.toInt() ?? 0;
              totalRejected += (d["rejected"] as num?)?.toInt() ?? 0;
            }

            return SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Driver Statistics",
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "${users.length} drivers registered",
                    style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                  ),
                  const SizedBox(height: 20),

                  // ── Summary row
                  Row(
                    children: [
                      _summaryCard(
                        "Total Pickups",
                        "$totalCompleted",
                        Icons.check_circle,
                        Colors.green,
                      ),
                      const SizedBox(width: 14),
                      _summaryCard(
                        "Accepted",
                        "$totalAccepted",
                        Icons.thumb_up,
                        Colors.blue,
                      ),
                      const SizedBox(width: 14),
                      _summaryCard(
                        "Rejected",
                        "$totalRejected",
                        Icons.cancel,
                        Colors.red,
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),

                  const Text(
                    "Per Driver Breakdown",
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 12),

                  // ── Driver cards
                  ...users.map((user) {
                    final uid = user.id;
                    final uData = user.data() as Map<String, dynamic>;
                    final stats = statsMap[uid] ?? {};
                    final completed =
                        (stats["completed"] as num?)?.toInt() ?? 0;
                    final accepted = (stats["accepted"] as num?)?.toInt() ?? 0;
                    final rejected = (stats["rejected"] as num?)?.toInt() ?? 0;
                    final total = accepted + rejected;
                    final rate = total == 0 ? 0.0 : accepted / total;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 20,
                                backgroundColor: Colors.green.shade100,
                                child: Text(
                                  (uData["name"] ?? "D")[0].toUpperCase(),
                                  style: TextStyle(
                                    color: Colors.green.shade800,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      uData["name"] ?? "Driver",
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      [
                                        if (uData["zone"] != null)
                                          "Zone: ${uData["zone"]}",
                                        if (uData["city"] != null)
                                          uData["city"],
                                      ].join(" · "),
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey.shade500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                "$completed",
                                style: const TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.green,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                "pickups",
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade500,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              _pill("$accepted Accepted", Colors.blue),
                              const SizedBox(width: 8),
                              _pill("$rejected Rejected", Colors.red),
                              const Spacer(),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    "${(rate * 100).toStringAsFixed(0)}% accept rate",
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  SizedBox(
                                    width: 100,
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(4),
                                      child: LinearProgressIndicator(
                                        value: rate,
                                        minHeight: 7,
                                        backgroundColor: Colors.red.shade100,
                                        color: Colors.green,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _summaryCard(String title, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.25)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                Text(
                  title,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _pill(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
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
