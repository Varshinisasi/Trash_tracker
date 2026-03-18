import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// ─── THEME ───────────────────────────────────────────────────────────────────
const _bg = Color(0xFFF4F6FB);
const _surface = Color(0xFFFFFFFF);
const _textPrimary = Color(0xFF111827);
const _textSecondary = Color(0xFF6B7280);
const _border = Color(0xFFE5E7EB);

// Role colors
const _officerColor = Color(0xFF4F46E5);
const _officerLight = Color(0xFFEEF2FF);
const _officerMid = Color(0xFFC7D2FE);

const _residentColor = Color(0xFF059669);
const _residentLight = Color(0xFFECFDF5);
const _residentMid = Color(0xFFA7F3D0);

const _driverColor = Color(0xFFD97706);
const _driverLight = Color(0xFFFFFBEB);
const _driverMid = Color(0xFFFDE68A);

// ─── ROLE CONFIG ─────────────────────────────────────────────────────────────
class _RoleConfig {
  final String role;
  final String label;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Color lightColor;
  final Color midColor;

  const _RoleConfig({
    required this.role,
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.lightColor,
    required this.midColor,
  });
}

const _roles = [
  _RoleConfig(
    role: "Officer",
    label: "Officers",
    subtitle: "Field & admin officers",
    icon: Icons.shield_outlined,
    color: _officerColor,
    lightColor: _officerLight,
    midColor: _officerMid,
  ),
  _RoleConfig(
    role: "Resident",
    label: "Residents",
    subtitle: "Registered citizens",
    icon: Icons.home_outlined,
    color: _residentColor,
    lightColor: _residentLight,
    midColor: _residentMid,
  ),
  _RoleConfig(
    role: "Truck Driver",
    label: "Truck Drivers",
    subtitle: "Waste collection crew",
    icon: Icons.local_shipping_outlined,
    color: _driverColor,
    lightColor: _driverLight,
    midColor: _driverMid,
  ),
];

// ─── MAIN WIDGET ─────────────────────────────────────────────────────────────
class UsersTab extends StatefulWidget {
  const UsersTab({super.key});

  @override
  State<UsersTab> createState() => _UsersTabState();
}

