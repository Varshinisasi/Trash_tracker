import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'pending_approvals_tab.dart';
import 'add_bin_tab.dart';
import 'users_tab.dart';
import 'create_trucks_tab.dart';
import 'admin_stats_tab.dart';
import 'admin_rankings_tab.dart';
import 'admin_truck_monitoring.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int selectedIndex = 0;

  final screens = const [
    PendingApprovalsTab(), // 0 — your existing file, untouched
    AddBinTab(), // 1 — your existing file, untouched
    UsersTab(), // 2 — your existing file, untouched
    CreateTrucksTab(), // 3 — updated (zone field added)
    AdminStatsTab(), // 4 — NEW
    AdminRankingsTab(), // 5 — NEW
    AdminTruckMonitoring(), // 6 — NEW (OSM live map)
  ];

  final List<Map<String, dynamic>> navItems = const [
    {"icon": Icons.pending_actions_rounded, "label": "Pending Approvals"},
    {"icon": Icons.delete_rounded, "label": "Add Bin"},
    {"icon": Icons.people_alt_rounded, "label": "Users"},
    {"icon": Icons.local_shipping_rounded, "label": "Add Trucks"},
    {"icon": Icons.bar_chart_rounded, "label": "Driver Stats"},
    {"icon": Icons.leaderboard_rounded, "label": "Rankings"},
    {"icon": Icons.map_rounded, "label": "Live Monitoring"},
  ];

  void logout() async {
    await FirebaseAuth.instance.signOut();
    Navigator.pushReplacementNamed(context, "/login");
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // ── TOP BAR (unchanged styling)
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
              "Admin Dashboard",
              style: TextStyle(
                color: Colors.black,
                fontSize: 20,
                fontWeight: FontWeight.normal,
              ),
            ),
          ),

          // ── BODY
          Expanded(
            child: Row(
              children: [
                // ── SIDEBAR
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

                      // ── LOGOUT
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
                          onTap: logout,
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),

                // ── SIDEBAR BORDER
                Container(width: 1, color: Colors.grey.shade200),

                // ── MAIN CONTENT
                Expanded(
                  child: Container(
                    color: Colors.white,
                    child: screens[selectedIndex],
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

    // "Analytics" section label before index 4
    final bool showSectionLabel = index == 4;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showSectionLabel) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            child: Divider(color: Colors.grey.shade200),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 26, bottom: 2),
            child: Text(
              "ANALYTICS",
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: Colors.grey.shade400,
                letterSpacing: 1.2,
              ),
            ),
          ),
        ],

        Padding(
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
                  Icon(
                    icon,
                    color: isSelected
                        ? Colors.green.shade700
                        : Colors.grey.shade400,
                    size: 20,
                  ),
                ],
              ),
              title: Text(
                title,
                style: TextStyle(
                  color: isSelected
                      ? Colors.green.shade700
                      : Colors.grey.shade700,
                  fontSize: 14,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
              onTap: () => setState(() => selectedIndex = index),
              hoverColor: Colors.green.shade50,
            ),
          ),
        ),
      ],
    );
  }
}
