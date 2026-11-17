import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../admin_service.dart';
import '../auth_service.dart';
import 'admin_performance_service.dart';
import 'admin_management_forms.dart';

class AdminDashboard extends StatefulWidget {
  final Map<String, dynamic> profile;

  const AdminDashboard({
    super.key,
    required this.profile,
  });

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  final AdminService _adminService = AdminService();
  final AdminPerformanceService _performanceService =
      AdminPerformanceService();
  final AuthService _authService = AuthService();

  int _selectedIndex = 0;

  String? _selectedGameId;
  String? _selectedGameName;

  final List<String> _menuItems = [
    'Dashboard',
    'Caretakers',
    'Children',
    'Parents',
    'Games',
    'Analytics',
  ];

  final List<IconData> _menuIcons = [
    Icons.dashboard_outlined,
    Icons.medical_services_outlined,
    Icons.child_care_outlined,
    Icons.family_restroom,
    Icons.sports_esports_outlined,
    Icons.analytics_outlined,
  ];

  bool _isMobile(BuildContext context) {
    return MediaQuery.sizeOf(context).width < 700;
  }

  @override
  Widget build(BuildContext context) {
    final bool mobile = _isMobile(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FC),

      // -------------------------------------------------------
      // MOBILE DRAWER
      // -------------------------------------------------------
      drawer: mobile
          ? Drawer(
              width: 285,
              child: _buildSidebar(
                isDrawer: true,
              ),
            )
          : null,

      // -------------------------------------------------------
      // MOBILE APP BAR
      // -------------------------------------------------------
      appBar: mobile
          ? AppBar(
              backgroundColor: Colors.white,
              elevation: 0,
              surfaceTintColor: Colors.white,
              iconTheme: const IconThemeData(
                color: Colors.black87,
              ),
              title: const Text(
                'ATL',
                style: TextStyle(
                  color: Colors.black87,
                  fontWeight: FontWeight.bold,
                ),
              ),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 14),
                  child: CircleAvatar(
                    radius: 18,
                    child: Text(
                      _initials(
                        widget.profile['name']?.toString() ??
                            'Admin',
                      ),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            )
          : null,

      body: mobile
          ? _buildMainContent()
          : Row(
              children: [
                _buildSidebar(),
                Expanded(
                  child: _buildMainContent(),
                ),
              ],
            ),
    );
  }

  // =========================================================
  // SIDEBAR / DRAWER
  // =========================================================

