import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminRankingsTab extends StatelessWidget {
  const AdminRankingsTab({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection("driver_stats")
          .orderBy("completed", descending: true)
          .snapshots(),
      builder: (context, statsSnap) {
        if (!statsSnap.hasData)
          return const Center(child: CircularProgressIndicator());

        final statsDocs = statsSnap.data!.docs;

        return FutureBuilder<QuerySnapshot>(
          future: FirebaseFirestore.instance
              .collection("users")
              .where("role", isEqualTo: "driver")
              .get(),
          builder: (context, usersSnap) {
            if (!usersSnap.hasData)
              return const Center(child: CircularProgressIndicator());

            final usersMap = {
              for (final d in usersSnap.data!.docs)
                d.id: d.data() as Map<String, dynamic>,
            };

            return SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Driver Rankings",
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "Ranked by completed pickups — state wide",
                    style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                  ),
                  const SizedBox(height: 24),

                  // ── Top 3 podium
                  if (statsDocs.length >= 3) _podium(statsDocs, usersMap),

                  const SizedBox(height: 20),

                  // ── Full list
                  ...List.generate(statsDocs.length, (i) {
                    final doc = statsDocs[i];
                    final stats = doc.data() as Map<String, dynamic>;
                    final driver = usersMap[doc.id] ?? {};
                    final rank = i + 1;
                    final done = (stats["completed"] as num?)?.toInt() ?? 0;
                    final acc = (stats["accepted"] as num?)?.toInt() ?? 0;
                    final rej = (stats["rejected"] as num?)?.toInt() ?? 0;

                    final rankColor = rank == 1
                        ? const Color(0xffFFD700)
                        : rank == 2
                        ? const Color(0xffC0C0C0)
                        : rank == 3
                        ? const Color(0xffCD7F32)
                        : Colors.grey.shade300;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: rank <= 3
                            ? rankColor.withOpacity(0.06)
                            : Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: rank <= 3 ? rankColor : Colors.grey.shade200,
                          width: rank <= 3 ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          // rank badge
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: rankColor,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              "#$rank",
                              style: TextStyle(
                                color: rank <= 3
                                    ? Colors.white
                                    : Colors.grey.shade600,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),

                          // avatar
                          CircleAvatar(
                            radius: 18,
                            backgroundColor: Colors.green.shade100,
                            child: Text(
                              (driver["name"] ?? "D")[0].toUpperCase(),
                              style: TextStyle(
                                color: Colors.green.shade800,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),

                          // name + location
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  driver["name"] ?? "Driver $rank",
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  [
                                    if (driver["zone"] != null) driver["zone"],
                                    if (driver["state"] != null)
                                      driver["state"],
                                  ].join(" · "),
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey.shade500,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // stats
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                "$done",
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: rank <= 3 ? rankColor : Colors.green,
                                ),
                              ),
                              Text(
                                "$acc✓  $rej✗",
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey.shade500,
                                ),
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

  Widget _podium(
    List<QueryDocumentSnapshot> docs,
    Map<String, Map<String, dynamic>> usersMap,
  ) {
    Widget _podiumTile(int rank, QueryDocumentSnapshot doc, double height) {
      final stats = doc.data() as Map<String, dynamic>;
      final driver = usersMap[doc.id] ?? {};
      final done = (stats["completed"] as num?)?.toInt() ?? 0;
      final colors = {
        1: const Color(0xffFFD700),
        2: const Color(0xffC0C0C0),
        3: const Color(0xffCD7F32),
      };
      final color = colors[rank]!;
      final medals = {1: "🥇", 2: "🥈", 3: "🥉"};

      return Expanded(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(medals[rank]!, style: const TextStyle(fontSize: 28)),
            const SizedBox(height: 4),
            Text(
              driver["name"] ?? "Driver",
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              "$done pickups",
              style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
            ),
            const SizedBox(height: 6),
            Container(
              height: height,
              margin: const EdgeInsets.symmetric(horizontal: 6),
              decoration: BoxDecoration(
                color: color,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(8),
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                "#$rank",
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return SizedBox(
      height: 220,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          _podiumTile(2, docs[1], 100),
          _podiumTile(1, docs[0], 140),
          _podiumTile(3, docs[2], 70),
        ],
      ),
    );
  }
}
