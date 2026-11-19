import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import 'caretaker_dashboard.dart';

// =============================================================
// PATTERN DETAIL DATA MODEL
// =============================================================

class PatternDetailItem {
  final String id;
  final int patternNumber;
  final int? mode;
  final double? accuracy;
  final int? correctAttempts;
  final int? wrongAttempts;
  final int? totalAttempts;
  final int? completionTimeSeconds;
  final DateTime? timestamp;

  const PatternDetailItem({
    required this.id,
    required this.patternNumber,
    this.mode,
    this.accuracy,
    this.correctAttempts,
    this.wrongAttempts,
    this.totalAttempts,
    this.completionTimeSeconds,
    this.timestamp,
  });

  factory PatternDetailItem.fromMap(String docId, Map<String, dynamic> data) {
    int? pNum = CaretakerSessionCard.toInt(
      data['patternNumber'] ?? data['Pattern'] ?? data['pattern_no'] ?? data['patternNo'],
    );

    if (pNum == null) {
      final parts = docId.split('_');
      if (parts.length > 1) {
        pNum = int.tryParse(parts.last);
      }
    }
    pNum ??= 1;

    final acc = CaretakerSessionCard.toDouble(
      data['accuracy'] ?? data['Accuracy'],
    );
    final correct = CaretakerSessionCard.toInt(
      data['correctAttempts'] ?? data['Correct Attempts'],
    );
    final wrong = CaretakerSessionCard.toInt(
      data['wrongAttempts'] ?? data['Wrong Attempts'],
    );
    final total = CaretakerSessionCard.toInt(
      data['totalAttempts'] ?? data['Total Attempts'],
    );
    final timeSec = CaretakerSessionCard.toInt(
      data['completionTime'] ?? data['Completion Time'] ?? data['totalCompletionTime'],
    );
    final mode = CaretakerSessionCard.toInt(
      data['mode'] ?? data['Mode'],
    );

    DateTime? ts;
    final rawTs = data['timestamp'];
    if (rawTs is Timestamp) {
      ts = rawTs.toDate();
    }

    return PatternDetailItem(
      id: docId,
      patternNumber: pNum,
      mode: mode,
      accuracy: acc,
      correctAttempts: correct,
      wrongAttempts: wrong,
      totalAttempts: total,
      completionTimeSeconds: timeSec,
      timestamp: ts,
    );
  }
}

// =============================================================
// PATTERN SESSION DETAIL PAGE
// =============================================================

class PatternSessionDetailPage extends StatelessWidget {
  final String sessionId;
  final Map<String, dynamic> sessionData;
  final String? childName;
  final FirebaseFirestore? firestore;
  final Stream<List<Map<String, dynamic>>>? patternsStream;

  const PatternSessionDetailPage({
    super.key,
    required this.sessionId,
    required this.sessionData,
    this.childName,
    this.firestore,
    this.patternsStream,
  });

