import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class UsersTab extends StatefulWidget {
  const UsersTab({super.key});

  @override
  State<UsersTab> createState() => _UsersTabState();
}

class _UsersTabState extends State<UsersTab> {
  String? selectedRole;
  String searchQuery = "";
  String locationFilter = "";

  @override
  Widget build(BuildContext context) {
    if (selectedRole == null) {
      return _roleSelection();
    } else {
      return _userList();
    }
  }

  /// ROLE SELECTION SCREEN
  Widget _roleSelection() {
    return Center(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _roleCard("Officer", Icons.badge),

          const SizedBox(width: 20),

          _roleCard("Resident", Icons.home),
        ],
      ),
    );
  }

  Widget _roleCard(String role, IconData icon) {
    return GestureDetector(
      onTap: () {
        setState(() {
          selectedRole = role;
        });
      },

      child: SizedBox(
        width: 160,
        height: 120,

        child: Card(
          elevation: 3,

          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,

            children: [
              Icon(icon, size: 35, color: Colors.green),

              const SizedBox(height: 10),

              Text(
                role,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// USER LIST PAGE
  Widget _userList() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(20),

          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () {
                  setState(() {
                    selectedRole = null;
                  });
                },
              ),

              Text(
                selectedRole!,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const Spacer(),

              /// SEARCH BAR
              SizedBox(
                width: 260,
                child: TextField(
                  decoration: InputDecoration(
                    hintText: "Search name or email",
                    prefixIcon: const Icon(Icons.search),

                    filled: true,
                    fillColor: Colors.grey.shade100,

                    contentPadding: const EdgeInsets.symmetric(
                      vertical: 0,
                      horizontal: 10,
                    ),

                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide.none,
                    ),
                  ),

                  onChanged: (value) {
                    setState(() {
                      searchQuery = value.toLowerCase();
                    });
                  },
                ),
              ),

              const SizedBox(width: 15),

              /// AREA FILTER FOR OFFICERS
              if (selectedRole == "Officer")
                SizedBox(
                  width: 220,
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: "Filter by area",
                      prefixIcon: const Icon(Icons.location_on),

                      filled: true,
                      fillColor: Colors.grey.shade100,

                      contentPadding: const EdgeInsets.symmetric(
                        vertical: 0,
                        horizontal: 10,
                      ),

                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),

                    onChanged: (value) {
                      setState(() {
                        locationFilter = value.toLowerCase();
                      });
                    },
                  ),
                ),
            ],
          ),
        ),

        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection("users")
                .where("role", isEqualTo: selectedRole)
                .snapshots(),

            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final users = snapshot.data!.docs.where((doc) {
                final data = doc.data() as Map<String, dynamic>;

                final name = (data["name"] ?? "").toString().toLowerCase();
                final email = (data["email"] ?? "").toString().toLowerCase();
                final area = (data["area"] ?? "").toString().toLowerCase();

                final matchesSearch =
                    name.contains(searchQuery) || email.contains(searchQuery);

                final matchesArea =
                    selectedRole != "Officer" || area.contains(locationFilter);

                return matchesSearch && matchesArea;
              }).toList();

              return GridView.builder(
                padding: const EdgeInsets.all(20),

                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 16,
                  crossAxisSpacing: 16,
                  childAspectRatio: 2.2,
                ),

                itemCount: users.length,

                itemBuilder: (context, index) {
                  final data = users[index].data() as Map<String, dynamic>;

                  final isOfficer = selectedRole == "Officer";

                  return Container(
                    padding: const EdgeInsets.all(14),

                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),

                      border: Border.all(color: Colors.grey.shade200),

                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.04),
                          blurRadius: 6,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),

                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,

                      children: [
                        Text(
                          data["name"] ?? "",
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 6),

                        Text(
                          data["email"] ?? "",
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey.shade700,
                          ),
                        ),

                        const SizedBox(height: 8),

                        if (isOfficer)
                          Text("Employee ID: ${data["employeeId"] ?? ""}"),

                        if (isOfficer) Text("Area: ${data["area"] ?? ""}"),

                        if (!isOfficer)
                          Text("Location: ${data["location"] ?? ""}"),

                        const SizedBox(height: 4),

                        Text("Phone: ${data["phone"] ?? ""}"),
                      ],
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
}
