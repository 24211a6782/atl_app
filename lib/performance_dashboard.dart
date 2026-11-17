import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class PerformanceDashboard extends StatefulWidget {
  final String? childId;
  final String? childName;

  const PerformanceDashboard({
    super.key,
    this.childId,
    this.childName,
  });

  @override
  State<PerformanceDashboard> createState() =>
      _PerformanceDashboardState();
}

class _PerformanceDashboardState
    extends State<PerformanceDashboard> {
  String _period = 'All Time';

  final List<String> _periods = [
    'All Time',
    'Today',
    'This Week',
    'This Month',
  ];

  DateTime? _startDate() {
    final now = DateTime.now();

    switch (_period) {
      case 'Today':
        return DateTime(
          now.year,
          now.month,
          now.day,
        );

      case 'This Week':
        final difference =
            now.weekday - DateTime.monday;

        return DateTime(
          now.year,
          now.month,
          now.day,
        ).subtract(
          Duration(days: difference),
        );

      case 'This Month':
        return DateTime(
          now.year,
          now.month,
          1,
        );

      default:
        return null;
    }
  }

  bool _matchesPeriod(
    Map<String, dynamic> data,
  ) {
    final startDate = _startDate();

    if (startDate == null) {
      return true;
    }

    final timestamp =
        data['startedAt'];

    if (timestamp is! Timestamp) {
      return false;
    }

    return timestamp.toDate().isAfter(
          startDate.subtract(
            const Duration(seconds: 1),
          ),
        );
  }

  bool _matchesChild(
    Map<String, dynamic> data,
  ) {
    if (widget.childId == null) {
      return true;
    }

    return data['childId']?.toString() ==
        widget.childId;
  }

  @override
  Widget build(BuildContext context) {
    final sessions = FirebaseFirestore.instance.collection('sessions');
    final sessionQuery = widget.childId == null
      ? sessions.orderBy('startedAt', descending: true)
      : sessions
        .where('childId', isEqualTo: widget.childId)
        .orderBy('startedAt', descending: true);

    return Scaffold(
      backgroundColor:
          const Color(0xFFF6F8FC),
      appBar: AppBar(
        title: Text(
          widget.childName == null
              ? 'Learning Performance'
              : '${widget.childName} Performance',
        ),
      ),
      body: StreamBuilder<
          QuerySnapshot<Map<String, dynamic>>>(
        stream: sessionQuery.snapshots(),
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
                  'Error loading performance data:\n\n'
                  '${snapshot.error}',
                  textAlign:
                      TextAlign.center,
                ),
              ),
            );
          }

          final allSessions =
              snapshot.data?.docs ?? [];

          final sessions =
              allSessions.where((session) {
            final data =
                session.data();

            return _matchesChild(data) &&
                _matchesPeriod(data);
          }).toList();

          return FutureBuilder<Map<String, dynamic>>(
            future: _loadResponseStatistics(sessions),
            builder: (context, responseSnapshot) {
              if (responseSnapshot.connectionState ==
                  ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              if (responseSnapshot.hasError) {
                return Center(
                  child: Text(
                    'Unable to calculate response statistics:\n'
                    '${responseSnapshot.error}',
                    textAlign: TextAlign.center,
                  ),
                );
              }

              final responseStats =
                  responseSnapshot.data ??
                  {
                    'responseCount': 0,
                    'correctResponses': 0,
                    'wrongResponses': 0,
                    'averageResponseTime': 0.0,
                    'accuracy': 0.0,
                  };

              return _buildDashboard(
                context,
                sessions,
                responseStats,
              );
            },
          );
        },
      ),
    );
  }

  // =========================================================
  // DASHBOARD
  // =========================================================

 Widget _buildDashboard(
  BuildContext context,
  List<QueryDocumentSnapshot<Map<String, dynamic>>> sessions,
  Map<String, dynamic> responseStats,
 ) {
    final statistics =
        _calculateStatistics(
      sessions,
      responseStats,
    );

    return RefreshIndicator(
      onRefresh: () async {
        setState(() {});
      },
      child: ListView(
        physics:
            const AlwaysScrollableScrollPhysics(),
        padding:
            const EdgeInsets.all(20),
        children: [
          _buildHeader(),

          const SizedBox(height: 20),

          _buildPeriodSelector(),

          const SizedBox(height: 24),

          _buildStatisticsGrid(
            statistics,
          ),

          const SizedBox(height: 28),

          _buildSectionTitle(
            'Performance Summary',
          ),

          const SizedBox(height: 12),

          _buildSummaryCard(
            statistics,
          ),

          const SizedBox(height: 28),

          _buildSectionTitle(
            'Game Performance',
          ),

          const SizedBox(height: 12),

          _buildGamePerformance(
            sessions,
          ),

          const SizedBox(height: 28),

          _buildSectionTitle(
            'Recent Sessions',
          ),

          const SizedBox(height: 12),

          if (sessions.isEmpty)
            _buildEmptyState()
          else
            ...sessions.take(20).map(
              (session) {
                return _buildSessionCard(
                  context,
                  session,
                );
              },
            ),

          const SizedBox(height: 30),
        ],
      ),
    );
  }

  // =========================================================
  // HEADER
  // =========================================================

  Widget _buildHeader() {
    final title =
        widget.childName == null
            ? 'Learning Performance'
            : '${widget.childName}';

    return Card(
      elevation: 0,
      child: Padding(
        padding:
            const EdgeInsets.all(22),
        child: Row(
          children: [
            Container(
              width: 62,
              height: 62,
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
                Icons.analytics_outlined,
                size: 34,
                color:
                    Color(0xFF3F6FF5),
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
                    style:
                        const TextStyle(
                      fontSize: 24,
                      fontWeight:
                          FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    widget.childName == null
                        ? 'Performance analytics'
                        : 'Performance analytics for this child',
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

  // =========================================================
  // PERIOD SELECTOR
  // =========================================================

  Widget _buildPeriodSelector() {
    return SingleChildScrollView(
      scrollDirection:
          Axis.horizontal,
      child: Row(
        children: _periods.map(
          (period) {
            final selected =
                _period == period;

            return Padding(
              padding:
                  const EdgeInsets.only(
                right: 8,
              ),
              child: ChoiceChip(
                label: Text(period),
                selected: selected,
                onSelected: (_) {
                  setState(() {
                    _period = period;
                  });
                },
              ),
            );
          },
        ).toList(),
      ),
    );
  }

  // =========================================================
  // STATISTICS
  // =========================================================

  Map<String, dynamic> _calculateStatistics(
    List<
            QueryDocumentSnapshot<
                Map<String, dynamic>>>
        sessions,
    Map<String, dynamic> responseStats,
  ) {
    int completed = 0;
    int totalAttempts = 0;
    int correctAttempts = 0;
    int wrongAttempts = 0;

    double accuracyTotal = 0;
    int accuracyCount = 0;

    double completionTimeTotal = 0;
    int completionTimeCount = 0;

    for (final session in sessions) {
      final data = session.data();

      // -------------------------------------------------------
      // SESSION STATUS
      // -------------------------------------------------------

      if (data['status']?.toString() ==
          'completed') {
        completed++;
      }

      // -------------------------------------------------------
      // LEVEL PERFORMANCE
      // -------------------------------------------------------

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

    // ---------------------------------------------------------
    // ACCURACY
    // ---------------------------------------------------------

    double averageAccuracy;

    if (totalAttempts > 0) {
      averageAccuracy =
          correctAttempts /
              totalAttempts *
              100;
    } else if (accuracyCount > 0) {
      averageAccuracy =
          accuracyTotal /
              accuracyCount;
    } else {
      averageAccuracy = 0;
    }

    // ---------------------------------------------------------
    // RESPONSE TIME
    // ---------------------------------------------------------

    final averageResponseTime =
        _toDouble(
              responseStats[
                  'averageResponseTime'],
            ) ??
            0;

    // ---------------------------------------------------------
    // COMPLETION TIME
    // ---------------------------------------------------------

    final averageCompletionTime =
        completionTimeCount == 0
            ? 0.0
            : completionTimeTotal /
                completionTimeCount;

    // ---------------------------------------------------------
    // RETURN
    // ---------------------------------------------------------

    return {
      'totalSessions':
          sessions.length,

      'completedSessions':
          completed,

      'totalAttempts':
          totalAttempts,

      'correctAttempts':
          correctAttempts,

      'wrongAttempts':
          wrongAttempts,

      'averageAccuracy':
          averageAccuracy,

      'averageResponseTime':
          averageResponseTime,

      'averageCompletionTime':
          averageCompletionTime,
    };
  }

  int _toInt(dynamic value) {
    if (value is int) {
      return value;
    }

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

  // =========================================================
  // STATISTICS GRID
  // =========================================================

  Widget _buildStatisticsGrid(
    Map<String, dynamic> stats,
  ) {
    final cards = [
      _statData(
        'Sessions',
        '${stats['totalSessions']}',
        Icons.sports_esports_outlined,
      ),
      _statData(
        'Completed',
        '${stats['completedSessions']}',
        Icons.check_circle_outline,
      ),
      _statData(
        'Accuracy',
        '${_formatNumber(stats['averageAccuracy'])}%',
        Icons.percent,
      ),
      _statData(
        'Attempts',
        '${stats['totalAttempts']}',
        Icons.touch_app_outlined,
      ),
      _statData(
        'Correct',
        '${stats['correctAttempts']}',
        Icons.check_circle,
      ),
      _statData(
        'Wrong',
        '${stats['wrongAttempts']}',
        Icons.cancel_outlined,
      ),
      _statData(
        'Avg. Completion',
        '${_formatNumber(stats['averageCompletionTime'])}s',
        Icons.timer_outlined,
      ),
      _statData(
        'Avg. Response',
        '${_formatNumber(stats['averageResponseTime'])}ms',
        Icons.speed,
      ),
    ];

    return LayoutBuilder(
      builder: (
        context,
        constraints,
      ) {
        int columns = 2;

        if (constraints.maxWidth >=
            1000) {
          columns = 4;
        } else if (constraints.maxWidth >=
            650) {
          columns = 3;
        }

        final spacing = 12.0;

        final width =
            (constraints.maxWidth -
                    spacing *
                        (columns - 1)) /
                columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: cards.map(
            (card) {
              return SizedBox(
                width: width,
                child: _statCard(
                  card['title'] as String,
                  card['value'] as String,
                  card['icon'] as IconData,
                ),
              );
            },
          ).toList(),
        );
      },
    );
  }

  Map<String, dynamic> _statData(
    String title,
    String value,
    IconData icon,
  ) {
    return {
      'title': title,
      'value': value,
      'icon': icon,
    };
  }

  Widget _statCard(
    String title,
    String value,
    IconData icon,
  ) {
    return Card(
      elevation: 0,
      child: Padding(
        padding:
            const EdgeInsets.all(17),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            Icon(
              icon,
              size: 28,
              color:
                  const Color(0xFF3F6FF5),
            ),
            const SizedBox(height: 14),
            Text(
              value,
              style:
                  const TextStyle(
                fontSize: 23,
                fontWeight:
                    FontWeight.bold,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              title,
              style:
                  const TextStyle(
                color: Colors.black54,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // SUMMARY
  // =========================================================

  Widget _buildSummaryCard(
    Map<String, dynamic> stats,
  ) {
    final total =
        stats['totalAttempts'] as int;
    final correct =
        stats['correctAttempts'] as int;

    final calculatedAccuracy =
        total == 0
            ? 0.0
            : (correct / total) * 100;

    return Card(
      elevation: 0,
      child: Padding(
        padding:
            const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            const Text(
              'Overall Accuracy',
              style: TextStyle(
                fontSize: 17,
                fontWeight:
                    FontWeight.bold,
              ),
            ),
            const SizedBox(height: 15),
            LinearProgressIndicator(
              value:
                  calculatedAccuracy / 100,
              minHeight: 10,
              borderRadius:
                  BorderRadius.circular(
                10,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              '${_formatNumber(calculatedAccuracy)}% '
              'of recorded attempts were correct.',
              style:
                  const TextStyle(
                color: Colors.black54,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // GAME PERFORMANCE
  // =========================================================

  Widget _buildGamePerformance(
    List<
            QueryDocumentSnapshot<
                Map<String, dynamic>>>
        sessions,
  ) {
    if (sessions.isEmpty) {
      return const Card(
        elevation: 0,
        child: Padding(
          padding:
              EdgeInsets.all(20),
          child: Text(
            'No game performance data available.',
          ),
        ),
      );
    }

    final Map<String, List<
            QueryDocumentSnapshot<
                Map<String, dynamic>>>>
        grouped = {};

    for (final session in sessions) {
      final data =
          session.data();

      final game =
          data['gameName']
              ?.toString() ??
          data['gameId']
              ?.toString() ??
          'Unknown Game';

      grouped.putIfAbsent(
        game,
        () => [],
      ).add(session);
    }

    return Column(
      children: grouped.entries.map(
        (entry) {
          return _buildGameCard(
            entry.key,
            entry.value,
          );
        },
      ).toList(),
    );
  }

  Widget _buildGameCard(
    String gameName,
    List<
            QueryDocumentSnapshot<
                Map<String, dynamic>>>
        sessions,
  ) {
    int attempts = 0;
    int correct = 0;

    for (final session in sessions) {
      final level =
          session.data()[
              'levelPerformance'];

      if (level is Map) {
        attempts += _toInt(
          level['totalAttempts'],
        );

        correct += _toInt(
          level['correctAttempts'],
        );
      }
    }

    final accuracy =
        attempts == 0
            ? 0.0
            : correct /
                    attempts *
                100;

    return Card(
      elevation: 0,
      margin:
          const EdgeInsets.only(
        bottom: 10,
      ),
      child: Padding(
        padding:
            const EdgeInsets.all(18),
        child: Row(
          children: [
            const CircleAvatar(
              child: Icon(
                Icons
                    .sports_esports_outlined,
              ),
            ),
            const SizedBox(width: 14),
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
                    '${sessions.length} session'
                    '${sessions.length == 1 ? '' : 's'}'
                    ' • $attempts attempts',
                    style:
                        const TextStyle(
                      color: Colors.black54,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              '${_formatNumber(accuracy)}%',
              style:
                  const TextStyle(
                fontSize: 19,
                fontWeight:
                    FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // SESSION CARD
  // =========================================================

  Widget _buildSessionCard(
    BuildContext context,
    QueryDocumentSnapshot<
            Map<String, dynamic>>
        session,
  ) {
    final data =
        session.data();

    final gameName =
        data['gameName']
            ?.toString() ??
        data['gameId']
            ?.toString() ??
        'Game Session';

    final mode =
        data['mode'] ?? '-';

    final status =
        data['status']
            ?.toString() ??
        'unknown';

    final level =
        data['levelPerformance'];

    double? accuracy;

    if (level is Map) {
      accuracy =
          _toDouble(
        level['accuracy'],
      );
    }

    final startedAt =
        data['startedAt'];

    String dateText =
        'Date unavailable';

    if (startedAt is Timestamp) {
      dateText =
          _formatDate(
        startedAt.toDate(),
      );
    }

    return Card(
      elevation: 0,
      margin:
          const EdgeInsets.only(
        bottom: 10,
      ),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 10,
        ),
        leading: CircleAvatar(
          child: Text(
            '$mode',
            style:
                const TextStyle(
              fontWeight:
                  FontWeight.bold,
            ),
          ),
        ),
        title: Text(
          gameName,
          style:
              const TextStyle(
            fontWeight:
                FontWeight.bold,
          ),
        ),
        subtitle: Padding(
          padding:
              const EdgeInsets.only(
            top: 5,
          ),
          child: Text(
            '$dateText\n'
            'Status: $status'
            '${accuracy == null ? '' : '\nAccuracy: ${_formatNumber(accuracy)}%'}',
          ),
        ),
        trailing:
            const Icon(
          Icons
              .arrow_forward_ios,
          size: 16,
        ),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) =>
                  SessionDetailsPage(
                sessionId:
                    session.id,
                sessionData:
                    data,
              ),
            ),
          );
        },
      ),
    );
  }

  // =========================================================
  // EMPTY
  // =========================================================

  Widget _buildEmptyState() {
    return Card(
      elevation: 0,
      child: Padding(
        padding:
            const EdgeInsets.all(30),
        child: Column(
          children: [
            const Icon(
              Icons.analytics_outlined,
              size: 60,
              color: Colors.black26,
            ),
            const SizedBox(height: 12),
            Text(
              _period == 'All Time'
                  ? 'No game sessions yet.'
                  : 'No sessions for $_period.',
              style:
                  const TextStyle(
                fontSize: 18,
                fontWeight:
                    FontWeight.bold,
              ),
            ),
            const SizedBox(height: 5),
            const Text(
              'Performance data will appear here '
              'after the child plays a game.',
              textAlign:
                  TextAlign.center,
              style:
                  TextStyle(
                color: Colors.black54,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // SECTION TITLE
  // =========================================================

  Widget _buildSectionTitle(
    String title,
  ) {
    return Text(
      title,
      style:
          const TextStyle(
        fontSize: 22,
        fontWeight:
            FontWeight.bold,
      ),
    );
  }

  // =========================================================
  // FORMATTING
  // =========================================================

  String _formatNumber(
    dynamic value,
  ) {
    final number =
        _toDouble(value) ?? 0;

    if (number ==
        number.roundToDouble()) {
      return number
          .toInt()
          .toString();
    }

    return number.toStringAsFixed(
      1,
    );
  }

  String _formatDate(
    DateTime date,
  ) {
    final day =
        date.day.toString().padLeft(
              2,
              '0',
            );

    final month =
        date.month.toString().padLeft(
              2,
              '0',
            );

    final year =
        date.year.toString();

    final hour =
        date.hour.toString().padLeft(
              2,
              '0',
            );

    final minute =
        date.minute.toString().padLeft(
              2,
              '0',
            );

    return '$day/$month/$year $hour:$minute';
  }

  Future<Map<String, dynamic>>
      _calculateResponseStatistics(
    List<
            QueryDocumentSnapshot<
                Map<String, dynamic>>>
        sessions,
  ) async {
    int responseCount = 0;
    int correctResponses = 0;
    int wrongResponses = 0;
    double responseTimeTotal = 0;

    for (final session in sessions) {
      final snapshot =
          await FirebaseFirestore.instance
              .collection('sessions')
              .doc(session.id)
              .collection('buttonResponses')
              .get();

      for (final document
          in snapshot.docs) {
        final data = document.data();

        responseCount++;

        if (data['correct'] == true) {
          correctResponses++;
        } else {
          wrongResponses++;
        }

        final responseTime =
            data['responseTime'];

        if (responseTime is num) {
          responseTimeTotal +=
              responseTime.toDouble();
        }
      }
    }

    final averageResponseTime =
        responseCount == 0
            ? 0.0
            : responseTimeTotal /
                responseCount;

    final accuracy =
        responseCount == 0
            ? 0.0
            : correctResponses /
                    responseCount *
                100;

    return {
      'responseCount': responseCount,
      'correctResponses':
          correctResponses,
      'wrongResponses':
          wrongResponses,
      'averageResponseTime':
          averageResponseTime,
      'accuracy': accuracy,
    };
  }

  Future<Map<String, dynamic>> _loadResponseStatistics(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> sessions,
  ) async {
    int responseCount = 0;
    int correctResponses = 0;
    int wrongResponses = 0;
    double responseTimeTotal = 0;

    for (final session in sessions) {
      final snapshot = await FirebaseFirestore.instance
          .collection('sessions')
          .doc(session.id)
          .collection('buttonResponses')
          .get();

      for (final document in snapshot.docs) {
        final data = document.data();

        responseCount++;

        if (data['correct'] == true) {
          correctResponses++;
        } else {
          wrongResponses++;
        }

        final responseTime = data['responseTime'];

        if (responseTime is num) {
          responseTimeTotal += responseTime.toDouble();
        }
      }
    }

    final averageResponseTime = responseCount == 0
        ? 0.0
        : responseTimeTotal / responseCount;

    final accuracy = responseCount == 0
        ? 0.0
        : correctResponses / responseCount * 100;

    return {
      'responseCount': responseCount,
      'correctResponses': correctResponses,
      'wrongResponses': wrongResponses,
      'averageResponseTime': averageResponseTime,
      'accuracy': accuracy,
    };
  }
}

// =============================================================
// SESSION DETAILS
// =============================================================

class SessionDetailsPage
    extends StatelessWidget {
  final String sessionId;
  final Map<String, dynamic> sessionData;

  const SessionDetailsPage({
    super.key,
    required this.sessionId,
    required this.sessionData,
  });

  @override
  Widget build(BuildContext context) {
    final level =
        sessionData[
            'levelPerformance'];

    return Scaffold(
      backgroundColor:
          const Color(0xFFF6F8FC),
      appBar: AppBar(
        title:
            const Text(
          'Session Details',
        ),
      ),
      body: ListView(
        padding:
            const EdgeInsets.all(20),
        children: [
          _sectionTitle(
            'Session Information',
          ),

          const SizedBox(height: 10),

          _infoCard(),

          const SizedBox(height: 24),

          _sectionTitle(
            'Level Performance',
          ),

          const SizedBox(height: 10),

          if (level is Map)
            _levelCard(
              Map<String, dynamic>.from(
                level,
              ),
            )
          else
            _emptyCard(
              'Level performance not available.',
            ),

          const SizedBox(height: 24),

          _sectionTitle(
            'Pattern Performance',
          ),

          const SizedBox(height: 10),

          _patternStream(),

          const SizedBox(height: 24),

          _sectionTitle(
            'Button Responses',
          ),

          const SizedBox(height: 10),

          _buttonResponseStream(),
        ],
      ),
    );
  }

  // =========================================================
  // INFO
  // =========================================================

  Widget _infoCard() {
    return Card(
      elevation: 0,
      child: Padding(
        padding:
            const EdgeInsets.all(18),
        child: Column(
          children: [
            _infoRow(
              'Game',
              sessionData[
                      'gameName']
                  ?.toString() ??
                  sessionData[
                          'gameId']
                      ?.toString() ??
                  '-',
            ),
            _infoRow(
              'Child',
              sessionData[
                      'childId']
                  ?.toString() ??
                  '-',
            ),
            _infoRow(
              'Caretaker',
              sessionData[
                      'caretakerId']
                  ?.toString() ??
                  '-',
            ),
            _infoRow(
              'Mode',
              '${sessionData['mode'] ?? '-'}',
            ),
            _infoRow(
              'Device',
              sessionData[
                      'deviceName']
                  ?.toString() ??
                  '-',
            ),
            _infoRow(
              'Status',
              sessionData[
                      'status']
                  ?.toString() ??
                  '-',
            ),
            _infoRow(
              'Session ID',
              sessionId,
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(
    String label,
    String value,
  ) {
    return Padding(
      padding:
          const EdgeInsets.only(
        bottom: 10,
      ),
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style:
                  const TextStyle(
                fontWeight:
                    FontWeight.bold,
              ),
            ),
          ),
          Expanded(
            child: Text(value),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // LEVEL
  // =========================================================

  Widget _levelCard(
    Map<String, dynamic> data,
  ) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _stat(
                'Accuracy',
                '${data['accuracy'] ?? 0}%',
                Icons.percent,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _stat(
                'Patterns',
                '${data['totalPatterns'] ?? 0}',
                Icons.pattern,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _stat(
                'Attempts',
                '${data['totalAttempts'] ?? 0}',
                Icons.touch_app,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _stat(
                'Correct',
                '${data['correctAttempts'] ?? 0}',
                Icons.check_circle,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _stat(
                'Wrong',
                '${data['wrongAttempts'] ?? 0}',
                Icons.cancel,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _stat(
                'Time',
                '${data['totalCompletionTime'] ?? 0}s',
                Icons.timer,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _stat(
    String title,
    String value,
    IconData icon,
  ) {
    return Card(
      elevation: 0,
      child: Padding(
        padding:
            const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon),
            const SizedBox(height: 7),
            Text(
              title,
              textAlign:
                  TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style:
                  const TextStyle(
                fontSize: 20,
                fontWeight:
                    FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // PATTERNS
  // =========================================================

  Widget _patternStream() {
    return StreamBuilder<
        QuerySnapshot<
            Map<String, dynamic>>>(
      stream: FirebaseFirestore
          .instance
          .collection('sessions')
          .doc(sessionId)
          .collection('patterns')
          .snapshots(),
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
          return _emptyCard(
            'Error loading patterns:\n'
            '${snapshot.error}',
          );
        }

        final docs =
            snapshot.data?.docs ?? [];

        if (docs.isEmpty) {
          return _emptyCard(
            'No pattern performance data available.',
          );
        }

        return Column(
          children: docs.map(
            (doc) {
              final data =
                  doc.data();

              return Card(
                elevation: 0,
                margin:
                    const EdgeInsets.only(
                  bottom: 10,
                ),
                child: ListTile(
                  leading:
                      CircleAvatar(
                    child: Text(
                      '${data['patternNumber'] ?? '-'}',
                    ),
                  ),
                  title: Text(
                    'Pattern ${data['patternNumber'] ?? '-'}',
                    style:
                        const TextStyle(
                      fontWeight:
                          FontWeight.bold,
                    ),
                  ),
                  subtitle: Text(
                    'Attempts: ${data['totalAttempts'] ?? 0}\n'
                    'Correct: ${data['correctAttempts'] ?? 0}\n'
                    'Wrong: ${data['wrongAttempts'] ?? 0}\n'
                    'Completion: ${data['completionTime'] ?? 0}s',
                  ),
                  trailing:
                      Text(
                    '${data['accuracy'] ?? 0}%',
                    style:
                        const TextStyle(
                      fontSize: 18,
                      fontWeight:
                          FontWeight.bold,
                    ),
                  ),
                ),
              );
            },
          ).toList(),
        );
      },
    );
  }

  // =========================================================
  // BUTTON RESPONSES
  // =========================================================

  Widget _buttonResponseStream() {
    return StreamBuilder<
        QuerySnapshot<
            Map<String, dynamic>>>(
      stream: FirebaseFirestore
          .instance
          .collection('sessions')
          .doc(sessionId)
          .collection('buttonResponses')
          .snapshots(),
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
          return _emptyCard(
            'Error loading button responses:\n'
            '${snapshot.error}',
          );
        }

        final docs =
            snapshot.data?.docs ?? [];

        if (docs.isEmpty) {
          return _emptyCard(
            'No button response data available.',
          );
        }

        int correct = 0;

        for (final doc in docs) {
          if (doc.data()['correct'] ==
              true) {
            correct++;
          }
        }

        return Card(
          elevation: 0,
          child: Padding(
            padding:
                const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  '${docs.length} responses recorded',
                  style:
                      const TextStyle(
                    fontWeight:
                        FontWeight.bold,
                    fontSize: 17,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Correct: $correct\n'
                  'Wrong: ${docs.length - correct}',
                ),
                const SizedBox(height: 15),
                ...docs.map(
                  (doc) {
                    final data =
                        doc.data();

                    return ListTile(
                      dense: true,
                      leading:
                          const Icon(
                        Icons.touch_app,
                      ),
                      title: Text(
                        'Button ${data['button'] ?? '-'}',
                      ),
                      subtitle:
                          Text(
                        'Response time: '
                        '${data['responseTime'] ?? '-'} ms',
                      ),
                      trailing:
                          Icon(
                        data['correct'] ==
                                true
                            ? Icons
                                .check_circle
                            : Icons.cancel,
                        color: data[
                                    'correct'] ==
                                true
                            ? Colors.green
                            : Colors.red,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // =========================================================
  // EMPTY CARD
  // =========================================================

  Widget _emptyCard(
    String text,
  ) {
    return Card(
      elevation: 0,
      child: Padding(
        padding:
            const EdgeInsets.all(18),
        child: Text(text),
      ),
    );
  }

  Widget _sectionTitle(
    String title,
  ) {
    return Text(
      title,
      style:
          const TextStyle(
        fontSize: 22,
        fontWeight:
            FontWeight.bold,
      ),
    );
  }
}