class _UsersTabState extends State<UsersTab>
    with SingleTickerProviderStateMixin {
  _RoleConfig? _selected;
  String _search = "";
  String _areaFilter = "";
  late AnimationController _animCtrl;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _animCtrl.forward();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  void _selectRole(_RoleConfig role) {
    setState(() {
      _selected = role;
      _search = "";
      _areaFilter = "";
    });
    _animCtrl.forward(from: 0);
  }

  void _back() {
    setState(() => _selected = null);
    _animCtrl.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: FadeTransition(
        opacity: _fadeAnim,
        child: _selected == null ? _buildRoleSelector() : _buildUserList(),
      ),
    );
  }

  // ── Role Selector ──────────────────────────────────────────────────────────
  Widget _buildRoleSelector() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection("users").snapshots(),
      builder: (context, snap) {
        final counts = <String, int>{};
        if (snap.hasData) {
          for (final doc in snap.data!.docs) {
            final role =
                (doc.data() as Map<String, dynamic>)["role"] as String? ?? "";
            counts[role] = (counts[role] ?? 0) + 1;
          }
        }

        return LayoutBuilder(
          builder: (context, constraints) {
            final isMobile = constraints.maxWidth < 600;
            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      isMobile ? 20 : 32,
                      isMobile ? 28 : 36,
                      isMobile ? 20 : 32,
                      0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "User Directory",
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: _textPrimary,
                            fontFamily: 'Georgia',
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "Select a role to view its members",
                          style: const TextStyle(
                            fontSize: 14,
                            color: _textSecondary,
                          ),
                        ),
                        const SizedBox(height: 28),
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: isMobile ? 20 : 32),
                  sliver: isMobile
                      ? SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (ctx, i) => Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: _RoleCardMobile(
                                config: _roles[i],
                                count: counts[_roles[i].role] ?? 0,
                                onTap: () => _selectRole(_roles[i]),
                              ),
                            ),
                            childCount: _roles.length,
                          ),
                        )
                      : SliverGrid(
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 3,
                                mainAxisSpacing: 16,
                                crossAxisSpacing: 16,
                                childAspectRatio: 1.1,
                              ),
                          delegate: SliverChildBuilderDelegate(
                            (ctx, i) => _RoleCardWeb(
                              config: _roles[i],
                              count: counts[_roles[i].role] ?? 0,
                              onTap: () => _selectRole(_roles[i]),
                            ),
                            childCount: _roles.length,
                          ),
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ── User List ──────────────────────────────────────────────────────────────
  Widget _buildUserList() {
    final cfg = _selected!;
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 640;
        return Column(
          children: [
            _buildListHeader(cfg, isMobile),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection("users")
                    .where("role", isEqualTo: cfg.role)
                    .snapshots(),
                builder: (context, snap) {
                  if (!snap.hasData) {
                    return Center(
                      child: CircularProgressIndicator(color: cfg.color),
                    );
                  }

                  final users = snap.data!.docs.where((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    final name = (data["name"] ?? "").toString().toLowerCase();
                    final email = (data["email"] ?? "")
                        .toString()
                        .toLowerCase();
                    final area = (data["area"] ?? "").toString().toLowerCase();
                    final matchSearch =
                        name.contains(_search) || email.contains(_search);
                    final matchArea =
                        cfg.role != "Officer" ||
                        _areaFilter.isEmpty ||
                        area.contains(_areaFilter);
                    return matchSearch && matchArea;
                  }).toList();

                  if (users.isEmpty) {
                    return _buildEmpty(cfg);
                  }

                  if (isMobile) {
                    return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                      itemCount: users.length,
                      itemBuilder: (ctx, i) => _UserListTile(
                        data: users[i].data() as Map<String, dynamic>,
                        config: cfg,
                        index: i,
                      ),
                    );
                  }

                  // Web: responsive grid
                  final crossCount = constraints.maxWidth > 1200 ? 3 : 2;
                  return GridView.builder(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossCount,
                      mainAxisSpacing: 14,
                      crossAxisSpacing: 14,
                      childAspectRatio: cfg.role == "Officer" ? 2.2 : 2.4,
                    ),
                    itemCount: users.length,
                    itemBuilder: (ctx, i) => _UserGridCard(
                      data: users[i].data() as Map<String, dynamic>,
                      config: cfg,
                      index: i,
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildListHeader(_RoleConfig cfg, bool isMobile) {
    return Container(
      color: _surface,
      padding: EdgeInsets.fromLTRB(
        isMobile ? 16 : 24,
        16,
        isMobile ? 16 : 24,
        16,
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Back
              GestureDetector(
                onTap: _back,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: _bg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: _border),
                  ),
                  child: const Icon(
                    Icons.arrow_back_rounded,
                    size: 18,
                    color: _textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Role icon + title
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: cfg.lightColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(cfg.icon, color: cfg.color, size: 18),
              ),
              const SizedBox(width: 10),
              Text(
                cfg.label,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: _textPrimary,
                  fontFamily: 'Georgia',
                ),
              ),
              const Spacer(),
              // Search
              if (!isMobile) ...[
                _SearchField(
                  width: 220,
                  hint: "Search name or email",
                  icon: Icons.search_rounded,
                  onChanged: (v) => setState(() => _search = v.toLowerCase()),
                ),
                if (cfg.role == "Officer") ...[
                  const SizedBox(width: 10),
                  _SearchField(
                    width: 180,
                    hint: "Filter by area",
                    icon: Icons.location_on_outlined,
                    onChanged: (v) =>
                        setState(() => _areaFilter = v.toLowerCase()),
                  ),
                ],
              ],
            ],
          ),
          // Mobile search row
          if (isMobile) ...[
            const SizedBox(height: 12),
            _SearchField(
              width: double.infinity,
              hint: "Search name or email",
              icon: Icons.search_rounded,
              onChanged: (v) => setState(() => _search = v.toLowerCase()),
            ),
            if (cfg.role == "Officer") ...[
              const SizedBox(height: 8),
              _SearchField(
                width: double.infinity,
                hint: "Filter by area",
                icon: Icons.location_on_outlined,
                onChanged: (v) => setState(() => _areaFilter = v.toLowerCase()),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildEmpty(_RoleConfig cfg) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: cfg.lightColor,
              shape: BoxShape.circle,
            ),
            child: Icon(cfg.icon, color: cfg.color, size: 36),
          ),
          const SizedBox(height: 16),
          Text(
            "No ${cfg.label} found",
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: _textPrimary,
              fontFamily: 'Georgia',
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _search.isNotEmpty
                ? "Try a different search term"
                : "No users in this category yet",
            style: const TextStyle(fontSize: 13, color: _textSecondary),
          ),
        ],
      ),
    );
  }
}

