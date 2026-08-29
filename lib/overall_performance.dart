import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';

class OverallPerformancePage extends StatelessWidget {
  const OverallPerformancePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Overall Performance'),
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
                  'Error loading performance:\n\n${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          if (!snapshot.hasData ||
              snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text(
                'No performance data available.',
              ),
            );
          }

          return _buildPerformance(
            snapshot.data!.docs,
          );
        },
      ),
    );
  }

  // ==========================================================
  // OVERALL PERFORMANCE
  // ==========================================================

  Widget _buildPerformance(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> sessions,
  ) {
    int totalAttempts = 0;
    int correctAttempts = 0;
    int wrongAttempts = 0;
    int totalPatterns = 0;
    int completedSessions = 0;

    double totalAccuracy = 0.0;
    double bestAccuracy = 0.0;

    int? fastestTime;

    final Map<String, List<double>> modeAccuracies = {};

    for (final session in sessions) {
      final data = session.data();

      final performance =
          data['levelPerformance'] as Map<String, dynamic>?;

      if (performance == null) {
        continue;
      }

      completedSessions++;

      final attempts =
          _toInt(performance['totalAttempts']);

      final correct =
          _toInt(performance['correctAttempts']);

      final wrong =
          _toInt(performance['wrongAttempts']);

      final patterns =
          _toInt(performance['totalPatterns']);

      final accuracy =
          _toDouble(performance['accuracy']);

      final completionTime =
          _toInt(performance['totalCompletionTime']);

      totalAttempts += attempts;
      correctAttempts += correct;
      wrongAttempts += wrong;
      totalPatterns += patterns;

      totalAccuracy += accuracy;

      if (accuracy > bestAccuracy) {
        bestAccuracy = accuracy;
      }

      if (completionTime > 0) {
        if (fastestTime == null ||
            completionTime < fastestTime) {
          fastestTime = completionTime;
        }
      }

      final mode =
          '${performance['mode'] ?? data['mode'] ?? '-'}';

      modeAccuracies
          .putIfAbsent(mode, () => <double>[])
          .add(accuracy);
    }

    final double averageAccuracy =
        completedSessions == 0
            ? 0.0
            : totalAccuracy / completedSessions;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _headerCard(
          completedSessions,
        ),

        const SizedBox(height: 20),

        const Text(
          'Overall Statistics',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 10),

        // ------------------------------------------------------
        // ROW 1
        // ------------------------------------------------------

        Row(
          children: [
            Expanded(
              child: _statCard(
                'Games',
                '$completedSessions',
                Icons.games,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _statCard(
                'Patterns',
                '$totalPatterns',
                Icons.pattern,
              ),
            ),
          ],
        ),

        const SizedBox(height: 10),

        // ------------------------------------------------------
        // ROW 2
        // ------------------------------------------------------

        Row(
          children: [
            Expanded(
              child: _statCard(
                'Attempts',
                '$totalAttempts',
                Icons.touch_app,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _statCard(
                'Correct',
                '$correctAttempts',
                Icons.check_circle,
              ),
            ),
          ],
        ),

        const SizedBox(height: 10),

        // ------------------------------------------------------
        // ROW 3
        // ------------------------------------------------------

        Row(
          children: [
            Expanded(
              child: _statCard(
                'Wrong',
                '$wrongAttempts',
                Icons.cancel,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _statCard(
                'Avg Accuracy',
                '${averageAccuracy.toStringAsFixed(1)}%',
                Icons.analytics,
              ),
            ),
          ],
        ),

        const SizedBox(height: 10),

        // ------------------------------------------------------
        // ROW 4
        // ------------------------------------------------------

        Row(
          children: [
            Expanded(
              child: _statCard(
                'Best Accuracy',
                '${bestAccuracy.toStringAsFixed(1)}%',
                Icons.star,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _statCard(
                'Fastest Level',
                fastestTime == null
                    ? '-'
                    : '$fastestTime s',
                Icons.timer,
              ),
            ),
          ],
        ),

        const SizedBox(height: 25),

        // ======================================================
        // PERFORMANCE BY MODE
        // ======================================================

        const Text(
          'Performance by Mode',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 10),

        if (modeAccuracies.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(18),
              child: Text(
                'No mode performance available.',
              ),
            ),
          )
        else
          ...modeAccuracies.entries.map(
            (entry) {
              double modeTotal = 0.0;

              for (final accuracyValue in entry.value) {
                modeTotal += accuracyValue.toDouble();
              }

              final double modeAverage =
                  modeTotal / entry.value.length;

              return Card(
                child: ListTile(
                  leading: const CircleAvatar(
                    child: Icon(
                      Icons.gamepad,
                    ),
                  ),
                  title: Text(
                    'Mode ${entry.key}',
                  ),
                  subtitle: Text(
                    '${entry.value.length} game'
                    '${entry.value.length == 1 ? '' : 's'}',
                  ),
                  trailing: Text(
                    '${modeAverage.toStringAsFixed(1)}%',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              );
            },
          ),

        const SizedBox(height: 25),

        // ======================================================
        // LEARNING PROGRESS
        // ======================================================

        const Text(
          'Learning Progress',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 10),

        _buildProgressCard(
          sessions,
        ),

        const SizedBox(height: 25),

        // ======================================================
        // ACCURACY CHART
        // ======================================================

        const Text(
          'Accuracy Progress',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 10),

        _buildAccuracyChart(
          sessions,
        ),

        const SizedBox(height: 25),

        // ======================================================
        // COMPLETION TIME CHART
        // ======================================================

        const Text(
          'Completion Time Progress',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 10),

        _buildCompletionTimeChart(
          sessions,
        ),

        const SizedBox(height: 25),

        // ======================================================
        // LEARNING SUMMARY
        // ======================================================

        const Text(
          'Learning Summary',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 10),

        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Text(
              _learningSummary(
                averageAccuracy,
                correctAttempts,
                wrongAttempts,
              ),
              style: const TextStyle(
                fontSize: 16,
                height: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ==========================================================
  // LEARNING PROGRESS
  // ==========================================================

  Widget _buildProgressCard(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> sessions,
  ) {
    final completed = sessions.where(
      (session) {
        final data = session.data();

        return data['levelPerformance'] != null;
      },
    ).toList();

    if (completed.length < 2) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(18),
          child: Text(
            'Complete at least two games '
            'to see learning progress.',
          ),
        ),
      );
    }

    final firstData =
        completed.last.data();

    final latestData =
        completed.first.data();

    final firstPerformance =
        firstData['levelPerformance']
            as Map<String, dynamic>;

    final latestPerformance =
        latestData['levelPerformance']
            as Map<String, dynamic>;

    final double firstAccuracy =
        _toDouble(
      firstPerformance['accuracy'],
    );

    final double latestAccuracy =
        _toDouble(
      latestPerformance['accuracy'],
    );

    final int firstTime =
        _toInt(
      firstPerformance['totalCompletionTime'],
    );

    final int latestTime =
        _toInt(
      latestPerformance['totalCompletionTime'],
    );

    final double accuracyImprovement =
        latestAccuracy - firstAccuracy;

    final int timeDifference =
        firstTime - latestTime;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            _progressRow(
              'First Accuracy',
              '${firstAccuracy.toStringAsFixed(1)}%',
            ),

            _progressRow(
              'Latest Accuracy',
              '${latestAccuracy.toStringAsFixed(1)}%',
            ),

            const Divider(),

            _progressRow(
              'Accuracy Improvement',
              '${accuracyImprovement >= 0 ? '+' : ''}'
              '${accuracyImprovement.toStringAsFixed(1)}%',
            ),

            const SizedBox(height: 10),

            _progressRow(
              'First Completion Time',
              '$firstTime sec',
            ),

            _progressRow(
              'Latest Completion Time',
              '$latestTime sec',
            ),

            const Divider(),

            _progressRow(
              'Time Improvement',
              timeDifference >= 0
                  ? '$timeDifference sec faster'
                  : '${-timeDifference} sec slower',
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================
  // ACCURACY CHART
  // ==========================================================

  Widget _buildAccuracyChart(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> sessions,
  ) {
    final completed = sessions
        .where(
          (session) =>
              session.data()['levelPerformance'] != null,
        )
        .toList()
        .reversed
        .toList();

    if (completed.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(18),
          child: Text(
            'No accuracy data available.',
          ),
        ),
      );
    }

    final spots = <FlSpot>[];

    for (int i = 0; i < completed.length; i++) {
      final performance =
          completed[i].data()['levelPerformance']
              as Map<String, dynamic>;

      final double accuracy =
          _toDouble(
        performance['accuracy'],
      );

      spots.add(
        FlSpot(
          i.toDouble() + 1,
          accuracy,
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          height: 280,
          child: LineChart(
            LineChartData(
              minY: 0,
              maxY: 100,

              titlesData: FlTitlesData(
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 40,
                  ),
                ),

                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    interval: 1,
                    getTitlesWidget: (
                      value,
                      meta,
                    ) {
                      return Text(
                        '${value.toInt()}',
                        style: const TextStyle(
                          fontSize: 12,
                        ),
                      );
                    },
                  ),
                ),

                topTitles: const AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: false,
                  ),
                ),

                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: false,
                  ),
                ),
              ),

              gridData: const FlGridData(
                show: true,
              ),

              borderData: FlBorderData(
                show: true,
              ),

              lineBarsData: [
                LineChartBarData(
                  spots: spots,
                  isCurved: true,
                  barWidth: 3,
                  dotData: const FlDotData(
                    show: true,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ==========================================================
  // COMPLETION TIME CHART
  // ==========================================================

  Widget _buildCompletionTimeChart(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> sessions,
  ) {
    final completed = sessions
        .where(
          (session) =>
              session.data()['levelPerformance'] != null,
        )
        .toList()
        .reversed
        .toList();

    if (completed.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(18),
          child: Text(
            'No completion time data available.',
          ),
        ),
      );
    }

    final spots = <FlSpot>[];

    for (int i = 0; i < completed.length; i++) {
      final performance =
          completed[i].data()['levelPerformance']
              as Map<String, dynamic>;

      final int time =
          _toInt(
        performance['totalCompletionTime'],
      );

      spots.add(
        FlSpot(
          i.toDouble() + 1,
          time.toDouble(),
        ),
      );
    }

    double maxTime = 60.0;

    for (final spot in spots) {
      if (spot.y > maxTime) {
        maxTime = spot.y;
      }
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          height: 280,
          child: LineChart(
            LineChartData(
              minY: 0,
              maxY: maxTime + 10,

              titlesData: FlTitlesData(
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 45,
                  ),
                ),

                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    interval: 1,
                    getTitlesWidget: (
                      value,
                      meta,
                    ) {
                      return Text(
                        '${value.toInt()}',
                        style: const TextStyle(
                          fontSize: 12,
                        ),
                      );
                    },
                  ),
                ),

                topTitles: const AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: false,
                  ),
                ),

                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: false,
                  ),
                ),
              ),

              gridData: const FlGridData(
                show: true,
              ),

              borderData: FlBorderData(
                show: true,
              ),

              lineBarsData: [
                LineChartBarData(
                  spots: spots,
                  isCurved: true,
                  barWidth: 3,
                  dotData: const FlDotData(
                    show: true,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ==========================================================
  // PROGRESS ROW
  // ==========================================================

  Widget _progressRow(
    String label,
    String value,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 6,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 16,
              ),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // HEADER
  // ==========================================================

  Widget _headerCard(
    int sessions,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Icon(
              Icons.school,
              size: 55,
            ),

            const SizedBox(height: 10),

            const Text(
              'Learning Performance',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 5),

            Text(
              '$sessions completed session'
              '${sessions == 1 ? '' : 's'}',
              style: const TextStyle(
                color: Colors.grey,
              ),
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
              size: 30,
            ),

            const SizedBox(height: 8),

            Text(
              title,
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 5),

            Text(
              value,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================
  // LEARNING SUMMARY
  // ==========================================================

  String _learningSummary(
    double accuracy,
    int correct,
    int wrong,
  ) {
    if (accuracy >= 90) {
      return 'Excellent performance. '
          'The learner is demonstrating '
          'strong pattern recognition and '
          'consistent responses.';
    }

    if (accuracy >= 75) {
      return 'Good performance. '
          'The learner is showing solid '
          'progress, with some opportunities '
          'to improve accuracy.';
    }

    if (accuracy >= 50) {
      return 'Developing performance. '
          'The learner may benefit from '
          'additional practice with the '
          'patterns and response timing.';
    }

    return 'The learner may need additional '
        'practice and support to improve '
        'pattern recognition and response '
        'accuracy.';
  }

  // ==========================================================
  // CONVERSION HELPERS
  // ==========================================================

  int _toInt(dynamic value) {
    if (value is int) {
      return value;
    }

    if (value is double) {
      return value.round();
    }

    return int.tryParse(
          value?.toString() ?? '',
        ) ??
        0;
  }

  double _toDouble(dynamic value) {
    if (value is double) {
      return value;
    }

    if (value is int) {
      return value.toDouble();
    }

    return double.tryParse(
          value?.toString() ?? '',
        ) ??
        0.0;
  }
}