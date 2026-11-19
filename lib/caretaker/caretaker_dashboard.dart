import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../admin_service.dart';
import '../auth_service.dart';
import '../ble_message_parser.dart';
import '../ble_service.dart';
import '../performance_service.dart';
import '../login_page.dart';
import 'pattern_matching_trend_dashboard.dart';
import 'pattern_session_detail_page.dart';

class CaretakerDashboard extends StatefulWidget {
  final Map<String, dynamic> profile;

  const CaretakerDashboard({
    super.key,
    required this.profile,
  });

  @override
  State<CaretakerDashboard> createState() =>
      _CaretakerDashboardState();
}

class _CaretakerDashboardState
    extends State<CaretakerDashboard> {
  final AdminService _adminService = AdminService();
  final AuthService _authService = AuthService();

  String get caretakerId {
    return widget.profile['uid']?.toString() ??
        _authService.currentUser?.uid ??
        '';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FC),
      appBar: AppBar(
        title: const Text('ATL Caretaker'),
        actions: [
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout),
            onPressed: () async {
              try {
                await _authService.logout();

                if (!context.mounted) {
                  return;
                }

                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(
                    builder: (_) => const LoginPage(),
                  ),
                  (route) => false,
                );
              } catch (e) {
                if (!context.mounted) {
                  return;
                }

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Logout failed: $e'),
                  ),
                );
              }
            },
          ),
        ],
      ),
      body: caretakerId.isEmpty
          ? const Center(
              child: Text(
                'Caretaker account information is missing.',
              ),
            )
          : StreamBuilder<
              QuerySnapshot<Map<String, dynamic>>>(
              stream: _adminService
                  .getChildrenForCaretaker(
                caretakerId,
              ),
              builder: (
                context,
                snapshot,
              ) {
                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child:
                        CircularProgressIndicator(),
                  );
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding:
                          const EdgeInsets.all(24),
                      child: Text(
                        'Unable to load children.\n\n'
                        '${snapshot.error}',
                        textAlign:
                            TextAlign.center,
                      ),
                    ),
                  );
                }

                final children =
                    snapshot.data?.docs ?? [];

                return _buildDashboard(
                  children,
                );
              },
            ),
    );
  }

  // =========================================================
  // MAIN DASHBOARD
  // =========================================================

  Widget _buildDashboard(
    List<
            QueryDocumentSnapshot<
                Map<String, dynamic>>>
        children,
  ) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            _buildWelcomeCard(),

            const SizedBox(height: 24),

            _buildSummaryCards(
              children.length,
            ),

            const SizedBox(height: 30),

            const Text(
              'My Children',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'Children assigned to you by the administrator.',
              style: TextStyle(
                color: Colors.black54,
              ),
            ),

            const SizedBox(height: 20),

            if (children.isEmpty)
              _buildEmptyState()
            else
              _buildChildrenGrid(children),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // WELCOME
  // =========================================================

  Widget _buildWelcomeCard() {
    final name =
        widget.profile['name']?.toString() ??
            'Caretaker';

    final email =
        widget.profile['email']?.toString() ??
            _authService.currentUser?.email ??
            '';

    final status =
        widget.profile['status']?.toString() ??
            'active';

    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Row(
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: const Color(0xFFEAF0FF),
                borderRadius:
                    BorderRadius.circular(18),
              ),
              child: const Icon(
                Icons.person_outline,
                size: 36,
                color: Color(0xFF3F6FF5),
              ),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Text(
                    'Welcome, $name',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight:
                          FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  const Text(
                    'Caretaker Portal',
                    style: TextStyle(
                      color: Colors.black54,
                    ),
                  ),
                  if (email.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      email,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Colors.black45,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green
                          .withValues(
                        alpha: 0.10,
                      ),
                      borderRadius:
                          BorderRadius.circular(
                        20,
                      ),
                    ),
                    child: Text(
                      status,
                      style: const TextStyle(
                        color: Colors.green,
                        fontWeight:
                            FontWeight.w600,
                        fontSize: 12,
                      ),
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
  // SUMMARY CARDS
  // =========================================================

  Widget _buildSummaryCards(
    int childCount,
  ) {
    return LayoutBuilder(
      builder: (
        context,
        constraints,
      ) {
        final bool mobile =
            constraints.maxWidth < 650;

        final double width = mobile
            ? constraints.maxWidth
            : (constraints.maxWidth - 16) /
                2;

        return Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            SizedBox(
              width: width,
              child: _summaryCard(
                Icons.child_care_outlined,
                'Assigned Children',
                childCount.toString(),
              ),
            ),
            SizedBox(
              width: width,
              child: _summaryCard(
                Icons.sports_esports_outlined,
                'Available Games',
                'View Games',
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _summaryCard(
    IconData icon,
    String title,
    String value,
  ) {
    return Card(
      elevation: 0,
      child: Padding(
        padding:
            const EdgeInsets.all(20),
        child: Row(
          children: [
            CircleAvatar(
              radius: 28,
              child: Icon(icon),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 23,
                      fontWeight:
                          FontWeight.bold,
                    ),
                  ),
                  Text(
                    title,
                    style: const TextStyle(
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

  // =========================================================
  // CHILDREN
  // =========================================================

  Widget _buildChildrenGrid(
    List<
            QueryDocumentSnapshot<
                Map<String, dynamic>>>
        children,
  ) {
    return LayoutBuilder(
      builder: (
        context,
        constraints,
      ) {
        int columns = 1;

        if (constraints.maxWidth >= 1100) {
          columns = 3;
        } else if (constraints.maxWidth >= 700) {
          columns = 2;
        }

        const spacing = 16.0;

        final width =
            (constraints.maxWidth -
                    (spacing * (columns - 1))) /
                columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: children.map(
            (child) {
              return SizedBox(
                width: width,
                child: _buildChildCard(
                  child,
                ),
              );
            },
          ).toList(),
        );
      },
    );
  }

  // =========================================================
  // CHILD CARD
  // =========================================================

  Widget _buildChildCard(
    QueryDocumentSnapshot<
            Map<String, dynamic>>
        child,
  ) {
    final data = child.data();

    final name =
        data['name']?.toString() ??
            'Unnamed Child';

    final status =
        data['status']?.toString() ??
            'active';

    return Card(
      elevation: 0,
      child: InkWell(
        borderRadius:
            BorderRadius.circular(16),
        onTap: () {
          _openChildPage(
            child.id,
            name,
          );
        },
        child: Padding(
          padding:
              const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      color: const Color(
                        0xFFEAF0FF,
                      ),
                      borderRadius:
                          BorderRadius.circular(
                        16,
                      ),
                    ),
                    child: const Icon(
                      Icons.child_care,
                      size: 32,
                      color:
                          Color(0xFF3F6FF5),
                    ),
                  ),
                  const Spacer(),
                  _statusChip(status),
                ],
              ),

              const SizedBox(height: 18),

              Text(
                name,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight:
                      FontWeight.bold,
                ),
              ),

              const SizedBox(height: 6),

              Text(
                'Child ID: ${child.id}',
                maxLines: 1,
                overflow:
                    TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.black45,
                ),
              ),

              const SizedBox(height: 18),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    _openChildPage(
                      child.id,
                      name,
                    );
                  },
                  icon: const Icon(
                    Icons.analytics_outlined,
                  ),
                  label: const Text(
                    'View Performance',
                  ),
                ),
              ),

              const SizedBox(height: 10),

              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    _openGames(
                      child.id,
                      name,
                    );
                  },
                  icon: const Icon(
                    Icons.play_arrow,
                  ),
                  label: const Text(
                    'Play a Game',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusChip(String status) {
    final active =
        status.toLowerCase() == 'active';

    return Container(
      padding:
          const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: active
            ? Colors.green.withValues(
                alpha: 0.10,
              )
            : Colors.red.withValues(
                alpha: 0.10,
              ),
        borderRadius:
            BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: active
              ? Colors.green
              : Colors.red,
          fontWeight:
              FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }

  // =========================================================
  // EMPTY STATE
  // =========================================================

  Widget _buildEmptyState() {
    return Card(
      elevation: 0,
      child: Padding(
        padding:
            const EdgeInsets.all(35),
        child: Center(
          child: Column(
            children: [
              const Icon(
                Icons.child_care_outlined,
                size: 65,
                color: Colors.black26,
              ),
              const SizedBox(height: 15),
              const Text(
                'No children assigned',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight:
                      FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'The administrator has not assigned '
                'any children to you yet.',
                textAlign: TextAlign.center,
                style: TextStyle(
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
  // OPEN CHILD
  // =========================================================

  void _openChildPage(
    String childId,
    String childName,
  ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            CaretakerChildPage(
          childId: childId,
          childName: childName,
          caretakerId: caretakerId,
        ),
      ),
    );
  }

  // =========================================================
  // OPEN GAMES
  // =========================================================

  void _openGames(
    String childId,
    String childName,
  ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            CaretakerGamesPage(
          childId: childId,
          childName: childName,
          caretakerId: caretakerId,
        ),
      ),
    );
  }
}

// =============================================================
// CARETAKER CHILD PAGE
// =============================================================

class CaretakerChildPage extends StatelessWidget {
  final String childId;
  final String childName;
  final String caretakerId;

  const CaretakerChildPage({
    super.key,
    required this.childId,
    required this.childName,
    required this.caretakerId,
  });

  @override
  Widget build(BuildContext context) {
    final AdminService adminService = AdminService();

    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FC),
      appBar: AppBar(
        title: Text(childName),
      ),
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: adminService.getChildSessions(
            childId: childId,
            caretakerId: caretakerId,
          ),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Unable to load sessions.\n\n'
                    '${snapshot.error}',
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }

            final rawDocs = snapshot.data?.docs ?? [];
            final sessions =
                List<QueryDocumentSnapshot<Map<String, dynamic>>>.from(rawDocs)
                  ..sort((a, b) => CaretakerSessionCard.compareByStartedAtDesc(
                        a.data(),
                        b.data(),
                      ));

            return SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildChildHeader(),

                  const SizedBox(height: 30),

                  const Text(
                    'Performance Overview',
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 15),

                  if (sessions.isEmpty)
                    _buildNoSessions()
                  else ...[
                    _buildPerformanceOverview(sessions),
                    const SizedBox(height: 30),
                    const Text(
                      'Visual Performance Trends',
                      style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Pattern Matching progress over time by difficulty mode',
                      style: TextStyle(
                        color: Colors.black54,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 15),
                    PatternMatchingTrendDashboard(
                      sessions: sessions
                          .map((s) => {
                                'id': s.id,
                                ...s.data(),
                              })
                          .toList(),
                    ),
                  ],

                  const SizedBox(height: 30),

                  const Text(
                    'Game Sessions',
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 15),

                  if (sessions.isEmpty)
                    _buildNoSessions()
                  else
                    ...sessions.map((session) {
                      final sessionData = session.data();
                      final isPattern = PatternTrendCalculator.isPatternMatchingSession(sessionData);

                      return CaretakerSessionCard(
                        sessionId: session.id,
                        childName: childName,
                        data: sessionData,
                        onTap: isPattern
                            ? () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => PatternSessionDetailPage(
                                      sessionId: session.id,
                                      sessionData: sessionData,
                                      childName: childName,
                                    ),
                                  ),
                                );
                              }
                            : null,
                      );
                    }),

                  const SizedBox(height: 20),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CaretakerGamesPage(
                              childId: childId,
                              childName: childName,
                              caretakerId: caretakerId,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Play a Game'),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildChildHeader() {
    return Row(
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: const Color(0xFFEAF0FF),
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Icon(
            Icons.child_care,
            size: 36,
            color: Color(0xFF3F6FF5),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                childName,
                style: const TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Child ID: $childId',
                style: const TextStyle(
                  color: Colors.black45,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildNoSessions() {
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            const Icon(
              Icons.analytics_outlined,
              size: 32,
              color: Colors.black45,
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Text(
                'No game sessions have been recorded for '
                '$childName yet.',
                style: const TextStyle(
                  color: Colors.black54,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPerformanceOverview(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> sessions,
  ) {
    int completedSessions = 0;
    int activeSessions = 0;

    double totalAccuracy = 0;
    int accuracyCount = 0;

    for (final session in sessions) {
      final data = session.data();

      final status = data['status']?.toString();

      if (status == 'completed') {
        completedSessions++;
      } else if (status == 'active') {
        activeSessions++;
      }

      final levelPerformance = data['levelPerformance'];

      if (levelPerformance is Map) {
        final accuracy = CaretakerSessionCard.toDouble(
          levelPerformance['accuracy'],
        );

        if (accuracy != null) {
          totalAccuracy += accuracy;
          accuracyCount++;
        }
      }
    }

    final averageAccuracy = accuracyCount > 0
        ? totalAccuracy / accuracyCount
        : null;

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        _statCard(
          Icons.games,
          'Total Sessions',
          sessions.length.toString(),
        ),
        _statCard(
          Icons.check_circle_outline,
          'Completed',
          completedSessions.toString(),
        ),
        _statCard(
          Icons.play_circle_outline,
          'Active',
          activeSessions.toString(),
        ),
        _statCard(
          Icons.percent,
          'Avg. Accuracy',
          averageAccuracy == null
              ? '—'
              : '${averageAccuracy.toStringAsFixed(1)}%',
        ),
      ],
    );
  }

  Widget _statCard(
    IconData icon,
    String title,
    String value,
  ) {
    return SizedBox(
      width: 190,
      child: Card(
        elevation: 0,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              CircleAvatar(
                child: Icon(icon),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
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
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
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

// =============================================================
// CARETAKER SESSION CARD
// =============================================================

class CaretakerSessionCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final String? sessionId;
  final String? childName;
  final VoidCallback? onTap;

  const CaretakerSessionCard({
    super.key,
    required this.data,
    this.sessionId,
    this.childName,
    this.onTap,
  });

  static int compareByStartedAtDesc(
    Map<String, dynamic> a,
    Map<String, dynamic> b,
  ) {
    final aStarted = a['startedAt'];
    final bStarted = b['startedAt'];
    if (aStarted is Timestamp && bStarted is Timestamp) {
      return bStarted.compareTo(aStarted);
    }
    if (aStarted is Timestamp) return -1;
    if (bStarted is Timestamp) return 1;
    return 0;
  }

  static String formatDuration(int? seconds) {
    if (seconds == null) return '—';
    final m = seconds ~/ 60;
    final s = seconds % 60;
    if (m > 0) {
      return '${m}m ${s}s';
    }
    return '${s}s';
  }

  static int? toInt(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString().trim());
  }

  static double? toDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString().replaceAll('%', '').trim());
  }

  static int? getEffectiveMode(Map<String, dynamic> data) {
    // 1. Authoritative: levelPerformance mode reported by the ESP32
    final levelPerformance = data['levelPerformance'];
    if (levelPerformance is Map) {
      final levelMode = toInt(
        levelPerformance['mode'] ??
            levelPerformance['Mode'] ??
            (levelPerformance['rawData'] is Map
                ? levelPerformance['rawData']['Mode']
                : null),
      );
      if (levelMode != null) {
        return levelMode;
      }
    }

    // 2. Fallback to top-level session mode
    return toInt(data['mode']);
  }

  @override
  Widget build(BuildContext context) {
    final gameName =
        data['gameName']?.toString() ??
        data['gameId']?.toString() ??
        'Pattern Matching';

    final status = data['status']?.toString().toLowerCase() ?? 'active';
    final isCompleted = status == 'completed';
    final isInterrupted = status == 'interrupted';

    final modeValue = getEffectiveMode(data);
    final modeText = modeValue != null ? 'Mode $modeValue' : 'Mode —';

    final startedAt = data['startedAt'];
    String startText = 'Date unavailable';

    if (startedAt is Timestamp) {
      final date = startedAt.toDate();
      final day = date.day.toString().padLeft(2, '0');
      final month = date.month.toString().padLeft(2, '0');
      final year = date.year.toString();
      final hour = date.hour.toString().padLeft(2, '0');
      final minute = date.minute.toString().padLeft(2, '0');
      startText = '$day/$month/$year $hour:$minute';
    }

    final levelPerformance = data['levelPerformance'];
    final Map<String, dynamic>? level = levelPerformance is Map
        ? Map<String, dynamic>.from(levelPerformance)
        : null;

    final double? accuracy = isCompleted && level != null
        ? toDouble(level['accuracy'] ?? level['Accuracy'])
        : null;

    final int? correctAttempts = isCompleted && level != null
        ? toInt(level['correctAttempts'] ?? level['Correct Attempts'])
        : null;

    final int? wrongAttempts = isCompleted && level != null
        ? toInt(level['wrongAttempts'] ?? level['Wrong Attempts'])
        : null;

    final int? totalPatterns = isCompleted && level != null
        ? toInt(level['totalPatterns'] ?? level['Total Patterns'])
        : null;

    final int? completionTime = isCompleted && level != null
        ? toInt(level['totalCompletionTime'] ?? level['Total Completion Time'])
        : null;

    final String accuracyDisplay = accuracy != null
        ? '${accuracy.toStringAsFixed(1)}%'
        : (isCompleted
            ? '—'
            : (isInterrupted ? 'Interrupted' : 'In progress'));

    final String timeDisplay = formatDuration(completionTime);

    final isPatternMatching = PatternTrendCalculator.isPatternMatchingSession(data);
    VoidCallback? effectiveOnTap = onTap;
    if (effectiveOnTap == null && isPatternMatching && sessionId != null) {
      effectiveOnTap = () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => PatternSessionDetailPage(
              sessionId: sessionId!,
              sessionData: data,
              childName: childName,
            ),
          ),
        );
      };
    }

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isCompleted
              ? Colors.transparent
              : (isInterrupted ? Colors.orange.shade300 : Colors.amber.shade200),
          width: isCompleted ? 0 : 1,
        ),
      ),
      child: InkWell(
        onTap: effectiveOnTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
            Row(
              children: [
                const CircleAvatar(
                  backgroundColor: Color(0xFFEAF0FF),
                  child: Icon(
                    Icons.sports_esports_outlined,
                    color: Color(0xFF3F6FF5),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        gameName,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 17,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        startText,
                        style: const TextStyle(
                          color: Colors.black54,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      accuracyDisplay,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: accuracy != null
                            ? (accuracy >= 80
                                ? Colors.green.shade700
                                : accuracy >= 50
                                    ? Colors.orange.shade800
                                    : Colors.red.shade700)
                            : (isInterrupted
                                ? Colors.orange.shade800
                                : Colors.black54),
                      ),
                    ),
                    Text(
                      isCompleted ? 'Accuracy' : 'Status',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Colors.black45,
                      ),
                    ),
                  ],
                ),
                if (effectiveOnTap != null) ...[
                  const SizedBox(width: 6),
                  const Icon(
                    Icons.chevron_right,
                    color: Colors.black26,
                    size: 22,
                  ),
                ],
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _metricBadge(
                  icon: Icons.tune,
                  label: modeText,
                  color: const Color(0xFF3F6FF5),
                ),
                _statusBadge(status),
                if (isCompleted && level != null) ...[
                  _metricBadge(
                    icon: Icons.check_circle_outline,
                    label: '${correctAttempts ?? '—'} correct',
                    color: Colors.green.shade700,
                  ),
                  _metricBadge(
                    icon: Icons.cancel_outlined,
                    label: '${wrongAttempts ?? '—'} mistakes',
                    color: Colors.red.shade700,
                  ),
                  _metricBadge(
                    icon: Icons.grid_view,
                    label: '${totalPatterns ?? '—'} patterns',
                    color: Colors.indigo.shade600,
                  ),
                  _metricBadge(
                    icon: Icons.timer_outlined,
                    label: timeDisplay,
                    color: Colors.teal.shade700,
                  ),
                ] else if (isInterrupted) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          size: 14,
                          color: Colors.orange.shade800,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          'Session interrupted',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.orange.shade800,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else if (!isCompleted) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.amber.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Session in progress',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.amber.shade900,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            if (effectiveOnTap != null) ...[
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    'View Pattern Details',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).primaryColor,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.arrow_forward_ios,
                    size: 11,
                    color: Theme.of(context).primaryColor,
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    ),
  );
  }

  Widget _metricBadge({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusBadge(String status) {
    final s = status.toLowerCase();
    Color bg;
    Color fg;
    String label;

    if (s == 'completed') {
      bg = Colors.green.shade50;
      fg = Colors.green.shade700;
      label = 'Completed';
    } else if (s == 'interrupted') {
      bg = Colors.orange.shade50;
      fg = Colors.orange.shade800;
      label = 'Interrupted';
    } else if (s == 'active') {
      bg = Colors.blue.shade50;
      fg = const Color(0xFF3F6FF5);
      label = 'Active';
    } else {
      bg = Colors.grey.shade100;
      fg = Colors.black54;
      label = status;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}
// =============================================================
// GAMES PAGE
// =============================================================

class CaretakerGamesPage
    extends StatefulWidget {
  final String childId;
  final String childName;
  final String caretakerId;

  const CaretakerGamesPage({
    super.key,
    required this.childId,
    required this.childName,
    required this.caretakerId,
  });

  @override
  State<CaretakerGamesPage> createState() =>
      _CaretakerGamesPageState();
}

class _CaretakerGamesPageState
    extends State<CaretakerGamesPage> {
  final AdminService _adminService =
      AdminService();

  final BleService _bleService =
      BleService();

  final PerformanceService
      _performanceService =
      PerformanceService();

  bool _connecting = false;
  bool _isCleaningUp = false;
  bool _isHandlingDisconnect = false;

  String _connectionStatus =
      'Ready to connect';

  String? _selectedGameId;
  String? _selectedGameName;

  // =========================================================
  // DISPOSE
  // =========================================================

  @override
  void dispose() {
    _bleService.setOnUnexpectedDisconnect(null);
    _cleanupBluetooth();
    super.dispose();
  }

  Future<void> _cleanupBluetooth() async {
    if (_isCleaningUp) return;
    _isCleaningUp = true;

    try {
      await _bleService.disconnect();
    } catch (e) {
      debugPrint(
        'BLE cleanup error: $e',
      );
    }

    try {
      if (_performanceService.hasActiveSession) {
        await _performanceService.endSession(interrupted: true);
      }
    } catch (e) {
      debugPrint(
        'Session cleanup error: $e',
      );
    } finally {
      _isCleaningUp = false;
    }
  }

  Future<void> _handleUnexpectedDisconnect() async {
    if (_isHandlingDisconnect) return;
    _isHandlingDisconnect = true;

    try {
      try {
        await _bleService.disconnect();
      } catch (_) {}

      bool sessionWasInterrupted = false;
      if (_performanceService.hasActiveSession) {
        try {
          await _performanceService.endSession(interrupted: true);
          sessionWasInterrupted = true;
        } catch (e) {
          debugPrint('Error finalizing interrupted session on disconnect: $e');
        }
      }

      if (!mounted) return;

      setState(() {
        _connecting = false;
        _connectionStatus = 'Device disconnected unexpectedly.';
      });

      final message = sessionWasInterrupted
          ? 'Device disconnected unexpectedly. Active session saved as interrupted. You can reconnect when ready.'
          : 'Device disconnected unexpectedly. You can reconnect when ready.';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(seconds: 5),
          backgroundColor: Colors.orange,
        ),
      );
    } finally {
      _isHandlingDisconnect = false;
    }
  }

  // =========================================================
  // BUILD
  // =========================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:
          const Color(0xFFF6F8FC),
      appBar: AppBar(
        title: const Text(
          'Play a Game',
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding:
              const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Text(
                'Games for ${widget.childName}',
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight:
                      FontWeight.bold,
                ),
              ),

              const SizedBox(height: 6),

              if (widget.childId.trim().isEmpty) ...[
                Container(
                  margin: const EdgeInsets.only(top: 10, bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.red.shade200),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.warning_amber_rounded, color: Colors.red),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'No valid child selected. Please return and select a child before starting gameplay.',
                          style: TextStyle(
                            color: Colors.red,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const Text(
                'Select a game and connect the ATL '
                'device to begin recording performance.',
                style: TextStyle(
                  color: Colors.black54,
                ),
              ),

              const SizedBox(height: 20),

              if (_selectedGameId != null)
                _buildConnectionCard(),

              if (_selectedGameId != null)
                const SizedBox(height: 12),

              if (_performanceService
                  .hasActiveSession)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _connecting
                        ? null
                        : _finishGame,
                    icon: const Icon(
                      Icons.stop_circle_outlined,
                    ),
                    label: const Text(
                      'Finish Game',
                    ),
                  ),
                ),

              if (_performanceService
                  .hasActiveSession)
                const SizedBox(height: 16),

              Expanded(
                child: StreamBuilder<
                    QuerySnapshot<
                        Map<String, dynamic>>>(
                  stream:
                      _adminService.getGames(),
                  builder: (
                    context,
                    snapshot,
                  ) {
                    if (snapshot
                            .connectionState ==
                        ConnectionState.waiting) {
                      return const Center(
                        child:
                            CircularProgressIndicator(),
                      );
                    }

                    if (snapshot.hasError) {
                      return Center(
                        child: Padding(
                          padding:
                              const EdgeInsets.all(
                            20,
                          ),
                          child: Text(
                            'Unable to load games.\n\n'
                            '${snapshot.error}',
                            textAlign:
                                TextAlign.center,
                          ),
                        ),
                      );
                    }

                    final games =
                        snapshot.data?.docs ??
                            [];

                    if (games.isEmpty) {
                      return const Center(
                        child: Column(
                          mainAxisAlignment:
                              MainAxisAlignment
                                  .center,
                          children: [
                            Icon(
                              Icons
                                  .sports_esports_outlined,
                              size: 60,
                              color:
                                  Colors.black26,
                            ),
                            SizedBox(height: 12),
                            Text(
                              'No active games available.',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight:
                                    FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 5),
                            Text(
                              'Ask the administrator to '
                              'activate a game.',
                              textAlign:
                                  TextAlign.center,
                              style: TextStyle(
                                color:
                                    Colors.black54,
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    return ListView.separated(
                      itemCount:
                          games.length,
                      separatorBuilder:
                          (_, index) =>
                              const SizedBox(
                        height: 12,
                      ),
                      itemBuilder:
                          (context, index) {
                        final game =
                            games[index];

                        final data =
                            game.data();

                        final name =
                            data['name']
                                    ?.toString() ??
                                'Game';

                        final description =
                            data['description']
                                    ?.toString() ??
                                '';

                        final selected =
                            _selectedGameId ==
                                game.id;

                        return _buildGameCard(
                          game.id,
                          name,
                          description,
                          selected,
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =========================================================
  // GAME CARD
  // =========================================================

  Widget _buildGameCard(
    String gameId,
    String gameName,
    String description,
    bool selected,
  ) {
    return Card(
      elevation: selected ? 2 : 0,
      shape: RoundedRectangleBorder(
        borderRadius:
            BorderRadius.circular(16),
        side: BorderSide(
          color: selected
              ? const Color(0xFF3F6FF5)
              : Colors.transparent,
          width: selected ? 2 : 0,
        ),
      ),
      child: InkWell(
        borderRadius:
            BorderRadius.circular(16),
        onTap: _connecting
            ? null
            : () {
                _selectGame(
                  gameId,
                  gameName,
                );
              },
        child: Padding(
          padding:
              const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: selected
                      ? const Color(
                          0xFF3F6FF5,
                        )
                      : const Color(
                          0xFFEAF0FF,
                        ),
                  borderRadius:
                      BorderRadius.circular(
                    15,
                  ),
                ),
                child: Icon(
                  Icons
                      .sports_esports_outlined,
                  color: selected
                      ? Colors.white
                      : const Color(
                          0xFF3F6FF5,
                        ),
                ),
              ),

              const SizedBox(width: 16),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      gameName,
                      style:
                          const TextStyle(
                        fontSize: 17,
                        fontWeight:
                            FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      description.isEmpty
                          ? 'No description'
                          : description,
                      maxLines: 2,
                      overflow:
                          TextOverflow.ellipsis,
                      style:
                          const TextStyle(
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 10),

              selected
                  ? const Icon(
                      Icons.check_circle,
                      color:
                          Color(0xFF3F6FF5),
                    )
                  : ElevatedButton(
                      onPressed: _connecting
                          ? null
                          : () {
                              _selectGame(
                                gameId,
                                gameName,
                              );
                            },
                      child: const Text(
                        'Select',
                      ),
                    ),
            ],
          ),
        ),
      ),
    );
  }

  // =========================================================
  // SELECT GAME
  // =========================================================

  void _selectGame(
    String gameId,
    String gameName,
  ) {
    setState(() {
      _selectedGameId = gameId;
      _selectedGameName = gameName;
      _connectionStatus =
          'Game selected. Ready to connect.';
    });

    _showConnectDialog(
      gameId,
      gameName,
    );
  }

  // =========================================================
  // CONNECTION CARD
  // =========================================================

  Widget _buildConnectionCard() {
    final connected =
        _connectionStatus.startsWith(
      'Connected to',
    );

    final failed =
        _connectionStatus ==
            'Connection failed';

    return Card(
      elevation: 0,
      child: ListTile(
        leading: Icon(
          failed
              ? Icons.error_outline
              : connected
                  ? Icons
                      .bluetooth_connected
                  : Icons
                      .bluetooth_searching,
          color: failed
              ? Colors.red
              : connected
                  ? Colors.green
                  : const Color(
                      0xFF3F6FF5,
                    ),
        ),
        title: Text(
          _selectedGameName ?? 'Game',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(
          _connectionStatus,
        ),
        trailing: _connecting
            ? const SizedBox(
                width: 22,
                height: 22,
                child:
                    CircularProgressIndicator(
                  strokeWidth: 2,
                ),
              )
            : null,
      ),
    );
  }

  // =========================================================
  // CONNECT DIALOG
  // =========================================================

  void _showConnectDialog(
    String gameId,
    String gameName,
  ) {
    showDialog<void>(
      context: context,
      builder: (
        dialogContext,
      ) {
        return AlertDialog(
          title: const Text(
            'Connect to Game',
          ),
          content: Text(
            'Connect the ATL device to '
            '$gameName for '
            '${widget.childName}?',
          ),
          actions: [
            TextButton(
              onPressed: _connecting
                  ? null
                  : () {
                      Navigator.pop(
                        dialogContext,
                      );
                    },
              child: const Text(
                'Cancel',
              ),
            ),
            ElevatedButton.icon(
              onPressed: _connecting
                  ? null
                  : () {
                      Navigator.pop(
                        dialogContext,
                      );

                      _startGame(
                        gameId,
                        gameName,
                      );
                    },
              icon: const Icon(
                Icons.bluetooth_connected,
              ),
              label: const Text(
                'Connect',
              ),
            ),
          ],
        );
      },
    );
  }

  // =========================================================
  // START GAME
  // =========================================================

  Future<void> _startGame(
    String gameId,
    String gameName,
  ) async {
    if (_connecting) {
      return;
    }

    final trimmedChildId = widget.childId.trim();
    if (trimmedChildId.isEmpty) {
      setState(() {
        _connectionStatus = 'Cannot start game: No child selected';
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('A valid child must be selected before starting gameplay.'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    _performanceService.setSessionContext(
      childId: trimmedChildId,
      caretakerId: widget.caretakerId.trim(),
      gameId: gameId.trim(),
      gameName: gameName.trim(),
    );

    setState(() {
      _connecting = true;
      _selectedGameId = gameId;
      _selectedGameName = gameName;
      _connectionStatus =
          'Searching for ATL device...';
    });

    try {
      // Clear any previous disconnect callback during setup
      _bleService.setOnUnexpectedDisconnect(null);

      // If there was an unfinalized session from a previous disconnect, finalize it now
      if (_performanceService.hasActiveSession) {
        try {
          await _performanceService.endSession(interrupted: true);
        } catch (_) {}
      }

      // -----------------------------------------------------
      // SCAN
      // -----------------------------------------------------

      final device =
          await _bleService.scanForDevice();

      if (device == null) {
        throw Exception(
          'ATL hardware was not found.\n'
          'Make sure the device is powered on '
          'and nearby.',
        );
      }

      if (!mounted) {
        return;
      }

      setState(() {
        _connectionStatus =
            'ATL device found. Connecting...';
      });

      // -----------------------------------------------------
      // CONNECT
      // -----------------------------------------------------

      await _bleService.connectToDevice(
        device,
      );

      // Only listen for unexpected disconnections AFTER a confirmed connection
      _bleService.setOnUnexpectedDisconnect(() {
        _handleUnexpectedDisconnect();
      });

      if (!mounted) {
        return;
      }

      setState(() {
        _connectionStatus =
            'Connected. Discovering game service...';
      });

      // -----------------------------------------------------
      // DISCOVER SERVICES
      // -----------------------------------------------------

      await _bleService.discoverServices();

      if (!mounted) {
        return;
      }

      setState(() {
        _connectionStatus =
            'Game service found. Starting session...';
      });

      // -----------------------------------------------------
      // FIRESTORE SESSION
      // -----------------------------------------------------

      debugPrint('===== SESSION METADATA =====');
      debugPrint('Child ID: $trimmedChildId');
      debugPrint('Caretaker ID: ${widget.caretakerId}');
      debugPrint('Game ID: $gameId');
      debugPrint('Game Name: $gameName');
      debugPrint('============================');
      await _performanceService.startSession(
        mode: 1,
        deviceName:
            device.platformName.isNotEmpty
                ? device.platformName
                : 'ATL Device',
        childId: trimmedChildId,
        caretakerId: widget.caretakerId.trim(),
        gameId: gameId,
        gameName: gameName,
      );

      if (!mounted) {
        return;
      }

      // -----------------------------------------------------
      // BLE LISTENER
      // -----------------------------------------------------

      await _bleService.startListening(
        (message) async {
          debugPrint(
            'GAME DATA [$gameName]: $message',
          );

          final parsed =
              BleMessageParser.parse(
            message,
          );

          if (parsed == null) {
            debugPrint(
              'Parser returned null.',
            );
            return;
          }

          debugPrint(
            'PARSED GAME DATA: $parsed',
          );

          final type =
              parsed['type']?.toString();

          try {
            // ===============================================
            // BUTTON
            // ===============================================

            if (type == 'BUTTON') {
              final mode =
                  parsed['mode'] as int?;

              final button =
                  parsed['button'] as int?;

              final correct =
                  parsed['correct'] as bool?;

              final responseTime =
                  parsed['responseTime']
                      as int?;

              if (mode == null ||
                  button == null ||
                  correct == null ||
                  responseTime == null) {
                debugPrint(
                  'Invalid BUTTON data: $parsed',
                );
                return;
              }

              await _performanceService
                  .saveButtonResponse(
                mode: mode,
                button: button,
                correct: correct,
                responseTime:
                    responseTime,
              );

              debugPrint(
                'BUTTON performance saved.',
              );
            }

            // ===============================================
            // PATTERN PERFORMANCE
            // ===============================================

            else if (
                type ==
                    'PATTERN_PERFORMANCE') {
              await _performanceService
                  .savePatternPerformance(
                parsed,
              );

              debugPrint(
                'PATTERN performance saved.',
              );
            }

            // ===============================================
            // LEVEL PERFORMANCE
            // ===============================================

            else if (
                type ==
                    'LEVEL_PERFORMANCE') {
              await _performanceService
                  .saveLevelPerformance(
                parsed,
              );

              debugPrint(
                'LEVEL performance saved.',
              );
            }

            // ===============================================
            // START / MODE
            // ===============================================

            else if (type == 'START' || type == 'MODE') {
              debugPrint(
                '$type received. '
                'Mode: ${parsed['mode']}',
              );

              final int? incomingMode = parsed['mode'] is int
                  ? parsed['mode'] as int
                  : int.tryParse(parsed['mode']?.toString() ?? '');

              if (_performanceService.hasActiveSession) {
                if (incomingMode != null) {
                  await _performanceService.updateMode(incomingMode);
                }
              } else {
                final int sessionMode = incomingMode ?? 1;
                await _performanceService.startSession(
                  mode: sessionMode,
                  deviceName: device.platformName.isNotEmpty
                      ? device.platformName
                      : 'ATL Device',
                  childId: trimmedChildId,
                  caretakerId: widget.caretakerId.trim(),
                  gameId: gameId,
                  gameName: gameName,
                );
              }
            }

            // ===============================================
            // PATTERN SHOW
            // ===============================================

            else if (
                type == 'PATTERN_SHOW') {
              debugPrint(
                'Pattern shown: '
                '${parsed['pattern']}',
              );
            }

            // ===============================================
            // LEVEL SELECTION
            // ===============================================

            else if (
                type ==
                    'LEVEL_SELECTION') {
              debugPrint(
                'Level selection received.',
              );
            }

            // ===============================================
            // UNKNOWN
            // ===============================================

            else {
              debugPrint(
                'Unknown BLE message: $parsed',
              );
            }
          } catch (e) {
            debugPrint(
              'Performance save error: $e',
            );
          }
        },
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _connecting = false;
        _connectionStatus =
            'Connected to $gameName';
      });

      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content: Text(
            '$gameName connected for '
            '${widget.childName}.',
          ),
        ),
      );
    } catch (e) {
      debugPrint(
        'GAME CONNECTION ERROR: $e',
      );

      _bleService.setOnUnexpectedDisconnect(null);

      try {
        await _bleService.disconnect();
      } catch (_) {}

      if (_performanceService
          .hasActiveSession) {
        try {
          await _performanceService
              .endSession(interrupted: true);
        } catch (_) {}
      }

      if (!mounted) {
        return;
      }

      setState(() {
        _connecting = false;
        _connectionStatus =
            'Connection failed';
      });

      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content: Text(
            'Unable to start game:\n$e',
          ),
          duration:
              const Duration(seconds: 5),
        ),
      );
    }
  }

  // =========================================================
  // FINISH GAME
  // =========================================================

  Future<void> _finishGame() async {
    if (_connecting || _isCleaningUp) {
      return;
    }
    _isCleaningUp = true;

    setState(() {
      _connectionStatus =
          'Finishing game...';
    });

    try {
      _bleService.setOnUnexpectedDisconnect(null);

      // Disconnect BLE first.
      await _bleService.disconnect();

      // Complete Firestore session.
      if (_performanceService
          .hasActiveSession) {
        await _performanceService
            .endSession();
      }

      if (!mounted) {
        return;
      }

      setState(() {
        _selectedGameId = null;
        _selectedGameName = null;
        _connectionStatus =
            'Game finished';
        _connecting = false;
      });

      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Game finished and performance saved.',
          ),
        ),
      );
    } catch (e) {
      debugPrint(
        'FINISH GAME ERROR: $e',
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _connecting = false;
        _connectionStatus =
            'Unable to finish game';
      });

      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content: Text(
            'Unable to finish game: $e',
          ),
        ),
      );
    } finally {
      _isCleaningUp = false;
    }
  }
}