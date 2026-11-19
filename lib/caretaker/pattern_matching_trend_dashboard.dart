import 'dart:math' as math;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import 'caretaker_dashboard.dart';

// =============================================================
// DATA MODEL & CALCULATOR
// =============================================================

class PatternSessionPoint {
  final String sessionId;
  final int sessionIndex; // 1-based chronological index within filtered mode
  final DateTime? date;
  final int mode;
  final double? accuracy;
  final int? wrongAttempts;
  final int? completionTimeSeconds;

  const PatternSessionPoint({
    required this.sessionId,
    required this.sessionIndex,
    this.date,
    required this.mode,
    this.accuracy,
    this.wrongAttempts,
    this.completionTimeSeconds,
  });
}

class PatternTrendCalculator {
  /// Checks whether a session data map belongs to Pattern Matching.
  static bool isPatternMatchingSession(Map<String, dynamic> data) {
    final gameName = data['gameName']?.toString().toLowerCase();
    final gameId = data['gameId']?.toString().toLowerCase();

    // Legacy BLE sessions had null gameName/gameId and defaulted to Pattern Matching
    if (gameName == null && gameId == null) return true;
    if (gameName != null && gameName.contains('pattern')) return true;
    if (gameId != null && gameId.contains('pattern')) return true;
    return false;
  }

  /// Extracts completed Pattern Matching sessions sorted chronologically (oldest to newest).
  static List<Map<String, dynamic>> extractCompletedPatternSessions(
    List<Map<String, dynamic>> rawSessions,
  ) {
    final completed = rawSessions.where((s) {
      final status = s['status']?.toString().toLowerCase();
      final isCompleted = status == 'completed';
      final hasPerformance = s['levelPerformance'] is Map;
      return isCompleted && hasPerformance && isPatternMatchingSession(s);
    }).toList();

    // Sort chronologically: oldest first
    completed.sort((a, b) {
      final aStarted = a['startedAt'];
      final bStarted = b['startedAt'];
      if (aStarted is Timestamp && bStarted is Timestamp) {
        return aStarted.compareTo(bStarted);
      }
      if (aStarted is Timestamp) return -1;
      if (bStarted is Timestamp) return 1;
      return 0;
    });

    return completed;
  }

  /// Discovers all available modes from the session list.
  /// Defaults to [1, 2, 3, 4] if none are present.
  static List<int> getAvailableModes(List<Map<String, dynamic>> sessions) {
    final modes = <int>{};
    for (final s in sessions) {
      if (isPatternMatchingSession(s)) {
        final m = CaretakerSessionCard.getEffectiveMode(s);
        if (m != null) modes.add(m);
      }
    }
    final sorted = modes.toList()..sort();
    return sorted.isEmpty ? [1, 2, 3, 4] : sorted;
  }

  /// Filters completed sessions for a specific mode and builds chronological data points.
  static List<PatternSessionPoint> filterByMode(
    List<Map<String, dynamic>> completedSessions,
    int mode,
  ) {
    final modeSessions = completedSessions.where((s) {
      final m = CaretakerSessionCard.getEffectiveMode(s);
      return m == mode;
    }).toList();

    final List<PatternSessionPoint> points = [];
    for (int i = 0; i < modeSessions.length; i++) {
      final s = modeSessions[i];
      final level = s['levelPerformance'] is Map
          ? Map<String, dynamic>.from(s['levelPerformance'] as Map)
          : <String, dynamic>{};

      DateTime? date;
      final startedAt = s['startedAt'];
      if (startedAt is Timestamp) {
        date = startedAt.toDate();
      }

      final effectiveMode = CaretakerSessionCard.getEffectiveMode(s) ?? mode;

      points.add(
        PatternSessionPoint(
          sessionId: s['id']?.toString() ?? 'session_$i',
          sessionIndex: i + 1,
          date: date,
          mode: effectiveMode,
          accuracy: CaretakerSessionCard.toDouble(
            level['accuracy'] ?? level['Accuracy'],
          ),
          wrongAttempts: CaretakerSessionCard.toInt(
            level['wrongAttempts'] ?? level['Wrong Attempts'],
          ),
          completionTimeSeconds: CaretakerSessionCard.toInt(
            level['totalCompletionTime'] ?? level['Total Completion Time'],
          ),
        ),
      );
    }
    return points;
  }

