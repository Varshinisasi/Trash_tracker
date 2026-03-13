import 'package:flutter/material.dart';
import 'officer_complaints_page.dart';
import 'truck_tracking_page.dart';
import 'bin_monitor_page.dart';
import '../map_overview_page.dart';
import '../../services/auth_service.dart';

class OfficerDashboard extends StatefulWidget {
  const OfficerDashboard({super.key});

  @override
  State<OfficerDashboard> createState() => _OfficerDashboardState();
}

class _OfficerDashboardState extends State<OfficerDashboard> {
  int selectedIndex = 0;

  final List<Map<String, dynamic>> navItems = const [
    {"icon": Icons.report_rounded, "label": "View Complaints"},
    {"icon": Icons.local_shipping_rounded, "label": "Truck Tracking"},
    {"icon": Icons.delete_rounded, "label": "Bin Monitoring"},
    {"icon": Icons.map_rounded, "label": "Map Overview"},
  ];

  final List<Widget> pages = const [
    OfficerComplaintsPage(),
    TruckTrackingPage(),
    BinMonitoringPage(),
    MapOverviewPage(),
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
              /// Green accent bar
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