// ─── ROLE CARD — WEB ─────────────────────────────────────────────────────────
class _RoleCardWeb extends StatefulWidget {
  final _RoleConfig config;
  final int count;
  final VoidCallback onTap;
  const _RoleCardWeb({
    required this.config,
    required this.count,
    required this.onTap,
  });

  @override
  State<_RoleCardWeb> createState() => _RoleCardWebState();
}

class _RoleCardWebState extends State<_RoleCardWeb> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final cfg = widget.config;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            color: _hovered ? cfg.color : _surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: _hovered ? cfg.color : _border,
              width: _hovered ? 0 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: _hovered
                    ? cfg.color.withOpacity(0.25)
                    : Colors.black.withOpacity(0.05),
                blurRadius: _hovered ? 24 : 10,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          padding: const EdgeInsets.all(28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _hovered
                          ? Colors.white.withOpacity(0.2)
                          : cfg.lightColor,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      cfg.icon,
                      color: _hovered ? Colors.white : cfg.color,
                      size: 28,
                    ),
                  ),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: _hovered
                          ? Colors.white.withOpacity(0.2)
                          : cfg.lightColor,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      "${widget.count}",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: _hovered ? Colors.white : cfg.color,
                      ),
                    ),
                  ),
                ],
              ),
              const Spacer(),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 200),
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: _hovered ? Colors.white : _textPrimary,
                  fontFamily: 'Georgia',
                ),
                child: Text(cfg.label),
              ),
              const SizedBox(height: 4),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 200),
                style: TextStyle(
                  fontSize: 13,
                  color: _hovered
                      ? Colors.white.withOpacity(0.75)
                      : _textSecondary,
                ),
                child: Text(cfg.subtitle),
              ),
              const SizedBox(height: 14),
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: _hovered
                      ? Colors.white.withOpacity(0.2)
                      : cfg.lightColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      "View all",
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _hovered ? Colors.white : cfg.color,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 13,
                      color: _hovered ? Colors.white : cfg.color,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── ROLE CARD — MOBILE ───────────────────────────────────────────────────────
class _RoleCardMobile extends StatelessWidget {
  final _RoleConfig config;
  final int count;
  final VoidCallback onTap;
  const _RoleCardMobile({
    required this.config,
    required this.count,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cfg = config;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: cfg.lightColor,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(cfg.icon, color: cfg.color, size: 26),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    cfg.label,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: _textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    cfg.subtitle,
                    style: const TextStyle(fontSize: 12, color: _textSecondary),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: cfg.lightColor,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                "$count",
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: cfg.color,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Icon(Icons.chevron_right_rounded, color: _textSecondary, size: 22),
          ],
        ),
      ),
    );
  }
}

// ─── USER GRID CARD (Web) ─────────────────────────────────────────────────────
class _UserGridCard extends StatefulWidget {
  final Map<String, dynamic> data;
  final _RoleConfig config;
  final int index;
  const _UserGridCard({
    required this.data,
    required this.config,
    required this.index,
  });

  @override
  State<_UserGridCard> createState() => _UserGridCardState();
}