  Widget _buildSidebar({
    bool isDrawer = false,
  }) {
    return Container(
      width: isDrawer ? double.infinity : 245,
      color: Colors.white,
      child: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 25),

            // -------------------------------------------------
            // LOGO
            // -------------------------------------------------

            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 22,
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFF3F6FF5),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.menu_book,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'ATL',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 40),

            // -------------------------------------------------
            // MENU
            // -------------------------------------------------

            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                ),
                itemCount: _menuItems.length,
                itemBuilder: (context, index) {
                  return _buildMenuItem(index);
                },
              ),
            ),

            const Divider(),

            // -------------------------------------------------
            // LOGOUT
            // -------------------------------------------------

            Padding(
              padding: const EdgeInsets.all(16),
              child: ListTile(
                leading: const Icon(
                  Icons.logout,
                ),
                title: const Text(
                  'Logout',
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                onTap: _logout,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuItem(int index) {
    final bool selected = _selectedIndex == index;

    return Padding(
      padding: const EdgeInsets.only(
        bottom: 5,
      ),
      child: ListTile(
        selected: selected,
        selectedTileColor: const Color(0xFFEAF0FF),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        leading: Icon(
          _menuIcons[index],
          color: selected
              ? const Color(0xFF3F6FF5)
              : Colors.black54,
        ),
        title: Text(
          _menuItems[index],
          style: TextStyle(
            fontWeight: selected
                ? FontWeight.bold
                : FontWeight.normal,
            color: selected
                ? const Color(0xFF315EDC)
                : Colors.black87,
          ),
        ),
        onTap: () {
          setState(() {
            _selectedIndex = index;
          });

          // Close drawer on mobile.
          if (_isMobile(context)) {
            Navigator.of(context).pop();
          }
        },
      ),
    );
  }

  // =========================================================
  // MAIN CONTENT
  // =========================================================

  Widget _buildMainContent() {
    switch (_selectedIndex) {
      case 1:
        return _buildCaretakersPage();

      case 2:
        return _buildChildrenPage();

      case 3:
        return _buildParentsPage();

      case 4:
        return _buildGamesPage();

      case 5:
        return _buildAnalyticsPage();

      default:
        return _buildDashboardPage();
    }
  }

  // =========================================================
  // ADMIN DASHBOARD
  // =========================================================

  Widget _buildDashboardPage() {
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: _isMobile(context) ? 18 : 30,
          vertical: _isMobile(context) ? 20 : 30,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(
              'Admin Dashboard',
              'Overview of your ATL learning system',
            ),

            const SizedBox(height: 25),

             _buildLiveOverview(),

            const SizedBox(height: 30),

            const Text(
              'Quick Overview',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 15),

            _overviewCard(
              Icons.people_outline,
              'Manage Caretakers',
              'View caretakers and their assigned children.',
              1,
            ),

            _overviewCard(
              Icons.child_care_outlined,
              'Manage Children',
              'View children and their assignments.',
              2,
            ),

            _overviewCard(
              Icons.family_restroom,
              'Manage Parents',
              'View parent accounts and access.',
              3,
            ),

            _overviewCard(
              Icons.analytics_outlined,
              'Performance Analytics',
              'Review learning performance and trends.',
              5,
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // STAT CARDS
  // =========================================================

  Widget _buildChildrenStat() {
    return StreamBuilder(
      stream: _adminService.getChildren(),
      builder: (context, snapshot) {
        final int count =
            snapshot.hasData ? snapshot.data!.docs.length : 0;

        return _statCard(
          'Children',
          count.toString(),
          Icons.child_care_outlined,
        );
      },
    );
  }

  Widget _buildCaretakersStat() {
    return StreamBuilder(
      stream: _adminService.getCaretakers(),
      builder: (context, snapshot) {
        final int count =
            snapshot.hasData ? snapshot.data!.docs.length : 0;

        return _statCard(
          'Caretakers',
          count.toString(),
          Icons.medical_services_outlined,
        );
      },
    );
  }

  Widget _buildParentsStat() {
    return StreamBuilder(
      stream: _adminService.getParents(),
      builder: (context, snapshot) {
        final int count =
            snapshot.hasData ? snapshot.data!.docs.length : 0;

        return _statCard(
          'Parents',
          count.toString(),
          Icons.family_restroom,
        );
      },
    );
  }

  Widget _statCard(
    String title,
    String value,
    IconData icon,
  ) {
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: const Color(0xFFEAF0FF),
              ),
              child: Icon(
                icon,
                color: const Color(0xFF3F6FF5),
              ),
            ),

            const SizedBox(width: 16),

            Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.black54,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // CARETAKERS
  // =========================================================

  Widget _buildCaretakersPage() {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.all(
          _isMobile(context) ? 18 : 30,
        ),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            _buildHeader(
              'Caretakers',
              'Manage ATL caretakers and their children',
            ),

            const SizedBox(height: 25),

            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: _addCaretaker,
                icon: const Icon(Icons.person_add_alt_1),
                label: const Text('Add caretaker'),
              ),
            ),

            const SizedBox(height: 12),

            Expanded(
              child: StreamBuilder(
                stream: _adminService.getCaretakers(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }

                  if (snapshot.hasError) {
                    return _errorMessage(
                      snapshot.error.toString(),
                    );
                  }

                  if (!snapshot.hasData) {
                    return _emptyMessage(
                      'No caretakers found.',
                    );
                  }

                  final docs = snapshot.data!.docs;

                  if (docs.isEmpty) {
                    return _emptyMessage(
                      'No caretakers found.',
                    );
                  }

                  return ListView.builder(
                    itemCount: docs.length,
                    itemBuilder: (context, index) {
                      final data =
                          docs[index].data()
                              as Map<String, dynamic>;

                      final String name =
                          data['name']?.toString() ??
                              'Unnamed caretaker';

                      final String email =
                          data['email']?.toString() ??
                              'No email';

                      final String status =
                          data['status']?.toString() ??
                              'active';

                      return Card(
                        margin: const EdgeInsets.only(
                          bottom: 12,
                        ),
                        elevation: 0,
                        child: ListTile(
                          contentPadding:
                              const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 8,
                          ),
                          leading: const CircleAvatar(
                            child: Icon(
                              Icons
                                  .medical_services_outlined,
                            ),
                          ),
                          title: Text(
                            name,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          subtitle: Text(email),
                          trailing: _caretakerTrailing(
                            status,
                          ),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    CaretakerDetailsPage(
                                  caretakerId:
                                      docs[index].id,
                                  caretakerName: name,
                                  caretakerEmail: email,
                                  caretakerStatus:
                                      status,
                                ),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

      Future<void> _addCaretaker() async {
        final created = await showCaretakerFormDialog(
          context,
          onSave: (name, email, password) async {
            await _adminService.createCaretakerAccount(
              name: name,
              email: email,
              password: password ?? '',
            );
          },
        );

        if (created == true && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Caretaker account created.')),
          );
        }
      }

      Future<void> _addChild() async {
        final created = await showChildFormDialog(
          context,
          onSave: (name, dateOfBirth, caretakerId) async {
            await _adminService.addChild(
              name: name,
              dateOfBirth: dateOfBirth.isEmpty ? null : dateOfBirth,
              caretakerId: caretakerId,
            );
          },
        );

        if (created == true && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Child profile added.')),
          );
        }
      }

      Widget _caretakerTrailing(String status) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _statusChip(status),
        const SizedBox(width: 10),
        const Icon(
          Icons.chevron_right,
        ),
      ],
    );
  }

  // =========================================================
  // CHILDREN
  // =========================================================

  Widget _buildChildrenPage() {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.all(
          _isMobile(context) ? 18 : 30,
        ),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            _buildHeader(
              'Children',
              'Manage children and assignments',
            ),

            const SizedBox(height: 25),

            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: _addChild,
                icon: const Icon(Icons.person_add_alt_1),
                label: const Text('Add child'),
              ),
            ),

            const SizedBox(height: 12),

            Expanded(
              child: StreamBuilder(
                stream: _adminService.getChildren(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }

                  if (snapshot.hasError) {
                    return _errorMessage(
                      snapshot.error.toString(),
                    );
                  }

                  if (!snapshot.hasData) {
                    return _emptyMessage(
                      'No children found.',
                    );
                  }

                  final docs = snapshot.data!.docs;

                  if (docs.isEmpty) {
                    return _emptyMessage(
                      'No children found.',
                    );
                  }

                  return ListView.builder(
                    itemCount: docs.length,
                    itemBuilder: (context, index) {
                      final data =
                          docs[index].data()
                              as Map<String, dynamic>;

                      final String name =
                          data['name']?.toString() ??
                              'Unnamed child';

                      return Card(
                        margin: const EdgeInsets.only(
                          bottom: 12,
                        ),
                        elevation: 0,
                        child: ListTile(
                          leading: const CircleAvatar(
                            child: Icon(
                              Icons.child_care_outlined,
                            ),
                          ),
                          title: Text(
                            name,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          subtitle: Text(
                            'Status: '
                            '${data['status'] ?? 'active'}',
                          ),
                          trailing: const Icon(
                            Icons.chevron_right,
                          ),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    AdminChildDetailsPage(
                                  childId: docs[index].id,
                                  childName: name,
                                  childData: data,
                                ),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // PARENTS
  // =========================================================

  Widget _buildParentsPage() {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.all(
          _isMobile(context) ? 18 : 30,
        ),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            _buildHeader(
              'Parents',
              'View registered parents',
            ),

            const SizedBox(height: 25),

            Expanded(
              child: StreamBuilder(
                stream: _adminService.getParents(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }

                  if (snapshot.hasError) {
                    return _errorMessage(
                      snapshot.error.toString(),
                    );
                  }

                  if (!snapshot.hasData) {
                    return _emptyMessage(
                      'No parents found.',
                    );
                  }

                  final docs = snapshot.data!.docs;

                  if (docs.isEmpty) {
                    return _emptyMessage(
                      'No parents found.',
                    );
                  }

                  return ListView.builder(
                    itemCount: docs.length,
                    itemBuilder: (context, index) {
                      final data =
                          docs[index].data()
                              as Map<String, dynamic>;

                      return Card(
                        margin: const EdgeInsets.only(
                          bottom: 12,
                        ),
                        elevation: 0,
                        child: ListTile(
                          leading: const CircleAvatar(
                            child: Icon(
                              Icons.family_restroom,
                            ),
                          ),
                          title: Text(
                            data['name']?.toString() ??
                                'Unnamed parent',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          subtitle: Text(
                            data['email']?.toString() ??
                                'No email',
                          ),
                          trailing: _statusChip(
                            data['status']?.toString() ??
                                'active',
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // GAMES
  // =========================================================

  Widget _buildGamesPage() {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.all(
          _isMobile(context) ? 18 : 30,
        ),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            _buildHeader(
              'Games',
              'Available ATL learning games',
            ),

            const SizedBox(height: 25),

            if (_selectedGameId != null)
              Card(
                elevation: 0,
                child: ListTile(
                  leading: const Icon(
                    Icons.check_circle,
                    color: Color(0xFF3F6FF5),
                  ),
                  title: const Text(
                    'Selected Game',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: Text(
                    _selectedGameName ?? '',
                  ),
                  trailing: TextButton(
                    onPressed: () {
                      setState(() {
                        _selectedGameId = null;
                        _selectedGameName = null;
                      });
                    },
                    child: const Text('Clear'),
                  ),
                ),
              ),

            if (_selectedGameId != null)
              const SizedBox(height: 12),

            Expanded(
              child: StreamBuilder(
                stream: _adminService.getGames(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }

                  if (snapshot.hasError) {
                    return _errorMessage(
                      snapshot.error.toString(),
                    );
                  }

                  if (!snapshot.hasData) {
                    return _emptyMessage(
                      'No games found.',
                    );
                  }

                  final docs = snapshot.data!.docs;

                  if (docs.isEmpty) {
                    return _emptyMessage(
                      'No games available yet.',
                    );
                  }

                  return LayoutBuilder(
                    builder: (context, constraints) {
                      final double width =
                          constraints.maxWidth;

                      int columns;

                      if (width >= 1000) {
                        columns = 3;
                      } else if (width >= 600) {
                        columns = 2;
                      } else {
                        columns = 1;
                      }

                      final double spacing = 16;

                      final double itemWidth =
                          columns == 1
                              ? width
                              : (width -
                                      spacing *
                                          (columns - 1)) /
                                  columns;

                      return SingleChildScrollView(
                        child: Wrap(
                          spacing: spacing,
                          runSpacing: spacing,
                          children: [
                            for (int index = 0;
                                index < docs.length;
                                index++)
                              SizedBox(
                                width: itemWidth,
                                child: _buildGameItem(
                                  docs[index],
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGameItem(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final Map<String, dynamic> data = document.data();

    final String gameId = document.id;

    final String gameName =
        data['name']?.toString() ?? 'Game';

    final String description =
        data['description']?.toString() ?? '';

    final bool isSelected =
        _selectedGameId == gameId;

    return Card(
      elevation: isSelected ? 3 : 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isSelected
              ? const Color(0xFF3F6FF5)
              : Colors.transparent,
          width: isSelected ? 2 : 0,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          setState(() {
            _selectedGameId = gameId;
            _selectedGameName = gameName;
          });

          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AdminGameAnalyticsPage(
                gameId: gameId,
                gameName: gameName,
              ),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? const Color(0xFF3F6FF5)
                          : const Color(0xFFEAF0FF),
                      borderRadius:
                          BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.sports_esports_outlined,
                      color: isSelected
                          ? Colors.white
                          : const Color(0xFF3F6FF5),
                      size: 28,
                    ),
                  ),

                  const Spacer(),

                  if (isSelected)
                    const Icon(
                      Icons.check_circle,
                      color: Color(0xFF3F6FF5),
                      size: 26,
                    ),
                ],
              ),

              const SizedBox(height: 18),

              Text(
                gameName,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 7),

              Text(
                description.isEmpty
                    ? 'No description available.'
                    : description,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.black54,
                  height: 1.4,
                ),
              ),

              const SizedBox(height: 15),

              Text(
                isSelected
                    ? 'Selected'
                    : 'Tap to select',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isSelected
                      ? const Color(0xFF3F6FF5)
                      : Colors.black45,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =========================================================
  // ANALYTICS
  // =========================================================

  Widget _buildAnalyticsPage() {
    return _buildLiveAnalytics();
  }

  // =========================================================
  // HEADER
  // =========================================================

  Widget _buildHeader(
    String title,
    String subtitle,
  ) {
    final String adminName =
        widget.profile['name']?.toString() ?? 'Admin';

    return Row(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: _isMobile(context)
                      ? 24
                      : 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                style: const TextStyle(
                  color: Colors.black54,
                ),
              ),
            ],
          ),
        ),

        if (!_isMobile(context))
          CircleAvatar(
            radius: 22,
            child: Text(
              _initials(adminName),
            ),
          ),
      ],
    );
  }

  String _initials(String name) {
    final String cleaned = name.trim();

    if (cleaned.isEmpty) {
      return 'A';
    }

    final List<String> parts =
        cleaned.split(RegExp(r'\s+'));

    if (parts.length == 1) {
      return parts.first
          .substring(
            0,
            parts.first.length > 1 ? 2 : 1,
          )
          .toUpperCase();
    }

    return '${parts.first[0]}${parts.last[0]}'
        .toUpperCase();
  }

  // =========================================================
  // OVERVIEW CARD
  // =========================================================

  Widget _overviewCard(
    IconData icon,
    String title,
    String subtitle,
    int page,
  ) {
    return Card(
      margin: const EdgeInsets.only(
        bottom: 12,
      ),
      elevation: 0,
      child: ListTile(
        contentPadding: const EdgeInsets.all(18),
        leading: Icon(
          icon,
          size: 30,
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(
            top: 5,
          ),
          child: Text(subtitle),
        ),
        trailing: const Icon(
          Icons.chevron_right,
        ),
        onTap: () {
          setState(() {
            _selectedIndex = page;
          });
        },
      ),
    );
  }

  // =========================================================
  // ANALYTICS CARD
  // =========================================================

  Widget _analyticsCard(
    IconData icon,
    String title,
    String description,
  ) {
    return Card(
      margin: const EdgeInsets.only(
        bottom: 15,
      ),
      elevation: 0,
      child: ListTile(
        contentPadding: const EdgeInsets.all(18),
        leading: Icon(
          icon,
          size: 32,
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(
            top: 5,
          ),
          child: Text(description),
        ),
        trailing: const Icon(
          Icons.chevron_right,
        ),
      ),
    );
  }

  // =========================================================
  // STATUS CHIP
  // =========================================================

  Widget _statusChip(String status) {
    final bool active =
        status.toLowerCase() == 'active';

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: active
            ? Colors.green.withValues(alpha: 0.12)
            : Colors.grey.withValues(alpha: 0.12),
      ),
      child: Text(
        status,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: active
              ? Colors.green.shade700
              : Colors.grey.shade700,
        ),
      ),
    );
  }

  // =========================================================
  // EMPTY / ERROR
  // =========================================================

  Widget _emptyMessage(String message) {
    return Center(
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Colors.black54,
          fontSize: 16,
        ),
      ),
    );
  }

  Widget _errorMessage(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Text(
          'Unable to load data.\n\n$message',
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  Widget _buildLiveAnalytics() {
    return StreamBuilder<
        QuerySnapshot<Map<String, dynamic>>>(
      stream: _performanceService.getSessions(),
      builder: (context, snapshot) {
        if (snapshot.connectionState ==
            ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (snapshot.hasError) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'Unable to load performance data:\n'
                '${snapshot.error}',
              ),
            ),
          );
        }

        final sessions =
            snapshot.data?.docs ?? [];

        int totalSessions =
            sessions.length;

        int completedSessions = 0;
        int totalAttempts = 0;
        int correctAttempts = 0;
        int wrongAttempts = 0;

        double accuracyTotal = 0;
        int accuracyCount = 0;

        double completionTimeTotal = 0;
        int completionTimeCount = 0;

        for (final session in sessions) {
          final data = session.data();

          if (data['status']?.toString() ==
              'completed') {
            completedSessions++;
          }

          final level =
              data['levelPerformance'];

          if (level is Map) {
            final attempts =
                _toInt(level['totalAttempts']);

            final correct =
                _toInt(level['correctAttempts']);

            final wrong =
                _toInt(level['wrongAttempts']);

            final accuracy =
                _toDouble(level['accuracy']);

            final completion =
                _toDouble(
              level['totalCompletionTime'],
            );

            totalAttempts += attempts;
            correctAttempts += correct;
            wrongAttempts += wrong;

            if (accuracy != null) {
              accuracyTotal += accuracy;
              accuracyCount++;
            }

            if (completion != null) {
              completionTimeTotal +=
                  completion;
              completionTimeCount++;
            }
          }
        }

        final averageAccuracy =
            accuracyCount == 0
                ? 0.0
                : accuracyTotal /
                    accuracyCount;

        final averageCompletion =
            completionTimeCount == 0
                ? 0.0
                : completionTimeTotal /
                    completionTimeCount;

        return _buildAnalyticsCards(
          totalSessions: totalSessions,
          completedSessions:
              completedSessions,
          totalAttempts:
              totalAttempts,
          correctAttempts:
              correctAttempts,
          wrongAttempts:
              wrongAttempts,
          averageAccuracy:
              averageAccuracy,
          averageCompletionTime:
              averageCompletion,
        );
      },
    );
  }

  int _toInt(dynamic value) {
    if (value is num) {
      return value.toInt();
    }

    return int.tryParse(
          value?.toString() ?? '',
        ) ??
        0;
  }

  double? _toDouble(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }

    if (value == null) {
      return null;
    }

    return double.tryParse(
      value.toString(),
    );
  }

  Widget _buildAnalyticsCards({
    required int totalSessions,
    required int completedSessions,
    required int totalAttempts,
    required int correctAttempts,
    required int wrongAttempts,
    required double averageAccuracy,
    required double averageCompletionTime,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        int columns = 2;

        if (constraints.maxWidth >= 1100) {
          columns = 4;
        } else if (constraints.maxWidth >= 700) {
          columns = 3;
        }

        const spacing = 12.0;

        final width =
            (constraints.maxWidth -
                    spacing * (columns - 1)) /
                columns;

        final cards = <Widget>[
          _analyticsValueCard(
            'Total Sessions',
            '$totalSessions',
            Icons.sports_esports_outlined,
          ),
          _analyticsValueCard(
            'Completed',
            '$completedSessions',
            Icons.check_circle_outline,
          ),
          _analyticsValueCard(
            'Accuracy',
            '${averageAccuracy.toStringAsFixed(1)}%',
            Icons.percent,
          ),
          _analyticsValueCard(
            'Attempts',
            '$totalAttempts',
            Icons.touch_app_outlined,
          ),
          _analyticsValueCard(
            'Correct',
            '$correctAttempts',
            Icons.check_circle,
          ),
          _analyticsValueCard(
            'Wrong',
            '$wrongAttempts',
            Icons.cancel_outlined,
          ),
          _analyticsValueCard(
            'Avg. Completion',
            '${averageCompletionTime.toStringAsFixed(1)}s',
            Icons.timer_outlined,
          ),
        ];

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: cards.map(
            (card) {
              return SizedBox(
                width: width,
                child: card,
              );
            },
          ).toList(),
        );
      },
    );
  }

  Widget _analyticsValueCard(
    String title,
    String value,
    IconData icon,
  ) {
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: const Color(0xFFEAF0FF),
                borderRadius:
                    BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: const Color(0xFF3F6FF5),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.black54,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 23,
                      fontWeight:
                          FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLiveOverview() {
    return StreamBuilder<
        QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('children')
          .snapshots(),
      builder: (context, childrenSnapshot) {
        return StreamBuilder<
            QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .where(
                'role',
                isEqualTo: 'caretaker',
              )
              .snapshots(),
          builder: (context, caretakerSnapshot) {
            return StreamBuilder<
                QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .where(
                    'role',
                    isEqualTo: 'parent',
                  )
                  .snapshots(),
              builder: (context, parentSnapshot) {
                return StreamBuilder<
                    QuerySnapshot<
                        Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance
                      .collection('games')
                      .where(
                        'active',
                        isEqualTo: true,
                      )
                      .snapshots(),
                  builder: (context, gameSnapshot) {
                    return StreamBuilder<
                        QuerySnapshot<
                            Map<String, dynamic>>>(
                      stream: FirebaseFirestore
                          .instance
                          .collection('sessions')
                          .snapshots(),
                      builder: (
                        context,
                        sessionSnapshot,
                      ) {
                        if (childrenSnapshot
                                .connectionState ==
                            ConnectionState.waiting ||
                            caretakerSnapshot
                                .connectionState ==
                            ConnectionState.waiting ||
                            parentSnapshot
                                .connectionState ==
                            ConnectionState.waiting ||
                            gameSnapshot
                                .connectionState ==
                            ConnectionState.waiting ||
                            sessionSnapshot
                                .connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                            child:
                                CircularProgressIndicator(),
                          );
                        }

                        final children =
                            childrenSnapshot.data?.docs ??
                                [];

                        final caretakers =
                            caretakerSnapshot.data?.docs ??
                                [];

                        final parents =
                            parentSnapshot.data?.docs ??
                                [];

                        final games =
                            gameSnapshot.data?.docs ??
                                [];

                        final sessions =
                            sessionSnapshot.data?.docs ??
                                [];

                        int completedSessions = 0;
                        int totalAttempts = 0;
                        int correctAttempts = 0;

                        for (final session
                            in sessions) {
                          final data =
                              session.data();

                          if (data['status']
                                  ?.toString() ==
                              'completed') {
                            completedSessions++;
                          }

                          final level =
                              data[
                                  'levelPerformance'];

                          if (level is Map) {
                            totalAttempts +=
                                _toInt(
                              level[
                                  'totalAttempts'],
                            );

                            correctAttempts +=
                                _toInt(
                              level[
                                  'correctAttempts'],
                            );
                          }
                        }

                        final accuracy =
                            totalAttempts == 0
                                ? 0.0
                                : correctAttempts /
                                    totalAttempts *
                                    100;

                        return Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'System Overview',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight:
                                    FontWeight.bold,
                              ),
                            ),

                            const SizedBox(
                              height: 16,
                            ),

                            _buildOverviewStats(
                              children:
                                  children.length,
                              caretakers:
                                  caretakers.length,
                              parents:
                                  parents.length,
                              games:
                                  games.length,
                              sessions:
                                  sessions.length,
                              completedSessions:
                                  completedSessions,
                              accuracy:
                                  accuracy,
                            ),
                          ],
                        );
                      },
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildOverviewStats({
    required int children,
    required int caretakers,
    required int parents,
    required int games,
    required int sessions,
    required int completedSessions,
    required double accuracy,
  }) {
    final cards = <Widget>[
      _overviewStatCard(
        'Children',
        '$children',
        Icons.child_care_outlined,
      ),
      _overviewStatCard(
        'Caretakers',
        '$caretakers',
        Icons.people_outline,
      ),
      _overviewStatCard(
        'Parents',
        '$parents',
        Icons.family_restroom_outlined,
      ),
      _overviewStatCard(
        'Active Games',
        '$games',
        Icons.sports_esports_outlined,
      ),
      _overviewStatCard(
        'Sessions',
        '$sessions',
        Icons.play_circle_outline,
      ),
      _overviewStatCard(
        'Completed',
        '$completedSessions',
        Icons.check_circle_outline,
      ),
      _overviewStatCard(
        'Average Accuracy',
        '${accuracy.toStringAsFixed(1)}%',
        Icons.percent,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        int columns = 2;

        if (constraints.maxWidth >= 1200) {
          columns = 4;
        } else if (constraints.maxWidth >= 800) {
          columns = 3;
        }

        const spacing = 15.0;

        final width =
            (constraints.maxWidth -
                    spacing * (columns - 1)) /
                columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: cards.map(
            (card) {
              return SizedBox(
                width: width,
                child: card,
              );
            },
          ).toList(),
        );
      },
    );
  }

  Widget _overviewStatCard(
    String title,
    String value,
    IconData icon,
  ) {
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: const Color(0xFFEAF0FF),
                borderRadius:
                    BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: const Color(0xFF3F6FF5),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.black54,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight:
                          FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // LOGOUT
  // =========================================================

  Future<void> _logout() async {
    try {
      await _authService.logout();

      if (!mounted) {
        return;
      }

      Navigator.of(context).pushNamedAndRemoveUntil(
        '/',
        (route) => false,
      );
    } catch (e) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Logout failed: $e',
          ),
        ),
      );
    }
  }
}

// ============================================================================
// CARETAKER DETAILS PAGE
// ============================================================================

class CaretakerDetailsPage extends StatelessWidget {
  final String caretakerId;
  final String caretakerName;
  final String caretakerEmail;
  final String caretakerStatus;

  const CaretakerDetailsPage({
    super.key,
    required this.caretakerId,
    required this.caretakerName,
    required this.caretakerEmail,
    required this.caretakerStatus,
  });

  @override
  Widget build(BuildContext context) {
    final AdminService adminService =
        AdminService();

    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FC),
      appBar: AppBar(
        title: const Text('Caretaker Details'),
      ),
      body: Padding(
        padding: EdgeInsets.all(
          MediaQuery.sizeOf(context).width < 700
              ? 16
              : 24,
        ),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            _profileCard(),

            const SizedBox(height: 16),

            _managementActions(context),

            const SizedBox(height: 25),

            const Text(
              'Assigned Children',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'Children currently assigned to this caretaker',
              style: TextStyle(
                color: Colors.black54,
              ),
            ),

            const SizedBox(height: 20),

            Expanded(
              child: StreamBuilder(
                stream: adminService
                    .getChildrenForCaretaker(
                  caretakerId,
                ),
                builder: (context, snapshot) {
                  if (snapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(
                      child:
                          CircularProgressIndicator(),
                    );
                  }

                  if (snapshot.hasError) {
                    return Center(
                      child: Text(
                        'Unable to load children.\n\n'
                        '${snapshot.error}',
                        textAlign: TextAlign.center,
                      ),
                    );
                  }

                  if (!snapshot.hasData ||
                      snapshot.data!.docs.isEmpty) {
                    return const Center(
                      child: Text(
                        'No children are assigned '
                        'to this caretaker.',
                      ),
                    );
                  }

                  final children =
                      snapshot.data!.docs;

                  return ListView.builder(
                    itemCount: children.length,
                    itemBuilder:
                        (context, index) {
                      final child =
                          children[index];

                      final data =
                          child.data()
                              as Map<String, dynamic>;

                      final String childName =
                          data['name']?.toString() ??
                              'Unnamed child';

                      return Card(
                        elevation: 0,
                        margin:
                            const EdgeInsets.only(
                          bottom: 12,
                        ),
                        child: ListTile(
                          contentPadding:
                              const EdgeInsets
                                  .symmetric(
                            horizontal: 18,
                            vertical: 8,
                          ),
                          leading:
                              const CircleAvatar(
                            child: Icon(
                              Icons.child_care,
                            ),
                          ),
                          title: Text(
                            childName,
                            style:
                                const TextStyle(
                              fontWeight:
                                  FontWeight.bold,
                            ),
                          ),
                          subtitle: Text(
                            'Status: '
                            '${data['status'] ?? 'active'}',
                          ),
                          trailing:
                              const Icon(
                            Icons.chevron_right,
                          ),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    AdminChildDetailsPage(
                                  childId:
                                      child.id,
                                  childName:
                                      childName,
                                  childData:
                                      data,
                                ),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _managementActions(BuildContext context) {
    final inactive = caretakerStatus == 'inactive' ||
        caretakerStatus == 'disabled';

    return Wrap(
      spacing: 10,
      runSpacing: 8,
      children: [
        OutlinedButton.icon(
          onPressed: () => _editCaretaker(context),
          icon: const Icon(Icons.edit_outlined),
          label: const Text('Edit name'),
        ),
        FilledButton.tonalIcon(
          onPressed: () => _setCaretakerActive(context, active: inactive),
          icon: Icon(inactive ? Icons.refresh : Icons.person_off_outlined),
          label: Text(inactive ? 'Reactivate' : 'Deactivate'),
        ),
      ],
    );
  }

  Future<void> _editCaretaker(BuildContext context) async {
    final saved = await showCaretakerFormDialog(
      context,
      initialData: {'name': caretakerName, 'email': caretakerEmail},
      onSave: (name, _, __) => AdminService().updateCaretakerName(
        caretakerId: caretakerId,
        name: name,
      ),
    );

    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Caretaker profile updated.')),
      );
      Navigator.of(context).pop();
    }
  }

  Future<void> _setCaretakerActive(
    BuildContext context, {
    required bool active,
  }) async {
    final confirmed = await confirmAdminAction(
      context,
      title: active ? 'Reactivate caretaker?' : 'Deactivate caretaker?',
      message: active
          ? 'This will allow the caretaker to sign in again.'
          : 'Assigned children must be reassigned or unassigned first. Historical sessions will be preserved.',
      confirmLabel: active ? 'Reactivate' : 'Deactivate',
    );

    if (!confirmed || !context.mounted) return;

    try {
      await AdminService().setCaretakerActive(
        caretakerId: caretakerId,
        active: active,
      );

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            active ? 'Caretaker reactivated.' : 'Caretaker deactivated.',
          ),
        ),
      );
      Navigator.of(context).pop();
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to update caretaker: $error')),
      );
    }
  }

  Widget _profileCard() {
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Row(
          children: [
            const CircleAvatar(
              radius: 34,
              child: Icon(
                Icons.medical_services_outlined,
                size: 30,
              ),
            ),

            const SizedBox(width: 18),

            Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Text(
                    caretakerName,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 5),

                  Text(
                    caretakerEmail,
                    overflow:
                        TextOverflow.ellipsis,
                  ),

                  const SizedBox(height: 8),

                  Text(
                    'Status: $caretakerStatus',
                    style:
                        const TextStyle(
                      color: Colors.black54,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// CHILD DETAILS PAGE
// ============================================================================

class AdminChildDetailsPage extends StatelessWidget {
  final String childId;
  final String childName;
  final Map<String, dynamic> childData;

  const AdminChildDetailsPage({
    super.key,
    required this.childId,
    required this.childName,
    required this.childData,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FC),
      appBar: AppBar(
        title: const Text('Child Details'),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(
          MediaQuery.sizeOf(context).width < 700
              ? 16
              : 24,
        ),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            _childProfileCard(),

            const SizedBox(height: 16),

            _managementActions(context),

            const SizedBox(height: 25),

            const Text(
              'Games',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 15),

           _gameCard(
              context,
              'Pattern Matching',
              'View pattern matching performance',
              'pattern_matching',
            ),

            _gameCard(
              context,
              'Memory Game',
              'View memory game performance',
              'memory_game',
            ),

            _gameCard(
              context,
              'All Games',
              'View overall performance across games',
              'all_games',
            ),
          ],
        ),
      ),
    );
  }

  Widget _managementActions(BuildContext context) {
    final active = childData['status']?.toString() != 'inactive';

    return Wrap(
      spacing: 10,
      runSpacing: 8,
      children: [
        OutlinedButton.icon(
          onPressed: () => _editChild(context),
          icon: const Icon(Icons.edit_outlined),
          label: const Text('Edit child'),
        ),
        FilledButton.tonalIcon(
          onPressed: () => _setChildActive(context, active: !active),
          icon: Icon(
            active ? Icons.archive_outlined : Icons.unarchive_outlined,
          ),
          label: Text(active ? 'Archive child' : 'Restore child'),
        ),
      ],
    );
  }

  Future<void> _editChild(BuildContext context) async {
    final saved = await showChildFormDialog(
      context,
      initialData: childData,
      onSave: (name, dateOfBirth, caretakerId) => AdminService().updateChild(
        childId: childId,
        name: name,
        dateOfBirth: dateOfBirth.isEmpty ? null : dateOfBirth,
        clearDateOfBirth: dateOfBirth.isEmpty,
        caretakerId: caretakerId,
        clearCaretaker: caretakerId == null,
      ),
    );

    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Child profile updated.')),
      );
      Navigator.of(context).pop();
    }
  }

  Future<void> _setChildActive(
    BuildContext context, {
    required bool active,
  }) async {
    final confirmed = await confirmAdminAction(
      context,
      title: active ? 'Restore child?' : 'Archive child?',
      message: active
          ? 'This will mark the child profile as active again.'
          : 'The profile will be marked inactive. Historical sessions and performance data will be kept.',
      confirmLabel: active ? 'Restore' : 'Archive',
    );

    if (!confirmed || !context.mounted) return;

    try {
      final service = AdminService();
      if (active) {
        await service.updateChild(childId: childId, status: 'active');
      } else {
        await service.deleteChild(childId);
      }

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            active ? 'Child profile restored.' : 'Child profile archived.',
          ),
        ),
      );
      Navigator.of(context).pop();
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to update child: $error')),
      );
    }
  }

  Widget _childProfileCard() {
    final String status =
        childData['status']?.toString() ??
            'active';

    final String caretakerId =
        childData['caretakerId']?.toString() ??
            'Not assigned';

    final String parentId =
        childData['parentId']?.toString() ??
            'Not assigned';

    final String dateOfBirth =
        childData['dateOfBirth']?.toString() ??
            'Not provided';

    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const CircleAvatar(
              radius: 42,
              child: Icon(
                Icons.child_care,
                size: 40,
              ),
            ),

            const SizedBox(height: 15),

            Text(
              childName,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 20),

            _detailRow(
              'Child ID',
              childId,
            ),

            _detailRow(
              'Date of Birth',
              dateOfBirth,
            ),

            _detailRow(
              'Caretaker',
              caretakerId,
            ),

            _detailRow(
              'Parent',
              parentId,
            ),

            _detailRow(
              'Status',
              status,
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(
    String title,
    String value,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 8,
      ),
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              title,
              style: const TextStyle(
                color: Colors.black54,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),

          Expanded(
            child: Text(
              value,
            ),
          ),
        ],
      ),
    );
  }

  Widget _gameCard(
    BuildContext context,
    String title,
    String subtitle,
    String gameId,
  ) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(
        bottom: 12,
      ),
      child: ListTile(
        contentPadding:
            const EdgeInsets.all(18),
        leading: const CircleAvatar(
          child: Icon(
            Icons.sports_esports_outlined,
          ),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(
          Icons.chevron_right,
        ),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AdminGameAnalyticsPage(
                childId: childId,
                childName: childName,
                gameId: gameId,
                gameName: title,
              ),
            ),
          );
        },
      ),
    );
  }
}

class AdminGameAnalyticsPage extends StatefulWidget {
  final String? childId;
  final String? childName;
  final String gameId;
  final String gameName;

  const AdminGameAnalyticsPage({
    super.key,
    this.childId,
    this.childName,
    required this.gameId,
    required this.gameName,
  });

  @override
  State<AdminGameAnalyticsPage> createState() =>
      _AdminGameAnalyticsPageState();
}

class _AdminGameAnalyticsPageState
    extends State<AdminGameAnalyticsPage> {

  final AdminService _adminService =
      AdminService();

  @override
  Widget build(BuildContext context) {
    final mobile =
        MediaQuery.sizeOf(context).width < 700;

    return Scaffold(
      backgroundColor:
          const Color(0xFFF6F8FC),
      appBar: AppBar(
        title: Text(
          'Game Analytics',
        ),
      ),
      body: Padding(
        padding: EdgeInsets.all(
          mobile ? 16 : 30,
        ),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            // =================================================
            // SELECTED GAME
            // =================================================

            Card(
              elevation: 0,
              child: Padding(
                padding:
                    const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration:
                          BoxDecoration(
                        color:
                            const Color(
                          0xFFEAF0FF,
                        ),
                        borderRadius:
                            BorderRadius.circular(
                          14,
                        ),
                      ),
                      child: const Icon(
                        Icons
                            .sports_esports_outlined,
                        color:
                            Color(0xFF3F6FF5),
                        size: 28,
                      ),
                    ),
                    const SizedBox(
                      width: 15,
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment
                                .start,
                        children: [
                          const Text(
                            'Selected Game',
                            style: TextStyle(
                              color:
                                  Colors.black54,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(
                            height: 4,
                          ),
                          Text(
                            widget.gameName,
                            style:
                                const TextStyle(
                              fontSize: 22,
                              fontWeight:
                                  FontWeight.bold,
                            ),
                          ),
                          const SizedBox(
                            height: 3,
                          ),
                          Text(
                            'Game ID: ${widget.gameId}',
                            style:
                                const TextStyle(
                              color:
                                  Colors.black45,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.check_circle,
                      color:
                          Color(0xFF3F6FF5),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 25),

            // =================================================
            // CHILD SELECTION
            // =================================================

           

            // =================================================
            // SELECTED CHILD
            // =================================================

            if (widget.childId != null &&
              widget.childName != null) ...[
            Card(
              elevation: 0,
              child: ListTile(
                leading: const CircleAvatar(
                  child: Icon(
                    Icons.child_care_outlined,
                  ),
                ),
                title: Text(
                  widget.childName!,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                subtitle: Text(
                  'Viewing ${widget.gameName} performance',
                ),
              ),
            ),

            const SizedBox(height: 15),
          ],

            // =================================================
            // PERFORMANCE
            // =================================================

            Expanded(
              child: _buildPerformance(),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // PERFORMANCE QUERY
  // =========================================================
  Widget _buildPerformance() {
    final childId = widget.childId;

    if (childId == null || childId.isEmpty) {
      return const Center(
        child: Text(
          'No child selected.',
          style: TextStyle(
            color: Colors.black54,
            fontSize: 16,
          ),
        ),
      );
    }

    return StreamBuilder<
        QuerySnapshot<Map<String, dynamic>>>(
      stream: _adminService.getChildGameSessions(
        childId: childId,
        gameId: widget.gameId,
      ),
      builder: (
        context,
        snapshot,
      ) {
        if (snapshot.connectionState ==
            ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Unable to load performance data.\n\n'
              '${snapshot.error}',
              textAlign: TextAlign.center,
            ),
          );
        }

        final sessions =
            snapshot.data?.docs ?? [];

        debugPrint('===== ADMIN GAME ANALYTICS =====');
        debugPrint('Child ID: ${widget.childId}');
        debugPrint('Child Name: ${widget.childName}');
        debugPrint('Game ID: ${widget.gameId}');
        debugPrint('Game Name: ${widget.gameName}');
        debugPrint('Sessions found: ${sessions.length}');
        debugPrint('================================');

        if (sessions.isEmpty) {
          return _buildNoPerformanceData();
        }

        return _buildPerformanceSummary(
          sessions,
        );
      },
    );
  }
 

  // =========================================================
  // NO DATA
  // =========================================================

  Widget _buildNoPerformanceData() {
    return Center(
      child: Card(
        elevation: 0,
        child: Padding(
          padding:
              const EdgeInsets.all(30),
          child: Column(
            mainAxisSize:
                MainAxisSize.min,
            children: [
              const Icon(
                Icons.analytics_outlined,
                size: 55,
                color: Colors.black38,
              ),
              const SizedBox(height: 15),
              Text(
                'No ${widget.gameName} performance yet',
                textAlign:
                    TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight:
                      FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${widget.childName ?? 'This child'} has not played '
                '${widget.gameName} yet.',
                textAlign:
                    TextAlign.center,
                style: const TextStyle(
                  color: Colors.black54,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =========================================================
  // PERFORMANCE SUMMARY
  // =========================================================

  Widget _buildPerformanceSummary(
    List<QueryDocumentSnapshot<Map<String, dynamic>>>
        sessions,
  ) {
    int completed = 0;
    int active = 0;
    double accuracyTotal = 0;
    int accuracyCount = 0;

    for (final session in sessions) {
      final data = session.data();

      final status =
          data['status']?.toString() ?? '';

      if (status == 'completed') {
        completed++;
      }

      if (status == 'active') {
        active++;
      }

      final levelPerformance = data['levelPerformance'];

      if (levelPerformance is Map) {
        final accuracy =
            _toDouble(levelPerformance['accuracy']);

        if (accuracy != null) {
          accuracyTotal += accuracy;
          accuracyCount++;
        }
      }
    }

    final averageAccuracy =
        accuracyCount == 0
            ? null
            : accuracyTotal / accuracyCount;

    return ListView(
      children: [
        Text(
          '${widget.childName} — ${widget.gameName}',
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 16),

        LayoutBuilder(
          builder: (context, constraints) {
            final mobile = constraints.maxWidth < 700;

            final cards = <Widget>[
              _statCard(
                'Total Sessions',
                sessions.length.toString(),
                Icons.play_circle_outline,
              ),
              _statCard(
                'Completed',
                completed.toString(),
                Icons.check_circle_outline,
              ),
              _statCard(
                'Active',
                active.toString(),
                Icons.timelapse,
              ),
              _statCard(
                'Average Accuracy',
                averageAccuracy == null
                    ? '-'
                    : '${averageAccuracy.toStringAsFixed(1)}%',
                Icons.analytics_outlined,
              ),
            ];

            if (mobile) {
              return Column(
                children: cards
                    .map(
                      (card) => Padding(
                        padding:
                            const EdgeInsets.only(
                          bottom: 10,
                        ),
                        child: card,
                      ),
                    )
                    .toList(),
              );
            }

            return GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics:
                  const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 3.2,
              children: cards,
            );
          },
        ),

        const SizedBox(height: 25),

        const Text(
          'Performance Trend',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 12),

        _buildPerformanceTrend(sessions),

        const SizedBox(height: 25),

        const SizedBox(height: 25),

        const Text(
          'Session History',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 12),

        ...sessions.map((session) {
          debugPrint(
            'ADMIN ANALYTICS: Building session ${session.id}',
          );
          return _sessionCard(session);
        }),
      ],
    );
  }

  // =========================================================
  // STAT CARD
  // =========================================================

  Widget _statCard(
    String title,
    String value,
    IconData icon,
  ) {
    return Card(
      elevation: 0,
      child: Padding(
        padding:
            const EdgeInsets.all(18),
        child: Row(
          children: [
            Container(
              width: 45,
              height: 45,
              decoration:
                  BoxDecoration(
                color:
                    const Color(
                  0xFFEAF0FF,
                ),
                borderRadius:
                    BorderRadius.circular(
                  12,
                ),
              ),
              child: Icon(
                icon,
                color:
                    const Color(
                  0xFF3F6FF5,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment
                        .start,
                children: [
                  Text(
                    title,
                    style:
                        const TextStyle(
                      color:
                          Colors.black54,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(
                    height: 4,
                  ),
                  Text(
                    value,
                    style:
                        const TextStyle(
                      fontSize: 21,
                      fontWeight:
                          FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPerformanceTrend(
  List<QueryDocumentSnapshot<Map<String, dynamic>>> sessions,
) {
  final points = <Map<String, dynamic>>[];

  for (final session in sessions) {
    final data = session.data();
    final levelPerformance = data['levelPerformance'];

    if (levelPerformance is! Map) {
      continue;
    }

    final accuracy =
        _toDouble(levelPerformance['accuracy']);

    if (accuracy == null) {
      continue;
    }

    String dateText = 'Unknown date';

    final timestamp = data['startedAt'];

    if (timestamp is Timestamp) {
      final date = timestamp.toDate();

      dateText =
          '${date.day.toString().padLeft(2, '0')}/'
          '${date.month.toString().padLeft(2, '0')}/'
          '${date.year}';
    }

    points.add({
      'date': dateText,
      'accuracy': accuracy,
    });
  }

  if (points.isEmpty) {
    return const Card(
      elevation: 0,
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Text(
          'No accuracy data available for the trend.',
          style: TextStyle(
            color: Colors.black54,
          ),
        ),
      ),
    );
  }

  return Card(
    elevation: 0,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          const Text(
            'Accuracy by Session',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),

          const SizedBox(height: 15),

          ...points.asMap().entries.map(
            (entry) {
              final sessionNumber =
                  entry.key + 1;

              final date =
                  entry.value['date'] as String;

              final accuracy =
                  entry.value['accuracy'] as double;

              return Padding(
                padding:
                    const EdgeInsets.only(
                  bottom: 14,
                ),
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Session $sessionNumber  •  $date',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.black54,
                            ),
                          ),
                        ),
                        Text(
                          '${accuracy.toStringAsFixed(1)}%',
                          style: const TextStyle(
                            fontWeight:
                                FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 6),

                    LinearProgressIndicator(
                      value: accuracy / 100,
                      minHeight: 10,
                      borderRadius:
                          BorderRadius.circular(10),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    ),
  );
}

  // =========================================================
  // SESSION CARD
  // =========================================================

  Widget _sessionCard(
  QueryDocumentSnapshot<Map<String, dynamic>> session,
) {
  final data = session.data();

  final status =
      data['status']?.toString() ?? 'unknown';

  final mode =
      data['mode']?.toString() ?? '-';

  final levelPerformance =
      data['levelPerformance'];

  final Map<String, dynamic> level =
      levelPerformance is Map
          ? Map<String, dynamic>.from(levelPerformance)
          : {};

  final accuracy =
      _toDouble(level['accuracy']);

  final correctAttempts =
      _toInt(level['correctAttempts']);

  final wrongAttempts =
      _toInt(level['wrongAttempts']);

  final totalAttempts =
      _toInt(level['totalAttempts']);

  final totalPatterns =
      _toInt(level['totalPatterns']);

  final completionTime =
      _toInt(level['totalCompletionTime']);

  String startedAt = 'Date unavailable';

  final timestamp = data['startedAt'];

  if (timestamp is Timestamp) {
    final date = timestamp.toDate();

    startedAt =
        '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year} '
        '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
  }

  final minutes =
      completionTime ~/ 60;

  final seconds =
      completionTime % 60;

  final completionText =
      minutes > 0
          ? '$minutes min $seconds sec'
          : '$seconds sec';

  return Card(
    elevation: 0,
    margin: const EdgeInsets.only(
      bottom: 12,
    ),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CircleAvatar(
                child: Icon(
                  Icons.sports_esports_outlined,
                ),
              ),
              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.gameName,
                      style: const TextStyle(
                        fontWeight:
                            FontWeight.bold,
                        fontSize: 17,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Started: $startedAt',
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),

              Text(
                accuracy == null
                    ? '-'
                    : '${accuracy.toStringAsFixed(1)}%',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _performanceValue(
                'Correct',
                correctAttempts.toString(),
                Icons.check_circle_outline,
              ),
              _performanceValue(
                'Wrong',
                wrongAttempts.toString(),
                Icons.cancel_outlined,
              ),
              _performanceValue(
                'Attempts',
                totalAttempts.toString(),
                Icons.repeat,
              ),
              _performanceValue(
                'Patterns',
                totalPatterns.toString(),
                Icons.grid_view,
              ),
              _performanceValue(
                'Time',
                completionText,
                Icons.timer_outlined,
              ),
              _performanceValue(
                'Status',
                status,
                Icons.info_outline,
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

Widget _performanceValue(
  String label,
  String value,
  IconData icon,
) {
  return Container(
    padding: const EdgeInsets.symmetric(
      horizontal: 12,
      vertical: 10,
    ),
    decoration: BoxDecoration(
      color: const Color(0xFFF6F8FC),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 18,
          color: const Color(0xFF3F6FF5),
        ),
        const SizedBox(width: 7),
        Text(
          '$label: ',
          style: const TextStyle(
            color: Colors.black54,
            fontSize: 12,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
      ],
    ),
  );
}

  // =========================================================
  // VALUE HELPERS
  // =========================================================

  int _toInt(dynamic value) {
    if (value is num) {
      return value.toInt();
    }

    return int.tryParse(
          value?.toString() ?? '',
        ) ??
        0;
  }

  double? _toDouble(
    dynamic value,
  ) {
    if (value is num) {
      return value.toDouble();
    }

    if (value == null) {
      return null;
    }

    return double.tryParse(
      value.toString(),
    );
  }
}