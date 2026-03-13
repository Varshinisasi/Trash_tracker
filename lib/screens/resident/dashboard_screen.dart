import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import 'file_complaint_screen.dart';
import 'complaint_status_screen.dart';
import 'image_classification_screen.dart';
import '../map_overview_page.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int selectedIndex = 0;

  late List<Widget> pages;

  final List<Map<String, dynamic>> navItems = const [
    {"icon": Icons.image_search_rounded, "label": "Image Classification"},
    {"icon": Icons.report_problem_rounded, "label": "File Complaint"},
    {"icon": Icons.history_rounded, "label": "Complaint Status"},
    {"icon": Icons.map_rounded, "label": "Test Map"},
  ];

  @override
  void initState() {
    super.initState();
    pages = [
      const ImageClassificationScreen(),
      FileComplaintScreen(),
      const ComplaintStatusScreen(),
    ];
  }

  void logout() async {
    await AuthService().logout();
    Navigator.pushNamedAndRemoveUntil(context, "/login", (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          /// TOP BAR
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

            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                /// TITLE
                const Text(
                  "Resident Dashboard",
                  style: TextStyle(
                    color: Colors.black,
                    fontSize: 20,
                    fontWeight: FontWeight.normal,
                  ),
                ),

                /// BELL ICON
                Stack(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.notifications_none,
                        size: 26,
                        color: Colors.black,
                      ),
                      onPressed: () {
                        Navigator.pushNamed(context, "/notifications");
                      },
                    ),

                    /// RED DOT (unread notification indicator)
                    Positioned(
                      right: 8,
                      top: 8,
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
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

                      /// NAV ITEMS (index 3 = Test Map, handled separately)
                      ...List.generate(navItems.length, (index) {
                        return _sidebarItem(
                          navItems[index]["icon"] as IconData,
                          navItems[index]["label"] as String,
                          index,
                          isMapItem: index == 3,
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
                          onTap: logout,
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
                    child: selectedIndex < pages.length
                        ? pages[selectedIndex]
                        : const SizedBox(),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sidebarItem(
    IconData icon,
    String title,
    int index, {
    bool isMapItem = false,
  }) {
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

          /// Green accent bar + icon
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
              color: isSelected ? Colors.green.shade700 : Colors.grey.shade700,
              fontSize: 14,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),

          hoverColor: Colors.green.shade50,

          onTap: () {
            if (isMapItem) {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const MapOverviewPage()),
              );
            } else {
              setState(() => selectedIndex = index);
            }
          },
        ),
      ),
    );
  }
}