  /// Calculates average accuracy for the points that have a valid accuracy.
  /// Omits null/missing values without treating them as zero.
  static double? calculateAverageAccuracy(List<PatternSessionPoint> points) {
    final validAccuracies =
        points.map((p) => p.accuracy).whereType<double>().toList();
    if (validAccuracies.isEmpty) return null;
    final sum = validAccuracies.reduce((a, b) => a + b);
    return sum / validAccuracies.length;
  }

  /// Calculates accuracy change between earliest and latest completed sessions in percentage points.
  /// Returns null if fewer than 2 sessions with valid accuracy exist.
  static double? calculateAccuracyChangePts(List<PatternSessionPoint> points) {
    final validAccuracies =
        points.map((p) => p.accuracy).whereType<double>().toList();
    if (validAccuracies.length < 2) return null;
    final first = validAccuracies.first;
    final last = validAccuracies.last;
    return last - first;
  }
}

// =============================================================
// VISUAL PERFORMANCE TREND DASHBOARD WIDGET
// =============================================================

class PatternMatchingTrendDashboard extends StatefulWidget {
  final List<Map<String, dynamic>> sessions;
  final int? initialMode;

  const PatternMatchingTrendDashboard({
    super.key,
    required this.sessions,
    this.initialMode,
  });

  @override
  State<PatternMatchingTrendDashboard> createState() =>
      _PatternMatchingTrendDashboardState();
}