class _UserGridCardState extends State<_UserGridCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _fade;
  late Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 300 + widget.index * 50),
    )..forward();
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.1),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  String get _initials {
    final name = widget.data["name"] as String? ?? "";
    final parts = name.trim().split(" ");
    if (parts.length >= 2) {
      return "${parts[0][0]}${parts[1][0]}".toUpperCase();
    }
    return name.isNotEmpty ? name[0].toUpperCase() : "?";
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final cfg = widget.config;
    final isOfficer = cfg.role == "Officer";
    final isDriver = cfg.role == "Truck Driver";

    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(
        position: _slide,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Avatar
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: cfg.lightColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: cfg.midColor),
                ),
                child: Center(
                  child: Text(
                    _initials,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: cfg.color,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      d["name"] ?? "",
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: _textPrimary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      d["email"] ?? "",
                      style: const TextStyle(
                        fontSize: 12,
                        color: _textSecondary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        if (isOfficer && d["employeeId"] != null)
                          _InfoPill(
                            Icons.tag_rounded,
                            "ID: ${d["employeeId"]}",
                            cfg.color,
                            cfg.lightColor,
                          ),
                        if (isOfficer && d["area"] != null)
                          _InfoPill(
                            Icons.location_on_outlined,
                            d["area"],
                            cfg.color,
                            cfg.lightColor,
                          ),
                        if (isDriver && d["licenseNumber"] != null)
                          _InfoPill(
                            Icons.credit_card_outlined,
                            d["licenseNumber"],
                            cfg.color,
                            cfg.lightColor,
                          ),
                        if (isDriver && d["vehicleNumber"] != null)
                          _InfoPill(
                            Icons.local_shipping_outlined,
                            d["vehicleNumber"],
                            cfg.color,
                            cfg.lightColor,
                          ),
                        if (!isOfficer && !isDriver && d["location"] != null)
                          _InfoPill(
                            Icons.home_outlined,
                            d["location"],
                            cfg.color,
                            cfg.lightColor,
                          ),
                        if (d["phone"] != null)
                          _InfoPill(
                            Icons.phone_outlined,
                            d["phone"],
                            cfg.color,
                            cfg.lightColor,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── USER LIST TILE (Mobile) ──────────────────────────────────────────────────
class _UserListTile extends StatelessWidget {
  final Map<String, dynamic> data;
  final _RoleConfig config;
  final int index;
  const _UserListTile({
    required this.data,
    required this.config,
    required this.index,
  });

  String get _initials {
    final name = data["name"] as String? ?? "";
    final parts = name.trim().split(" ");
    if (parts.length >= 2) {
      return "${parts[0][0]}${parts[1][0]}".toUpperCase();
    }
    return name.isNotEmpty ? name[0].toUpperCase() : "?";
  }

  @override
  Widget build(BuildContext context) {
    final cfg = config;
    final isOfficer = cfg.role == "Officer";
    final isDriver = cfg.role == "Truck Driver";

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Avatar
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: cfg.lightColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: cfg.midColor),
            ),
            child: Center(
              child: Text(
                _initials,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: cfg.color,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  data["name"] ?? "",
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: _textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  data["email"] ?? "",
                  style: const TextStyle(fontSize: 12, color: _textSecondary),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    if (isOfficer && data["employeeId"] != null)
                      _InfoPill(
                        Icons.tag_rounded,
                        "ID: ${data["employeeId"]}",
                        cfg.color,
                        cfg.lightColor,
                      ),
                    if (isOfficer && data["area"] != null)
                      _InfoPill(
                        Icons.location_on_outlined,
                        data["area"],
                        cfg.color,
                        cfg.lightColor,
                      ),
                    if (isDriver && data["licenseNumber"] != null)
                      _InfoPill(
                        Icons.credit_card_outlined,
                        data["licenseNumber"],
                        cfg.color,
                        cfg.lightColor,
                      ),
                    if (isDriver && data["vehicleNumber"] != null)
                      _InfoPill(
                        Icons.local_shipping_outlined,
                        data["vehicleNumber"],
                        cfg.color,
                        cfg.lightColor,
                      ),
                    if (!isOfficer && !isDriver && data["location"] != null)
                      _InfoPill(
                        Icons.home_outlined,
                        data["location"],
                        cfg.color,
                        cfg.lightColor,
                      ),
                    if (data["phone"] != null)
                      _InfoPill(
                        Icons.phone_outlined,
                        data["phone"],
                        cfg.color,
                        cfg.lightColor,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── INFO PILL ────────────────────────────────────────────────────────────────
class _InfoPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final Color bgColor;
  const _InfoPill(this.icon, this.label, this.color, this.bgColor);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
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
      ),
    );
  }
}

// ─── SEARCH FIELD ─────────────────────────────────────────────────────────────
class _SearchField extends StatelessWidget {
  final double width;
  final String hint;
  final IconData icon;
  final ValueChanged<String> onChanged;
  const _SearchField({
    required this.width,
    required this.hint,
    required this.icon,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: TextField(
        onChanged: onChanged,
        style: const TextStyle(fontSize: 13, color: _textPrimary),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(fontSize: 13, color: _textSecondary),
          prefixIcon: Icon(icon, size: 17, color: _textSecondary),
          filled: true,
          fillColor: _bg,
          contentPadding: const EdgeInsets.symmetric(
            vertical: 10,
            horizontal: 14,
          ),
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
            borderSide: const BorderSide(color: _officerColor, width: 1.5),
          ),
        ),
      ),
    );
  }
}
