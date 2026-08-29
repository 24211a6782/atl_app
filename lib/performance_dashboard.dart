import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class PerformanceDashboard extends StatelessWidget {
  const PerformanceDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Learning Performance'),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('sessions')
            .orderBy('startedAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Error loading sessions:\n\n${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text('No game sessions yet.'),
            );
          }

          final sessions = snapshot.data!.docs;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildHeader(sessions.length),
              const SizedBox(height: 20),
              const Text(
                'Game History',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              ...sessions.map(
                (session) => _buildSessionCard(
                  context,
                  session,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeader(int sessionCount) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Icon(
              Icons.analytics,
              size: 55,
            ),
            const SizedBox(height: 10),
            const Text(
              'Learning Performance',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              '$sessionCount game session'
              '${sessionCount == 1 ? '' : 's'} recorded',
              style: const TextStyle(
                color: Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSessionCard(
    BuildContext context,
    QueryDocumentSnapshot<Map<String, dynamic>> session,
  ) {
    final data = session.data();

    final mode = data['mode'] ?? '-';
    final deviceName = data['deviceName'] ?? 'Unknown Device';
    final status = data['status'] ?? 'unknown';

    final levelPerformance =
        data['levelPerformance'] as Map<String, dynamic>?;

    final accuracy =
        levelPerformance?['accuracy'] ?? '-';

    final totalPatterns =
        levelPerformance?['totalPatterns'] ?? '-';

    final completionTime =
        levelPerformance?['totalCompletionTime'] ?? '-';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: CircleAvatar(
          radius: 25,
          child: Text(
            '$mode',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(
          'Mode $mode',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            '$deviceName\n'
            'Accuracy: $accuracy%\n'
            'Patterns: $totalPatterns\n'
            'Time: $completionTime sec\n'
            'Status: $status',
          ),
        ),
        trailing: const Icon(
          Icons.arrow_forward_ios,
        ),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => SessionDetailsPage(
                sessionId: session.id,
                sessionData: data,
              ),
            ),
          );
        },
      ),
    );
  }
}

// ============================================================
// SESSION DETAILS
// ============================================================

class SessionDetailsPage extends StatelessWidget {
  final String sessionId;
  final Map<String, dynamic> sessionData;

  const SessionDetailsPage({
    super.key,
    required this.sessionId,
    required this.sessionData,
  });

  @override
  Widget build(BuildContext context) {
    final levelPerformance =
        sessionData['levelPerformance']
            as Map<String, dynamic>?;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Session Details'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _sectionTitle('Session Information'),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  _infoRow(
                    'Mode',
                    '${sessionData['mode'] ?? '-'}',
                  ),
                  _infoRow(
                    'Device',
                    '${sessionData['deviceName'] ?? '-'}',
                  ),
                  _infoRow(
                    'Status',
                    '${sessionData['status'] ?? '-'}',
                  ),
                  _infoRow(
                    'Session ID',
                    sessionId,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          _sectionTitle('Level Performance'),

          if (levelPerformance == null)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(18),
                child: Text(
                  'Level performance not available.',
                ),
              ),
            )
          else
            _buildLevelPerformance(
              levelPerformance,
            ),

          const SizedBox(height: 25),

          _sectionTitle('Pattern Performance'),

          _buildPatternPerformance(),
        ],
      ),
    );
  }

  // ==========================================================
  // LEVEL PERFORMANCE
  // ==========================================================

  Widget _buildLevelPerformance(
    Map<String, dynamic> data,
  ) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _statCard(
                'Accuracy',
                '${data['accuracy'] ?? 0}%',
                Icons.analytics,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _statCard(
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
              child: _statCard(
                'Attempts',
                '${data['totalAttempts'] ?? 0}',
                Icons.touch_app,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _statCard(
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
              child: _statCard(
                'Wrong',
                '${data['wrongAttempts'] ?? 0}',
                Icons.cancel,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _statCard(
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

  // ==========================================================
  // PATTERN PERFORMANCE
  // ==========================================================

  Widget _buildPatternPerformance() {
    return StreamBuilder<
        QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('sessions')
          .doc(sessionId)
          .collection('patterns')
          .orderBy('patternNumber')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState ==
            ConnectionState.waiting) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (snapshot.hasError) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Text(
                'Error loading patterns:\n\n'
                '${snapshot.error}',
              ),
            ),
          );
        }

        if (!snapshot.hasData ||
            snapshot.data!.docs.isEmpty) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(18),
              child: Text(
                'No pattern performance data available.',
              ),
            ),
          );
        }

        final patterns = snapshot.data!.docs;

        return Column(
          children: patterns.map(
            (pattern) {
              return _buildPatternCard(
                pattern.data(),
              );
            },
          ).toList(),
        );
      },
    );
  }

  // ==========================================================
  // PATTERN CARD
  // ==========================================================

  Widget _buildPatternCard(
    Map<String, dynamic> data,
  ) {
    final patternNumber =
        data['patternNumber'] ?? '-';

    final accuracy =
        data['accuracy'] ?? 0;

    final attempts =
        data['totalAttempts'] ?? 0;

    final correct =
        data['correctAttempts'] ?? 0;

    final wrong =
        data['wrongAttempts'] ?? 0;

    final time =
        data['completionTime'] ?? 0;

    return Card(
      margin: const EdgeInsets.only(
        bottom: 10,
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  child: Text(
                    '$patternNumber',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Pattern $patternNumber',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight:
                          FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  '$accuracy%',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight:
                        FontWeight.bold,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 15),

            Text(
              'Attempts: $attempts',
            ),

            Text(
              'Correct: $correct',
            ),

            Text(
              'Wrong: $wrong',
            ),

            Text(
              'Completion Time: $time seconds',
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================
  // STAT CARD
  // ==========================================================

  Widget _statCard(
    String title,
    String value,
    IconData icon,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(
              icon,
              size: 32,
            ),
            const SizedBox(height: 8),
            Text(
              title,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 5),
            Text(
              value,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================
  // SECTION TITLE
  // ==========================================================

  Widget _sectionTitle(
    String title,
  ) {
    return Padding(
      padding: const EdgeInsets.only(
        bottom: 10,
      ),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // ==========================================================
  // INFO ROW
  // ==========================================================

  Widget _infoRow(
    String label,
    String value,
  ) {
    return Padding(
      padding: const EdgeInsets.only(
        bottom: 8,
      ),
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(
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
}