class _PatternMatchingTrendDashboardState
    extends State<PatternMatchingTrendDashboard> {
  late int _selectedMode;

  @override
  void initState() {
    super.initState();
    _initSelectedMode();
  }

  @override
  void didUpdateWidget(covariant PatternMatchingTrendDashboard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.sessions != oldWidget.sessions) {
      _initSelectedMode();
    }
  }

  void _initSelectedMode() {
    final completed =
        PatternTrendCalculator.extractCompletedPatternSessions(widget.sessions);
    final available = PatternTrendCalculator.getAvailableModes(widget.sessions);

    if (widget.initialMode != null && available.contains(widget.initialMode)) {
      _selectedMode = widget.initialMode!;
      return;
    }

    // Default to the first mode that has completed sessions, or fallback to first available
    for (final m in available) {
      final points = PatternTrendCalculator.filterByMode(completed, m);
      if (points.isNotEmpty) {
        _selectedMode = m;
        return;
      }
    }

    _selectedMode = available.isNotEmpty ? available.first : 1;
  }

  @override
  Widget build(BuildContext context) {
    final availableModes =
        PatternTrendCalculator.getAvailableModes(widget.sessions);
    final completedSessions =
        PatternTrendCalculator.extractCompletedPatternSessions(widget.sessions);
    final points = PatternTrendCalculator.filterByMode(
      completedSessions,
      _selectedMode,
    );

    final avgAccuracy = PatternTrendCalculator.calculateAverageAccuracy(points);
    final changePts =
        PatternTrendCalculator.calculateAccuracyChangePts(points);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildModeSelector(availableModes),
        const SizedBox(height: 16),
        _buildSummaryCards(
          totalCompleted: points.length,
          avgAccuracy: avgAccuracy,
          changePts: changePts,
        ),
        const SizedBox(height: 20),
        if (points.isEmpty)
          _buildEmptyState()
        else ...[
          if (points.length == 1) _buildSingleSessionNotice(),
          _buildAccuracyTrendChart(points),
          const SizedBox(height: 20),
          _buildMistakesTrendChart(points),
          const SizedBox(height: 20),
          _buildCompletionTimeTrendChart(points),
        ],
      ],
    );
  }

  // =========================================================
  // MODE SELECTOR
  // =========================================================

  Widget _buildModeSelector(List<int> modes) {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.tune,
                  size: 20,
                  color: Color(0xFF3F6FF5),
                ),
                const SizedBox(width: 8),
                const Text(
                  'Select Difficulty Mode',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF0FF),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Mode $_selectedMode active',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF3F6FF5),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: modes.map((m) {
                  final isSelected = m == _selectedMode;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text('Mode $m'),
                      selected: isSelected,
                      selectedColor: const Color(0xFF3F6FF5),
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.white : Colors.black87,
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                      backgroundColor: const Color(0xFFF6F8FC),
                      onSelected: (selected) {
                        if (selected) {
                          setState(() {
                            _selectedMode = m;
                          });
                        }
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Trends and summaries reflect Mode $_selectedMode only. Metrics are not combined across difficulties.',
              style: const TextStyle(
                fontSize: 11,
                color: Colors.black45,
                fontStyle: FontStyle.italic,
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

  Widget _buildSummaryCards({
    required int totalCompleted,
    required double? avgAccuracy,
    required double? changePts,
  }) {
    String changeText;
    Color changeColor;
    IconData changeIcon;

    if (changePts == null) {
      changeText = totalCompleted == 1 ? '— (1 session)' : '—';
      changeColor = Colors.black54;
      changeIcon = Icons.horizontal_rule;
    } else {
      final sign = changePts > 0 ? '+' : '';
      changeText = '$sign${changePts.toStringAsFixed(1)} pts';
      if (changePts > 0) {
        changeColor = Colors.green.shade700;
        changeIcon = Icons.trending_up;
      } else if (changePts < 0) {
        changeColor = Colors.red.shade700;
        changeIcon = Icons.trending_down;
      } else {
        changeColor = Colors.blue.shade700;
        changeIcon = Icons.trending_flat;
      }
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = constraints.maxWidth > 600
            ? (constraints.maxWidth - 32) / 3
            : double.infinity;

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _summaryCard(
              width: cardWidth,
              icon: Icons.task_alt,
              iconColor: const Color(0xFF3F6FF5),
              title: 'Completed Sessions',
              value: '$totalCompleted',
              subtitle: 'Mode $_selectedMode total',
            ),
            _summaryCard(
              width: cardWidth,
              icon: Icons.percent,
              iconColor: Colors.teal.shade700,
              title: 'Average Accuracy',
              value: avgAccuracy != null
                  ? '${avgAccuracy.toStringAsFixed(1)}%'
                  : '—',
              subtitle: 'Mean across completed',
            ),
            _summaryCard(
              width: cardWidth,
              icon: changeIcon,
              iconColor: changeColor,
              title: 'Accuracy Change',
              value: changeText,
              valueColor: changeColor,
              subtitle: totalCompleted >= 2
                  ? 'Earliest to latest (pts)'
                  : (totalCompleted == 1
                      ? 'Requires 2+ sessions'
                      : 'No data'),
            ),
          ],
        );
      },
    );
  }

  Widget _summaryCard({
    required double width,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String value,
    Color? valueColor,
    required String subtitle,
  }) {
    return SizedBox(
      width: width == double.infinity ? null : width,
      child: Card(
        elevation: 0,
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.grey.shade200),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: iconColor.withValues(alpha: 0.1),
                child: Icon(icon, color: iconColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.black54,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      value,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: valueColor ?? Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Colors.black38,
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

  // =========================================================
  // EMPTY & SINGLE SESSION STATES
  // =========================================================

  Widget _buildEmptyState() {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Center(
          child: Column(
            children: [
              Icon(
                Icons.analytics_outlined,
                size: 48,
                color: Colors.grey.shade400,
              ),
              const SizedBox(height: 12),
              Text(
                'No Completed Sessions in Mode $_selectedMode',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Complete a Pattern Matching game in Mode $_selectedMode to begin tracking visual performance trends.',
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

  Widget _buildSingleSessionNotice() {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF0FF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF3F6FF5).withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline,
            size: 20,
            color: Color(0xFF3F6FF5),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'One completed session recorded for Mode $_selectedMode. Complete 2 or more sessions to view multi-session trend trajectories.',
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF1D357F),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // 1. ACCURACY TREND CHART (LINE GRAPH 0–100%)
  // =========================================================

  Widget _buildAccuracyTrendChart(List<PatternSessionPoint> points) {
    final validPoints = points.where((p) => p.accuracy != null).toList();

    if (validPoints.isEmpty) {
      return _buildMetricUnavailableCard(
        title: 'Accuracy Trend',
        message: 'No accuracy records found for Mode $_selectedMode.',
      );
    }

    final spots = validPoints
        .map((p) => FlSpot(p.sessionIndex.toDouble(), p.accuracy!))
        .toList();

    final isSingle = spots.length == 1;
    final minX = isSingle ? 0.0 : 1.0;
    final maxX = isSingle ? 2.0 : points.length.toDouble();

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
                  Icons.show_chart,
                  color: Color(0xFF3F6FF5),
                  size: 20,
                ),
                const SizedBox(width: 8),
                const Text(
                  'Accuracy Trend',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                _badge(
                  label: 'Y: 0–100%',
                  color: const Color(0xFF3F6FF5),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'Chronological accuracy percentage progression',
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 230,
              child: LineChart(
                LineChartData(
                  minX: minX,
                  maxX: maxX,
                  minY: 0,
                  maxY: 100,
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 42,
                        interval: 25,
                        getTitlesWidget: (value, meta) {
                          if (value < 0 || value > 100) {
                            return const SizedBox.shrink();
                          }
                          return Text(
                            '${value.toInt()}%',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.black54,
                            ),
                          );
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 30,
                        interval: 1,
                        getTitlesWidget: (value, meta) {
                          final idx = value.toInt();
                          if (value != idx.toDouble() ||
                              idx < 1 ||
                              idx > points.length) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              'S$idx',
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
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                  ),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: 25,
                    getDrawingHorizontalLine: (value) => FlLine(
                      color: Colors.grey.shade200,
                      strokeWidth: 1,
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  lineBarsData: [
                    LineChartBarData(
                      spots: spots,
                      isCurved: !isSingle,
                      curveSmoothness: 0.35,
                      color: const Color(0xFF3F6FF5),
                      barWidth: 3,
                      isStrokeCapRound: true,
                      dotData: FlDotData(
                        show: true,
                        getDotPainter: (spot, percent, barData, index) =>
                            FlDotCirclePainter(
                          radius: 5,
                          color: const Color(0xFF3F6FF5),
                          strokeWidth: 2,
                          strokeColor: Colors.white,
                        ),
                      ),
                      belowBarData: BarAreaData(
                        show: true,
                        color: const Color(0xFF3F6FF5).withValues(alpha: 0.1),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            _chartFooterLegend(
              legend: '● Accuracy (%)',
              color: const Color(0xFF3F6FF5),
              xAxisNote: 'X-axis: S1 (earliest) → S${points.length} (latest)',
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // 2. MISTAKES TREND CHART (BAR GRAPH)
  // =========================================================

  Widget _buildMistakesTrendChart(List<PatternSessionPoint> points) {
    final validPoints = points.where((p) => p.wrongAttempts != null).toList();

    if (validPoints.isEmpty) {
      return _buildMetricUnavailableCard(
        title: 'Mistakes Trend',
        message: 'No mistake counts recorded for Mode $_selectedMode.',
      );
    }

    int maxMistakes = 0;
    for (final p in validPoints) {
      if (p.wrongAttempts! > maxMistakes) {
        maxMistakes = p.wrongAttempts!;
      }
    }

    final double maxY =
        maxMistakes < 4 ? 4.0 : (maxMistakes * 1.25).ceilToDouble();
    final double yInterval = maxY <= 6 ? 1.0 : (maxY / 4).ceilToDouble();

    final barGroups = validPoints.map((p) {
      return BarChartGroupData(
        x: p.sessionIndex,
        barRods: [
          BarChartRodData(
            toY: p.wrongAttempts!.toDouble(),
            color: Colors.red.shade400,
            width: points.length > 8 ? 12 : 18,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(5)),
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
                  Icons.bar_chart,
                  color: Colors.red.shade700,
                  size: 20,
                ),
                const SizedBox(width: 8),
                const Text(
                  'Mistakes Trend',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                _badge(
                  label: 'Wrong attempts',
                  color: Colors.red.shade700,
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'Wrong button attempts per session (lower is better)',
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 230,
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
                        interval: yInterval,
                        getTitlesWidget: (value, meta) {
                          if (value < 0) return const SizedBox.shrink();
                          return Text(
                            '${value.toInt()}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.black54,
                            ),
                          );
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 30,
                        interval: 1,
                        getTitlesWidget: (value, meta) {
                          final idx = value.toInt();
                          if (value != idx.toDouble() ||
                              idx < 1 ||
                              idx > points.length) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              'S$idx',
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
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                  ),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: yInterval,
                    getDrawingHorizontalLine: (value) => FlLine(
                      color: Colors.grey.shade200,
                      strokeWidth: 1,
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  barGroups: barGroups,
                ),
              ),
            ),
            const SizedBox(height: 8),
            _chartFooterLegend(
              legend: '■ Mistakes (wrong attempts)',
              color: Colors.red.shade700,
              xAxisNote: 'X-axis: S1 (earliest) → S${points.length} (latest)',
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // 3. COMPLETION TIME TREND CHART (LINE GRAPH)
  // =========================================================

  Widget _buildCompletionTimeTrendChart(List<PatternSessionPoint> points) {
    final validPoints =
        points.where((p) => p.completionTimeSeconds != null).toList();

    if (validPoints.isEmpty) {
      return _buildMetricUnavailableCard(
        title: 'Completion Time Trend',
        message: 'No completion times recorded for Mode $_selectedMode.',
      );
    }

    final spots = validPoints
        .map((p) => FlSpot(
              p.sessionIndex.toDouble(),
              p.completionTimeSeconds!.toDouble(),
            ))
        .toList();

    final isSingle = spots.length == 1;
    final minX = isSingle ? 0.0 : 1.0;
    final maxX = isSingle ? 2.0 : points.length.toDouble();

    double maxTime = 10;
    for (final s in spots) {
      if (s.y > maxTime) maxTime = s.y;
    }
    final maxY = (maxTime * 1.25).ceilToDouble();
    final interval = math.max(10.0, (maxY / 4).ceilToDouble());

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
                  'Completion Time Trend',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                _badge(
                  label: 'Seconds (s)',
                  color: Colors.teal.shade700,
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'Total session duration in seconds (lower is faster)',
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 230,
              child: LineChart(
                LineChartData(
                  minX: minX,
                  maxX: maxX,
                  minY: 0,
                  maxY: maxY,
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 42,
                        interval: interval,
                        getTitlesWidget: (value, meta) {
                          if (value < 0) return const SizedBox.shrink();
                          return Text(
                            '${value.toInt()}s',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.black54,
                            ),
                          );
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 30,
                        interval: 1,
                        getTitlesWidget: (value, meta) {
                          final idx = value.toInt();
                          if (value != idx.toDouble() ||
                              idx < 1 ||
                              idx > points.length) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              'S$idx',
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
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                  ),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: interval,
                    getDrawingHorizontalLine: (value) => FlLine(
                      color: Colors.grey.shade200,
                      strokeWidth: 1,
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  lineBarsData: [
                    LineChartBarData(
                      spots: spots,
                      isCurved: !isSingle,
                      curveSmoothness: 0.35,
                      color: Colors.teal.shade700,
                      barWidth: 3,
                      isStrokeCapRound: true,
                      dotData: FlDotData(
                        show: true,
                        getDotPainter: (spot, percent, barData, index) =>
                            FlDotCirclePainter(
                          radius: 5,
                          color: Colors.teal.shade700,
                          strokeWidth: 2,
                          strokeColor: Colors.white,
                        ),
                      ),
                      belowBarData: BarAreaData(
                        show: true,
                        color: Colors.teal.shade700.withValues(alpha: 0.1),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            _chartFooterLegend(
              legend: '● Duration (seconds)',
              color: Colors.teal.shade700,
              xAxisNote: 'X-axis: S1 (earliest) → S${points.length} (latest)',
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // HELPER WIDGETS
  // =========================================================

  Widget _badge({required String label, required Color color}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  Widget _chartFooterLegend({
    required String legend,
    required Color color,
    required String xAxisNote,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          legend,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
        Text(
          xAxisNote,
          style: const TextStyle(
            fontSize: 11,
            color: Colors.black45,
          ),
        ),
      ],
    );
  }

  Widget _buildMetricUnavailableCard({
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
        padding: const EdgeInsets.all(20),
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
            const SizedBox(height: 8),
            Text(
              message,
              style: const TextStyle(
                fontSize: 13,
                color: Colors.black54,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