  Stream<List<Map<String, dynamic>>> _getPatternsStream() {
    if (patternsStream != null) {
      return patternsStream!;
    }

    try {
      final db = firestore ?? FirebaseFirestore.instance;
      return db
          .collection('sessions')
          .doc(sessionId)
          .collection('patterns')
          .orderBy('patternNumber')
          .snapshots()
          .map((snapshot) => snapshot.docs
              .map((doc) => {
                    'id': doc.id,
                    ...doc.data(),
                  })
              .toList());
    } catch (e) {
      return Stream.error(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = sessionData['status']?.toString().toLowerCase() ?? 'active';
    final isCompleted = status == 'completed';
    final isInterrupted = status == 'interrupted';

    final effectiveMode = CaretakerSessionCard.getEffectiveMode(sessionData);
    final modeText = effectiveMode != null ? 'Mode $effectiveMode' : 'Mode —';

    final startedAt = sessionData['startedAt'];
    String dateText = 'Date unavailable';
    if (startedAt is Timestamp) {
      final date = startedAt.toDate();
      final day = date.day.toString().padLeft(2, '0');
      final month = date.month.toString().padLeft(2, '0');
      final year = date.year.toString();
      final hour = date.hour.toString().padLeft(2, '0');
      final minute = date.minute.toString().padLeft(2, '0');
      dateText = '$day/$month/$year $hour:$minute';
    }

    final levelPerformance = sessionData['levelPerformance'];
    final Map<String, dynamic>? level = levelPerformance is Map
        ? Map<String, dynamic>.from(levelPerformance)
        : null;

    final double? authoritativeAccuracy = isCompleted && level != null
        ? CaretakerSessionCard.toDouble(level['accuracy'] ?? level['Accuracy'])
        : null;

    final int? authoritativeMistakes = isCompleted && level != null
        ? CaretakerSessionCard.toInt(level['wrongAttempts'] ?? level['Wrong Attempts'])
        : null;

    final int? authoritativeTime = isCompleted && level != null
        ? CaretakerSessionCard.toInt(level['totalCompletionTime'] ?? level['Total Completion Time'])
        : null;

    final int? authoritativePatterns = isCompleted && level != null
        ? CaretakerSessionCard.toInt(level['totalPatterns'] ?? level['Total Patterns'])
        : null;

    final childDisplayName = childName != null && childName!.trim().isNotEmpty
        ? childName!.trim()
        : 'Child';

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: AppBar(
        title: Text(
          '$childDisplayName — Session Details',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0.5,
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _getPatternsStream(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _buildErrorState(context, snapshot.error.toString());
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text(
                    'Loading pattern breakdown...',
                    style: TextStyle(color: Colors.black54),
                  ),
                ],
              ),
            );
          }

          final rawList = snapshot.data ?? [];
          final items = rawList
              .map((map) => PatternDetailItem.fromMap(
                    map['id']?.toString() ?? 'pattern_0',
                    map,
                  ))
              .toList()
            ..sort((a, b) => a.patternNumber.compareTo(b.patternNumber));

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSessionHeaderCard(
                  context: context,
                  dateText: dateText,
                  modeText: modeText,
                  status: status,
                  isCompleted: isCompleted,
                  isInterrupted: isInterrupted,
                  authoritativeAccuracy: authoritativeAccuracy,
                  authoritativeMistakes: authoritativeMistakes,
                  authoritativeTime: authoritativeTime,
                  authoritativePatterns: authoritativePatterns,
                  patternsSavedCount: items.length,
                ),
                if (isInterrupted) ...[
                  const SizedBox(height: 16),
                  _buildInterruptedNotice(items.length),
                ],
                const SizedBox(height: 24),
                if (items.isEmpty)
                  _buildEmptyPatternsState(isInterrupted)
                else ...[
                  const Text(
                    'Pattern Analytics',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Visual comparison of individual pattern performance',
                    style: TextStyle(fontSize: 13, color: Colors.black54),
                  ),
                  const SizedBox(height: 16),
                  _buildAccuracyBarChart(items),
                  const SizedBox(height: 20),
                  _buildMistakesBarChart(items),
                  const SizedBox(height: 20),
                  _buildCompletionTimeBarChart(items),
                  const SizedBox(height: 28),
                  Row(
                    children: [
                      const Icon(
                        Icons.format_list_numbered,
                        color: Color(0xFF3F6FF5),
                        size: 22,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Pattern Breakdown (${items.length} ${items.length == 1 ? "pattern" : "patterns"})',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ...items.map((item) => _buildPatternItemCard(item)),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  // =========================================================
  // SESSION HEADER & SUMMARY CARDS
  // =========================================================

  Widget _buildSessionHeaderCard({
    required BuildContext context,
    required String dateText,
    required String modeText,
    required String status,
    required bool isCompleted,
    required bool isInterrupted,
    required double? authoritativeAccuracy,
    required int? authoritativeMistakes,
    required int? authoritativeTime,
    required int? authoritativePatterns,
    required int patternsSavedCount,
  }) {
    final accuracyStr = authoritativeAccuracy != null
        ? '${authoritativeAccuracy.toStringAsFixed(1)}%'
        : (isCompleted ? '—' : (isInterrupted ? 'Interrupted' : 'In Progress'));

    final mistakesStr = authoritativeMistakes != null
        ? '$authoritativeMistakes'
        : (isCompleted ? '—' : '—');

    final timeStr = authoritativeTime != null
        ? CaretakerSessionCard.formatDuration(authoritativeTime)
        : (isCompleted ? '—' : '—');

    final patternsStr = authoritativePatterns != null
        ? '$authoritativePatterns'
        : (patternsSavedCount > 0 ? '$patternsSavedCount saved' : '—');

    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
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
                      const Text(
                        'Pattern Matching',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        dateText,
                        style: const TextStyle(
                          color: Colors.black54,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: isCompleted
                        ? Colors.green.shade50
                        : (isInterrupted
                            ? Colors.orange.shade50
                            : Colors.blue.shade50),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isCompleted
                          ? Colors.green.shade200
                          : (isInterrupted
                              ? Colors.orange.shade300
                              : Colors.blue.shade200),
                    ),
                  ),
                  child: Text(
                    isCompleted
                        ? 'Completed'
                        : (isInterrupted ? 'Interrupted' : 'Active'),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: isCompleted
                          ? Colors.green.shade800
                          : (isInterrupted
                              ? Colors.orange.shade800
                              : Colors.blue.shade800),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF0FF),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    modeText,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF3F6FF5),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            const Divider(height: 1),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: _statColumn(
                    title: 'Authoritative Accuracy',
                    value: accuracyStr,
                    color: authoritativeAccuracy != null
                        ? (authoritativeAccuracy >= 80
                            ? Colors.green.shade700
                            : authoritativeAccuracy >= 50
                                ? Colors.orange.shade800
                                : Colors.red.shade700)
                        : Colors.black87,
                  ),
                ),
                Expanded(
                  child: _statColumn(
                    title: 'Total Mistakes',
                    value: mistakesStr,
                    color: authoritativeMistakes != null && authoritativeMistakes > 0
                        ? Colors.red.shade700
                        : Colors.black87,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _statColumn(
                    title: 'Completion Time',
                    value: timeStr,
                    color: Colors.teal.shade700,
                  ),
                ),
                Expanded(
                  child: _statColumn(
                    title: 'Total Patterns',
                    value: patternsStr,
                    color: Colors.indigo.shade600,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _statColumn({
    required String title,
    required String value,
    required Color color,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 11,
            color: Colors.black45,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildInterruptedNotice(int savedPatternsCount) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.orange.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.orange.shade200),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.warning_amber_rounded,
            color: Colors.orange.shade800,
            size: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Session Interrupted',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Colors.orange.shade900,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  savedPatternsCount > 0
                      ? 'Gameplay ended early. Only the $savedPatternsCount pattern(s) completed prior to disconnection are displayed below.'
                      : 'Gameplay was interrupted before any individual pattern performance could be completed and saved.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.orange.shade900,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // 1. ACCURACY PER PATTERN BAR CHART
  // =========================================================

  Widget _buildAccuracyBarChart(List<PatternDetailItem> items) {
    final valid = items.where((p) => p.accuracy != null).toList();
    if (valid.isEmpty) {
      return _buildUnavailableChartCard(
        title: 'Accuracy per Pattern',
        message: 'No accuracy records saved for individual patterns in this session.',
      );
    }

    final barGroups = valid.map((p) {
      final acc = p.accuracy!;
      final color = acc >= 80
          ? Colors.green.shade600
          : (acc >= 50 ? Colors.orange.shade700 : Colors.red.shade600);

      return BarChartGroupData(
        x: p.patternNumber,
        barRods: [
          BarChartRodData(
            toY: acc,
            color: color,
            width: items.length > 8 ? 14 : 22,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
          ),
        ],
      );
    }).toList();

    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.percent,
                  color: Color(0xFF2E7D32),
                  size: 20,
                ),
                const SizedBox(width: 8),
                const Text(
                  'Accuracy per Pattern',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '0–100%',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Colors.green.shade800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'Individual pattern accuracy percentage',
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 210,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  minY: 0,
                  maxY: 100,
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 36,
                        interval: 25,
                        getTitlesWidget: (value, meta) {
                          if (value % 25 != 0) return const SizedBox.shrink();
                          return Text(
                            '${value.toInt()}%',
                            style: const TextStyle(
                              fontSize: 10,
                              color: Colors.black45,
                            ),
                          );
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              'P${value.toInt()}',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Colors.black54,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  ),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: 25,
                    getDrawingHorizontalLine: (_) => FlLine(
                      color: Colors.grey.shade200,
                      strokeWidth: 1,
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  barGroups: barGroups,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _legendDot('≥80%', Colors.green.shade600),
                const SizedBox(width: 14),
                _legendDot('50–79%', Colors.orange.shade700),
                const SizedBox(width: 14),
                _legendDot('<50%', Colors.red.shade600),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // 2. MISTAKES PER PATTERN BAR CHART
  // =========================================================

  Widget _buildMistakesBarChart(List<PatternDetailItem> items) {
    final valid = items.where((p) => p.wrongAttempts != null).toList();
    if (valid.isEmpty) {
      return _buildUnavailableChartCard(
        title: 'Mistakes per Pattern',
        message: 'No mistake counts recorded for individual patterns in this session.',
      );
    }

    int maxMistakes = 0;
    for (final p in valid) {
      if (p.wrongAttempts! > maxMistakes) {
        maxMistakes = p.wrongAttempts!;
      }
    }

    final double maxY = maxMistakes < 4 ? 4.0 : (maxMistakes * 1.25).ceilToDouble();
    final double interval = maxY <= 6 ? 1.0 : (maxY / 4).ceilToDouble();

    final barGroups = valid.map((p) {
      return BarChartGroupData(
        x: p.patternNumber,
        barRods: [
          BarChartRodData(
            toY: p.wrongAttempts!.toDouble(),
            color: Colors.red.shade400,
            width: items.length > 8 ? 14 : 22,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
          ),
        ],
      );
    }).toList();

    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.cancel_outlined,
                  color: Colors.red.shade700,
                  size: 20,
                ),
                const SizedBox(width: 8),
                const Text(
                  'Mistakes per Pattern',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Wrong attempts',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Colors.red.shade800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'Wrong button presses per pattern (lower is better)',
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 210,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  minY: 0,
                  maxY: maxY,
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 28,
                        interval: interval,
                        getTitlesWidget: (value, meta) {
                          if (value % interval != 0) return const SizedBox.shrink();
                          return Text(
                            '${value.toInt()}',
                            style: const TextStyle(
                              fontSize: 10,
                              color: Colors.black45,
                            ),
                          );
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              'P${value.toInt()}',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Colors.black54,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  ),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: interval,
                    getDrawingHorizontalLine: (_) => FlLine(
                      color: Colors.grey.shade200,
                      strokeWidth: 1,
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  barGroups: barGroups,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // 3. COMPLETION TIME PER PATTERN BAR CHART
  // =========================================================

  Widget _buildCompletionTimeBarChart(List<PatternDetailItem> items) {
    final valid = items.where((p) => p.completionTimeSeconds != null).toList();
    if (valid.isEmpty) {
      return _buildUnavailableChartCard(
        title: 'Completion Time per Pattern',
        message: 'No completion durations recorded for individual patterns in this session.',
      );
    }

    int maxSeconds = 0;
    for (final p in valid) {
      if (p.completionTimeSeconds! > maxSeconds) {
        maxSeconds = p.completionTimeSeconds!;
      }
    }

    final double maxY = maxSeconds < 10 ? 10.0 : (maxSeconds * 1.25).ceilToDouble();
    final double interval = maxY <= 12 ? 2.0 : (maxY / 4).ceilToDouble();

    final barGroups = valid.map((p) {
      return BarChartGroupData(
        x: p.patternNumber,
        barRods: [
          BarChartRodData(
            toY: p.completionTimeSeconds!.toDouble(),
            color: Colors.teal.shade500,
            width: items.length > 8 ? 14 : 22,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
          ),
        ],
      );
    }).toList();

    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.timer_outlined,
                  color: Colors.teal.shade700,
                  size: 20,
                ),
                const SizedBox(width: 8),
                const Text(
                  'Completion Time per Pattern',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.teal.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Seconds',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Colors.teal.shade800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'Seconds taken to complete each pattern (lower is better)',
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 210,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  minY: 0,
                  maxY: maxY,
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 32,
                        interval: interval,
                        getTitlesWidget: (value, meta) {
                          if (value % interval != 0) return const SizedBox.shrink();
                          return Text(
                            '${value.toInt()}s',
                            style: const TextStyle(
                              fontSize: 10,
                              color: Colors.black45,
                            ),
                          );
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              'P${value.toInt()}',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Colors.black54,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  ),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: interval,
                    getDrawingHorizontalLine: (_) => FlLine(
                      color: Colors.grey.shade200,
                      strokeWidth: 1,
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  barGroups: barGroups,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // PATTERN ITEM CARD (CHRONOLOGICAL BREAKDOWN LIST)
  // =========================================================

  Widget _buildPatternItemCard(PatternDetailItem item) {
    final accuracyStr = item.accuracy != null
        ? '${item.accuracy!.toStringAsFixed(1)}%'
        : '—';

    final correctStr = item.correctAttempts != null ? '${item.correctAttempts}' : '—';
    final mistakesStr = item.wrongAttempts != null ? '${item.wrongAttempts}' : '—';
    final totalAttemptsStr = item.totalAttempts != null ? '${item.totalAttempts}' : '—';
    final timeStr = item.completionTimeSeconds != null
        ? '${item.completionTimeSeconds}s'
        : '—';

    final Color badgeColor = item.accuracy != null
        ? (item.accuracy! >= 80
            ? Colors.green.shade700
            : (item.accuracy! >= 50
                ? Colors.orange.shade800
                : Colors.red.shade700))
        : Colors.black54;

    return Card(
      elevation: 0,
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF0FF),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Pattern ${item.patternNumber}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: Color(0xFF1D357F),
                    ),
                  ),
                ),
                if (item.mode != null) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'Mode ${item.mode}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Colors.black54,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
                const Spacer(),
                Text(
                  accuracyStr,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: badgeColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _patternMetricPill(
                    icon: Icons.check_circle_outline,
                    label: 'Correct',
                    value: correctStr,
                    color: Colors.green.shade700,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _patternMetricPill(
                    icon: Icons.cancel_outlined,
                    label: 'Mistakes',
                    value: mistakesStr,
                    color: item.wrongAttempts != null && item.wrongAttempts! > 0
                        ? Colors.red.shade700
                        : Colors.black54,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _patternMetricPill(
                    icon: Icons.touch_app_outlined,
                    label: 'Total Attempts',
                    value: totalAttemptsStr,
                    color: Colors.indigo.shade600,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _patternMetricPill(
                    icon: Icons.timer_outlined,
                    label: 'Time',
                    value: timeStr,
                    color: Colors.teal.shade700,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _patternMetricPill({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F9FC),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: Colors.black54,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // HELPER STATES & WIDGETS
  // =========================================================

  Widget _buildEmptyPatternsState(bool isInterrupted) {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Center(
          child: Column(
            children: [
              Icon(
                Icons.grid_off_outlined,
                size: 48,
                color: Colors.grey.shade400,
              ),
              const SizedBox(height: 12),
              const Text(
                'No Pattern Records Found',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                isInterrupted
                    ? 'This session was interrupted before any pattern was completed and saved to Firestore.'
                    : 'Individual pattern records were not saved for this session or are currently empty.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: Colors.black54,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Card(
          elevation: 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: Colors.red.shade100),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.error_outline,
                  color: Colors.red.shade700,
                  size: 48,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Failed to Load Pattern Records',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Could not retrieve pattern details: $error\nPlease verify your network connection and permissions.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.black54,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUnavailableChartCard({
    required String title,
    required String message,
  }) {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              style: const TextStyle(
                fontSize: 12,
                color: Colors.black54,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _legendDot(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: Colors.black54,
          ),
        ),
      ],
    );
  }
}
