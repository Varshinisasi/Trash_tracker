import 'package:flutter/material.dart';
import 'file_complaint_screen.dart';
import 'complaint_status_screen.dart';
import '../services/auth_service.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int selectedIndex = 0;

  final screens = [const FileComplaintScreen(), const ComplaintStatusScreen()];

  @override
  Widget build(BuildContext context) {
    bool isMobile = MediaQuery.of(context).size.width < 700;

    if (isMobile) {
      return Scaffold(
        appBar: AppBar(title: const Text("Trash Tracker")),
        body: screens[selectedIndex],
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: selectedIndex,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.report),
              label: "File Complaint",
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.list),
              label: "View Status",
            ),
          ],
          onTap: (index) {
            setState(() {
              selectedIndex = index;
            });
          },
        ),
      );
    }

    return Scaffold(
      body: Row(
        children: [
          Container(
            width: 220,
            color: Colors.green.shade50,
            child: Column(
              children: [
                const SizedBox(height: 40),

                const Text(
                  "Trash Tracker",
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),

                const SizedBox(height: 40),

                ListTile(
                  leading: const Icon(Icons.report),
                  title: const Text("File Complaint"),
                  selected: selectedIndex == 0,
                  onTap: () {
                    setState(() {
                      selectedIndex = 0;
                    });
                  },
                ),

                ListTile(
                  leading: const Icon(Icons.list),
                  title: const Text("View Complaint Status"),
                  selected: selectedIndex == 1,
                  onTap: () {
                    setState(() {
                      selectedIndex = 1;
                    });
                  },
                ),
                const Spacer(),
                ListTile(
                  leading: const Icon(Icons.logout),
                  title: const Text("Logout"),
                  onTap: () async {
                    await AuthService().logout();
                    Navigator.pushNamedAndRemoveUntil(
                      context,
                      "/login",
                      (route) => false,
                    );
                  },
                ),
              ],
            ),
          ),

          Expanded(
            child: Container(
              color: Colors.grey.shade100,
              child: screens[selectedIndex],
            ),
          ),
        ],
      ),
    );
  }
}
