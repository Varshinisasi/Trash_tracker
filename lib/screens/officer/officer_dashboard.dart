import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'officer_complaints_page.dart';
import 'truck_monitor_page.dart';
import 'bin_monitor_page.dart';
import '../../services/auth_service.dart';

class OfficerDashboard extends StatefulWidget {
  const OfficerDashboard({super.key});

  @override
  State<OfficerDashboard> createState() => _OfficerDashboardState();
}

class _OfficerDashboardState extends State<OfficerDashboard> {
  int selectedIndex = 0;
  int _unreadAlerts = 0;

  @override
  void initState() {
    super.initState();
    _listenUnreadAlerts();
  }

  void _listenUnreadAlerts() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    // If the collection doesn't exist yet, Firestore just returns 0 docs
    // — it will NOT throw an error, so this is safe even before first alert
    FirebaseFirestore.instance
        .collection("officer_notifications")
        .where("officerId", isEqualTo: uid)
        .where("read", isEqualTo: false)
        .snapshots()
        .listen((snap) {
          if (mounted) setState(() => _unreadAlerts = snap.docs.length);
        });
  }

  // ── 4 tabs — Map Overview removed
  final List<Map<String, dynamic>> navItems = const [
    {"icon": Icons.report_rounded, "label": "View Complaints"},
    {"icon": Icons.local_shipping_rounded, "label": "Truck Tracking"},
    {"icon": Icons.delete_rounded, "label": "Bin Monitoring"},
    {"icon": Icons.notifications_rounded, "label": "Alerts"},
  ];

  List<Widget> get pages => const [
    OfficerComplaintsPage(),
    TruckMonitorPage(),
    BinMonitoringPage(),
    _OfficerAlertsPage(),
  ];

  void _logout() async {
    await AuthService().logout();
    Navigator.pushNamedAndRemoveUntil(context, "/login", (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          /// TOP BAR
          Container(
            height: 60,
            width: double.infinity,
            decoration: const BoxDecoration(
              color: Color(0xff4CAF50),
              boxShadow: [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            padding: const EdgeInsets.symmetric(horizontal: 24),
            alignment: Alignment.centerLeft,
            child: const Text(
              "Officer Dashboard",
              style: TextStyle(
                color: Colors.black,
                fontSize: 20,
                fontWeight: FontWeight.normal,
              ),
            ),
          ),

          /// BODY
          Expanded(
            child: Row(
              children: [
                /// SIDEBAR
                Container(
                  width: 230,
                  color: Colors.grey.shade50,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 30),

                      ...List.generate(navItems.length, (index) {
                        return _sidebarItem(
                          navItems[index]["icon"] as IconData,
                          navItems[index]["label"] as String,
                          index,
                        );
                      }),

                      const Spacer(),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Divider(color: Colors.grey.shade200),
                      ),
                      const SizedBox(height: 8),

                      /// LOGOUT
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        child: ListTile(
                          leading: const Icon(
                            Icons.logout,
                            color: Colors.black,
                            size: 20,
                          ),
                          title: const Text(
                            "Logout",
                            style: TextStyle(
                              color: Colors.black,
                              fontSize: 14,
                              fontWeight: FontWeight.normal,
                            ),
                          ),
                          onTap: _logout,
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),

                /// SIDEBAR BORDER
                Container(width: 1, color: Colors.grey.shade200),

                /// MAIN CONTENT
                Expanded(
                  child: Container(
                    color: Colors.white,
                    child: pages[selectedIndex],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sidebarItem(IconData icon, String title, int index) {
    final isSelected = selectedIndex == index;
    // Alerts is now index 3 (was 4)
    final bool showBadge = index == 3 && _unreadAlerts > 0;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: isSelected ? Colors.green.shade50 : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: ListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          leading: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 3,
                height: 22,
                decoration: BoxDecoration(
                  color: isSelected
                      ? Colors.green.shade700
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 10),
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(
                    icon,
                    color: isSelected
                        ? Colors.green.shade700
                        : Colors.grey.shade400,
                    size: 20,
                  ),
                  if (showBadge)
                    Positioned(
                      top: -5,
                      right: -7,
                      child: Container(
                        width: 15,
                        height: 15,
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          _unreadAlerts > 9 ? "9+" : "$_unreadAlerts",
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 8,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
          title: Text(
            title,
            style: TextStyle(
              color: isSelected ? Colors.green.shade700 : Colors.grey.shade700,
              fontSize: 14,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
          hoverColor: Colors.green.shade50,
          onTap: () => setState(() => selectedIndex = index),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────
//  OFFICER ALERTS PAGE
// ─────────────────────────────────────────────────────────────────
class _OfficerAlertsPage extends StatelessWidget {
  const _OfficerAlertsPage();

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection("officer_notifications")
          .where("officerId", isEqualTo: uid)
          .orderBy("timestamp", descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        // ── Still waiting for first response
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        // ── Firestore error (e.g. missing index)
        if (snapshot.hasError) {
          return _errorState(
            "Could not load alerts",
            snapshot.error.toString(),
          );
        }

        final docs = snapshot.data?.docs ?? [];

        // ── Empty — collection may not exist yet, that's fine
        if (docs.isEmpty) {
          return _emptyState(
            Icons.notifications_none,
            "No alerts yet",
            "Alerts will appear here when a bin is full\nor a driver accepts a pickup.",
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (context, i) {
            final data = docs[i].data() as Map<String, dynamic>;
            final isUnread = !(data["read"] ?? false);
            final hasDriver = (data["driverName"] ?? "").toString().isNotEmpty;

            return Card(
              color: isUnread ? Colors.indigo.shade50 : Colors.white,
              margin: const EdgeInsets.only(bottom: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: isUnread
                    ? BorderSide(color: Colors.indigo.shade300, width: 1.5)
                    : BorderSide.none,
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => FirebaseFirestore.instance
                    .collection("officer_notifications")
                    .doc(docs[i].id)
                    .update({"read": true}),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 18,
                            backgroundColor: isUnread
                                ? Colors.indigo
                                : Colors.grey.shade300,
                            child: Icon(
                              hasDriver
                                  ? Icons.local_shipping
                                  : Icons.warning_rounded,
                              color: isUnread ? Colors.white : Colors.grey,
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
                                fontSize: 14,
                              ),
                            ),
                          ),
                          if (isUnread)
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: Colors.indigo,
                                shape: BoxShape.circle,
                              ),
                            ),
                        ],
                      ),

                      const SizedBox(height: 8),
                      Text(
                        data["body"] ?? "",
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.black87,
                        ),
                      ),

                      if (hasDriver) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.green.shade50,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.green.shade200),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.check_circle,
                                color: Colors.green,
                                size: 15,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                "Accepted by: ${data["driverName"]}",
                                style: const TextStyle(
                                  color: Colors.green,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          if ((data["ward"] ?? "").toString().isNotEmpty)
                            _chip(Icons.location_city, "Ward: ${data["ward"]}"),
                          if ((data["zone"] ?? "").toString().isNotEmpty)
                            _chip(Icons.grid_view, "Zone: ${data["zone"]}"),
                          if ((data["binId"] ?? "").toString().isNotEmpty)
                            _chip(
                              Icons.delete_outline,
                              "Bin: ${data["binId"]}",
                            ),
                        ],
                      ),

                      if (data["timestamp"] != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          _formatTime((data["timestamp"] as dynamic).toDate()),
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.grey,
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
    );
  }

  Widget _chip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: Colors.grey),
          const SizedBox(width: 3),
          Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
        ],
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return "Just now";
    if (diff.inMinutes < 60) return "${diff.inMinutes}m ago";
    if (diff.inHours < 24) return "${diff.inHours}h ago";
    return "${diff.inDays}d ago";
  }
}

// ─────────────────────────────────────────────────────────────────
//  SHARED EMPTY / ERROR STATE WIDGETS
// ─────────────────────────────────────────────────────────────────
Widget _emptyState(IconData icon, String title, String subtitle) {
  return Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 64, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: Colors.grey.shade400),
          ),
        ],
      ),
    ),
  );
}

Widget _errorState(String title, String detail) {
  return Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, size: 48, color: Colors.red),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            detail,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11, color: Colors.grey),
          ),
        ],
      ),
    ),
  );
}
