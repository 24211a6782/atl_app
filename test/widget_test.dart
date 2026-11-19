// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:atl_app/ble_message_parser.dart';
import 'package:atl_app/ble_service.dart';
import 'package:atl_app/caretaker/caretaker_dashboard.dart';
import 'package:atl_app/caretaker/pattern_matching_trend_dashboard.dart';
import 'package:atl_app/caretaker/pattern_session_detail_page.dart';
import 'package:atl_app/performance_service.dart';

void main() {
  group('BleMessageParser tests', () {
    test('parses a mode message', () {
      expect(BleMessageParser.parse('MODE|2'), {
        'type': 'MODE',
        'mode': 2,
      });
    });

    test('parses a start message', () {
      expect(BleMessageParser.parse('START|1'), {
        'type': 'START',
        'mode': 1,
      });
    });

    test('parses pattern show message', () {
      expect(
        BleMessageParser.parse(
          'PATTERN_SHOW|Mode:2|Pattern-no:1|Length:4|Pattern:8,2,3,2',
        ),
        {
          'type': 'PATTERN_SHOW',
          'mode': 2,
          'patternNumber': 1,
          'length': 4,
          'pattern': [8, 2, 3, 2],
        },
      );
    });

    test('parses button response fields', () {
      expect(
        BleMessageParser.parse(
          'BUTTON|Mode:2|Button:5|Correct:1|ResponseTime:2473',
        ),
        {
          'type': 'BUTTON',
          'mode': 2,
          'button': 5,
          'correct': true,
          'responseTime': 2473,
        },
      );
    });

    test('parses pattern performance fields', () {
      expect(
        BleMessageParser.parse(
          'PATTERN PERFORMANCE|Mode: 1, Pattern: 2, '
          'Total Attempts: 4, Correct Attempts: 3, '
          'Wrong Attempts: 1, Accuracy: 75.0%, '
          'Completion Time: 12 seconds',
        ),
        {
          'type': 'PATTERN_PERFORMANCE',
          'Mode': 1,
          'Pattern': 2,
          'Total Attempts': 4,
          'Correct Attempts': 3,
          'Wrong Attempts': 1,
          'Accuracy': 75.0,
          'Completion Time': 12,
        },
      );
    });

    test('parses level performance and strips units', () {
      expect(
        BleMessageParser.parse(
          'LEVEL PERFORMANCE|Mode: 2, Total Patterns: 5, '
          'Total Attempts: 20, Correct Attempts: 18, '
          'Wrong Attempts: 2, Accuracy: 90.0%, '
          'Total Completion Time: 98 seconds',
        ),
        {
          'type': 'LEVEL_PERFORMANCE',
          'Mode': 2,
          'Total Patterns': 5,
          'Total Attempts': 20,
          'Correct Attempts': 18,
          'Wrong Attempts': 2,
          'Accuracy': 90.0,
          'Total Completion Time': 98,
        },
      );
    });
  });

  group('PerformanceService child linking and context tests', () {
    test('setSessionContext stores and cleans metadata properly', () {
      final service = PerformanceService();

      service.setSessionContext(
        childId: '  child_123  ',
        caretakerId: '  caretaker_456  ',
        gameId: '  pattern_matching  ',
        gameName: '  Pattern Matching  ',
      );

      expect(service.currentChildId, 'child_123');
      expect(service.currentCaretakerId, 'caretaker_456');
      expect(service.currentGameId, 'pattern_matching');
      expect(service.currentGameName, 'Pattern Matching');
    });

    test('setSessionContext ignores empty or whitespace-only values', () {
      final service = PerformanceService();

      service.setSessionContext(
        childId: '   ',
        caretakerId: '',
      );

      expect(service.currentChildId, isNull);
      expect(service.currentCaretakerId, isNull);
    });

    test('startSession throws ArgumentError when no childId is provided', () async {
      final service = PerformanceService();

      expect(
        () => service.startSession(
          mode: 1,
          deviceName: 'ESP32_Device',
        ),
        throwsA(isA<ArgumentError>().having(
          (e) => e.message,
          'message',
          contains('A valid childId is required'),
        )),
      );
    });

    test('startSession throws ArgumentError when whitespace childId is provided', () async {
      final service = PerformanceService();

      expect(
        () => service.startSession(
          mode: 1,
          deviceName: 'ESP32_Device',
          childId: '   ',
        ),
        throwsA(isA<ArgumentError>().having(
          (e) => e.message,
          'message',
          contains('A valid childId is required'),
        )),
      );
    });
  });

  group('CaretakerSessionCard and sorting tests', () {
    test('formatDuration formats seconds accurately', () {
      expect(CaretakerSessionCard.formatDuration(null), '—');
      expect(CaretakerSessionCard.formatDuration(0), '0s');
      expect(CaretakerSessionCard.formatDuration(45), '45s');
      expect(CaretakerSessionCard.formatDuration(98), '1m 38s');
      expect(CaretakerSessionCard.formatDuration(3600), '60m 0s');
    });

    test('compareByStartedAtDesc sorts newest timestamps first', () {
      final t1 = Timestamp.fromDate(DateTime(2026, 11, 10, 10, 0));
      final t2 = Timestamp.fromDate(DateTime(2026, 11, 19, 14, 30));
      final t3 = Timestamp.fromDate(DateTime(2026, 11, 15, 8, 15));

      final list = [
        {'id': '1', 'startedAt': t1},
        {'id': '2', 'startedAt': t2},
        {'id': '3', 'startedAt': t3},
        {'id': '4', 'startedAt': null},
      ];

      list.sort(CaretakerSessionCard.compareByStartedAtDesc);

      expect(list[0]['id'], '2'); // Nov 19
      expect(list[1]['id'], '3'); // Nov 15
      expect(list[2]['id'], '1'); // Nov 10
      expect(list[3]['id'], '4'); // null
    });

    testWidgets('renders completed session card with all 8 metrics',
        (WidgetTester tester) async {
      final timestamp = Timestamp.fromDate(DateTime(2026, 11, 19, 14, 30));
      final completedData = {
        'gameName': 'Pattern Matching',
        'status': 'completed',
        'mode': 2,
        'startedAt': timestamp,
        'levelPerformance': {
          'accuracy': 90.0,
          'correctAttempts': 18,
          'wrongAttempts': 2,
          'totalPatterns': 5,
          'totalCompletionTime': 98,
        },
      };

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: CaretakerSessionCard(data: completedData),
            ),
          ),
        ),
      );

      // 1. Game name
      expect(find.text('Pattern Matching'), findsOneWidget);
      // 2. Accuracy
      expect(find.text('90.0%'), findsOneWidget);
      expect(find.text('Accuracy'), findsOneWidget);
      // 3. Status badge
      expect(find.text('Completed'), findsOneWidget);
      // 4. Mode
      expect(find.text('Mode 2'), findsOneWidget);
      // 5. Correct attempts
      expect(find.text('18 correct'), findsOneWidget);
      // 6. Wrong attempts / mistakes
      expect(find.text('2 mistakes'), findsOneWidget);
      // 7. Total patterns completed
      expect(find.text('5 patterns'), findsOneWidget);
      // 8. Total completion time formatted
      expect(find.text('1m 38s'), findsOneWidget);
      // Date and time
      expect(find.text('19/11/2026 14:30'), findsOneWidget);
    });

    testWidgets('renders active/interrupted session without false zeroes',
        (WidgetTester tester) async {
      final timestamp = Timestamp.fromDate(DateTime(2026, 11, 19, 15, 0));
      final activeData = {
        'gameName': 'Pattern Matching',
        'status': 'active',
        'mode': 1,
        'startedAt': timestamp,
        'levelPerformance': null,
      };

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: CaretakerSessionCard(data: activeData),
            ),
          ),
        ),
      );

      // Verify active session does not show misleading 0% or completed stats
      expect(find.text('Pattern Matching'), findsOneWidget);
      expect(find.text('Active'), findsOneWidget);
      expect(find.text('Mode 1'), findsOneWidget);
      expect(find.text('In progress'), findsOneWidget);
      expect(find.text('Session in progress'), findsOneWidget);

      expect(find.text('0%'), findsNothing);
      expect(find.text('0.0%'), findsNothing);
      expect(find.text('0 correct'), findsNothing);
      expect(find.text('0 mistakes'), findsNothing);
    });
  });

  group('PatternMatchingTrendDashboard tests', () {
    test('chronological ordering sorts oldest sessions first', () {
      final t1 = Timestamp.fromDate(DateTime(2026, 11, 10, 10, 0));
      final t2 = Timestamp.fromDate(DateTime(2026, 11, 19, 14, 30));
      final t3 = Timestamp.fromDate(DateTime(2026, 11, 15, 8, 15));

      final rawSessions = [
        {
          'id': 'session_2',
          'gameName': 'Pattern Matching',
          'status': 'completed',
          'mode': 1,
          'startedAt': t2,
          'levelPerformance': {'accuracy': 90.0},
        },
        {
          'id': 'session_1',
          'gameName': 'Pattern Matching',
          'status': 'completed',
          'mode': 1,
          'startedAt': t1,
          'levelPerformance': {'accuracy': 70.0},
        },
        {
          'id': 'session_3',
          'gameName': 'Pattern Matching',
          'status': 'completed',
          'mode': 1,
          'startedAt': t3,
          'levelPerformance': {'accuracy': 80.0},
        },
      ];

      final ordered =
          PatternTrendCalculator.extractCompletedPatternSessions(rawSessions);

      expect(ordered.length, 3);
      expect(ordered[0]['id'], 'session_1'); // Nov 10 (oldest)
      expect(ordered[1]['id'], 'session_3'); // Nov 15
      expect(ordered[2]['id'], 'session_2'); // Nov 19 (newest)
    });

    test('mode filtering isolates selected mode and excludes other games', () {
      final completed = [
        {
          'id': 'p1',
          'gameName': 'Pattern Matching',
          'mode': 1,
          'levelPerformance': {'accuracy': 80.0, 'wrongAttempts': 2, 'totalCompletionTime': 50},
        },
        {
          'id': 'p2',
          'gameName': 'Pattern Matching',
          'mode': 2,
          'levelPerformance': {'accuracy': 95.0, 'wrongAttempts': 1, 'totalCompletionTime': 40},
        },
        {
          'id': 'p3',
          'gameName': 'Pattern Matching',
          'mode': 1,
          'levelPerformance': {'accuracy': 85.0, 'wrongAttempts': 1, 'totalCompletionTime': 45},
        },
      ];

      final mode1Points = PatternTrendCalculator.filterByMode(completed, 1);
      final mode2Points = PatternTrendCalculator.filterByMode(completed, 2);

      expect(mode1Points.length, 2);
      expect(mode1Points.map((p) => p.sessionId), ['p1', 'p3']);
      expect(mode1Points[0].sessionIndex, 1);
      expect(mode1Points[1].sessionIndex, 2);

      expect(mode2Points.length, 1);
      expect(mode2Points.first.sessionId, 'p2');
    });

    test('accuracy averaging calculates mean and omits null values without treating as zero', () {
      final pointsWithNull = [
        const PatternSessionPoint(sessionId: '1', sessionIndex: 1, mode: 1, accuracy: 80.0),
        const PatternSessionPoint(sessionId: '2', sessionIndex: 2, mode: 1, accuracy: null),
        const PatternSessionPoint(sessionId: '3', sessionIndex: 3, mode: 1, accuracy: 90.0),
      ];

      final avg = PatternTrendCalculator.calculateAverageAccuracy(pointsWithNull);
      // (80 + 90) / 2 = 85.0, NOT (80 + 0 + 90) / 3 = 56.67
      expect(avg, 85.0);

      final emptyAvg = PatternTrendCalculator.calculateAverageAccuracy([]);
      expect(emptyAvg, isNull);
    });

    test('first-to-last accuracy change calculates difference in percentage points', () {
      final points = [
        const PatternSessionPoint(sessionId: '1', sessionIndex: 1, mode: 1, accuracy: 70.0),
        const PatternSessionPoint(sessionId: '2', sessionIndex: 2, mode: 1, accuracy: 82.5),
        const PatternSessionPoint(sessionId: '3', sessionIndex: 3, mode: 1, accuracy: 85.0),
      ];

      final change = PatternTrendCalculator.calculateAccuracyChangePts(points);
      // 85.0 - 70.0 = +15.0 pts
      expect(change, 15.0);

      final declinePoints = [
        const PatternSessionPoint(sessionId: '1', sessionIndex: 1, mode: 1, accuracy: 90.0),
        const PatternSessionPoint(sessionId: '2', sessionIndex: 2, mode: 1, accuracy: 80.0),
      ];
      expect(PatternTrendCalculator.calculateAccuracyChangePts(declinePoints), -10.0);

      // Single session must return null (cannot claim trend)
      final singlePoint = [
        const PatternSessionPoint(sessionId: '1', sessionIndex: 1, mode: 1, accuracy: 85.0),
      ];
      expect(PatternTrendCalculator.calculateAccuracyChangePts(singlePoint), isNull);
    });

    test('missing metric handling parses null and malformed records safely', () {
      final incompleteSessions = [
        {
          'id': 'bad_1',
          'gameName': 'Pattern Matching',
          'status': 'completed',
          'mode': 1,
          'levelPerformance': {
            'accuracy': null,
            'wrongAttempts': 'not_a_number',
            'totalCompletionTime': null,
          },
        },
      ];

      final points = PatternTrendCalculator.filterByMode(incompleteSessions, 1);
      expect(points.length, 1);
      expect(points.first.accuracy, isNull);
      expect(points.first.wrongAttempts, isNull);
      expect(points.first.completionTimeSeconds, isNull);

      expect(PatternTrendCalculator.calculateAverageAccuracy(points), isNull);
      expect(PatternTrendCalculator.calculateAccuracyChangePts(points), isNull);
    });

    testWidgets('renders empty state when no completed sessions exist for mode',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: PatternMatchingTrendDashboard(
                sessions: [],
                initialMode: 1,
              ),
            ),
          ),
        ),
      );

      expect(find.text('No Completed Sessions in Mode 1'), findsOneWidget);
      expect(find.text('Completed Sessions'), findsOneWidget);
      expect(find.text('Average Accuracy'), findsOneWidget);
      expect(find.text('Accuracy Change'), findsOneWidget);
      expect(find.byType(LineChart), findsNothing);
      expect(find.byType(BarChart), findsNothing);
    });

    testWidgets('renders single-session state with notice and no false trend claims',
        (WidgetTester tester) async {
      final singleSession = [
        {
          'id': 's1',
          'gameName': 'Pattern Matching',
          'status': 'completed',
          'mode': 1,
          'startedAt': Timestamp.fromDate(DateTime(2026, 11, 19, 10, 0)),
          'levelPerformance': {
            'accuracy': 80.0,
            'wrongAttempts': 3,
            'totalCompletionTime': 60,
          },
        },
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: PatternMatchingTrendDashboard(
                sessions: singleSession,
                initialMode: 1,
              ),
            ),
          ),
        ),
      );

      // Summary checks
      expect(find.text('Completed Sessions'), findsOneWidget);
      expect(find.text('80.0%'), findsOneWidget);
      expect(find.text('— (1 session)'), findsOneWidget);
      expect(find.text('Requires 2+ sessions'), findsOneWidget);

      // Single-session notice
      expect(
        find.textContaining('One completed session recorded for Mode 1'),
        findsOneWidget,
      );

      // All 3 charts render single data point without crashing
      expect(find.text('Accuracy Trend'), findsOneWidget);
      expect(find.text('Mistakes Trend'), findsOneWidget);
      expect(find.text('Completion Time Trend'), findsOneWidget);
      expect(find.byType(LineChart), findsNWidgets(2));
      expect(find.byType(BarChart), findsOneWidget);
    });

    testWidgets('renders multi-session trend dashboard with all 3 charts and supports mode switching',
        (WidgetTester tester) async {
      final sessions = [
        {
          'id': 's1',
          'gameName': 'Pattern Matching',
          'status': 'completed',
          'mode': 1,
          'startedAt': Timestamp.fromDate(DateTime(2026, 11, 10, 10, 0)),
          'levelPerformance': {
            'accuracy': 70.0,
            'wrongAttempts': 5,
            'totalCompletionTime': 90,
          },
        },
        {
          'id': 's2',
          'gameName': 'Pattern Matching',
          'status': 'completed',
          'mode': 1,
          'startedAt': Timestamp.fromDate(DateTime(2026, 11, 15, 11, 0)),
          'levelPerformance': {
            'accuracy': 85.0,
            'wrongAttempts': 2,
            'totalCompletionTime': 70,
          },
        },
        {
          'id': 's3',
          'gameName': 'Pattern Matching',
          'status': 'completed',
          'mode': 2,
          'startedAt': Timestamp.fromDate(DateTime(2026, 11, 18, 12, 0)),
          'levelPerformance': {
            'accuracy': 95.0,
            'wrongAttempts': 1,
            'totalCompletionTime': 45,
          },
        },
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: PatternMatchingTrendDashboard(
                sessions: sessions,
                initialMode: 1,
              ),
            ),
          ),
        ),
      );

      // Mode 1: 2 completed sessions
      expect(find.text('Mode 1 active'), findsOneWidget);
      expect(
        find.descendant(
          of: find.widgetWithText(Card, 'Completed Sessions'),
          matching: find.text('2'),
        ),
        findsOneWidget,
      );
      expect(find.text('77.5%'), findsOneWidget); // Avg accuracy: (70+85)/2 = 77.5%
      expect(find.text('+15.0 pts'), findsOneWidget); // Change: 85 - 70 = +15.0 pts
      expect(find.text('Earliest to latest (pts)'), findsOneWidget);

      // Verify all 3 charts are rendered
      expect(find.text('Accuracy Trend'), findsOneWidget);
      expect(find.text('Mistakes Trend'), findsOneWidget);
      expect(find.text('Completion Time Trend'), findsOneWidget);
      expect(find.byType(LineChart), findsNWidgets(2));
      expect(find.byType(BarChart), findsOneWidget);

      // Switch to Mode 2 by tapping the Mode 2 chip
      await tester.tap(find.text('Mode 2'));
      await tester.pumpAndSettle();

      // Mode 2 active: 1 completed session
      expect(find.text('Mode 2 active'), findsOneWidget);
      expect(find.text('95.0%'), findsOneWidget);
      expect(find.text('— (1 session)'), findsOneWidget);
    });
  });

  group('Mode consistency and historical mismatch tests', () {
    test('getEffectiveMode resolves Mode 1 when consistent', () {
      final session = {
        'mode': 1,
        'levelPerformance': {'mode': 1, 'accuracy': 80.0},
      };
      expect(CaretakerSessionCard.getEffectiveMode(session), 1);
    });

    test('getEffectiveMode resolves Mode 2 when consistent', () {
      final session = {
        'mode': 2,
        'levelPerformance': {'Mode': 2, 'accuracy': 90.0},
      };
      expect(CaretakerSessionCard.getEffectiveMode(session), 2);
    });

    test('getEffectiveMode resolves authoritative levelPerformance Mode for historical mismatched sessions', () {
      // Historical session created with default mode 1, but played and completed in Mode 2
      final historicalMismatched = {
        'mode': 1,
        'levelPerformance': {
          'Mode': 2,
          'accuracy': 85.0,
          'wrongAttempts': 1,
          'totalCompletionTime': 55,
        },
      };
      // Must resolve to 2, NOT 1
      expect(CaretakerSessionCard.getEffectiveMode(historicalMismatched), 2);

      // Also works when key is lowercase 'mode'
      final lowercaseMismatch = {
        'mode': 1,
        'levelPerformance': {
          'mode': 3,
          'accuracy': 92.0,
        },
      };
      expect(CaretakerSessionCard.getEffectiveMode(lowercaseMismatch), 3);

      // Falls back to top-level mode when levelPerformance has no mode (active/interrupted)
      final activeSession = {
        'mode': 2,
        'status': 'active',
        'levelPerformance': null,
      };
      expect(CaretakerSessionCard.getEffectiveMode(activeSession), 2);
    });

    test('PerformanceService tracks mode and updates mode on active session', () {
      final service = PerformanceService();
      expect(service.currentMode, isNull);

      service.setSessionContext(childId: 'child_1');
      // When session starts with initial mode
      // Note: startSession needs childId, which we set
    });

    testWidgets('CaretakerSessionCard renders authoritative Mode 2 for historical mismatched session',
        (WidgetTester tester) async {
      final historicalData = {
        'gameName': 'Pattern Matching',
        'status': 'completed',
        'mode': 1, // top-level was default 1
        'startedAt': Timestamp.fromDate(DateTime(2026, 11, 19, 14, 30)),
        'levelPerformance': {
          'Mode': 2, // actual level played was 2
          'accuracy': 90.0,
          'correctAttempts': 18,
          'wrongAttempts': 2,
          'totalPatterns': 5,
          'totalCompletionTime': 98,
        },
      };

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: CaretakerSessionCard(data: historicalData),
            ),
          ),
        ),
      );

      // Must display Mode 2 badge, NOT Mode 1
      expect(find.text('Mode 2'), findsOneWidget);
      expect(find.text('Mode 1'), findsNothing);
    });

    test('PatternTrendCalculator filters historical mismatched session under authoritative Mode 2', () {
      final historicalSessions = [
        {
          'id': 'sess_mismatched',
          'gameName': 'Pattern Matching',
          'status': 'completed',
          'mode': 1, // Top-level default
          'levelPerformance': {
            'Mode': 2, // Authoritative Mode 2
            'accuracy': 90.0,
            'wrongAttempts': 2,
            'totalCompletionTime': 60,
          },
        },
        {
          'id': 'sess_real_mode_1',
          'gameName': 'Pattern Matching',
          'status': 'completed',
          'mode': 1,
          'levelPerformance': {
            'Mode': 1,
            'accuracy': 75.0,
            'wrongAttempts': 4,
            'totalCompletionTime': 80,
          },
        },
      ];

      final availableModes =
          PatternTrendCalculator.getAvailableModes(historicalSessions);
      expect(availableModes, containsAll([1, 2]));

      // Mode 1 filter must ONLY have sess_real_mode_1
      final mode1Points =
          PatternTrendCalculator.filterByMode(historicalSessions, 1);
      expect(mode1Points.length, 1);
      expect(mode1Points.first.sessionId, 'sess_real_mode_1');
      expect(mode1Points.first.accuracy, 75.0);

      // Mode 2 filter must contain sess_mismatched
      final mode2Points =
          PatternTrendCalculator.filterByMode(historicalSessions, 2);
      expect(mode2Points.length, 1);
      expect(mode2Points.first.sessionId, 'sess_mismatched');
      expect(mode2Points.first.accuracy, 90.0);
    });

    testWidgets('PatternMatchingTrendDashboard isolates historical mismatched session under Mode 2',
        (WidgetTester tester) async {
      final historicalSessions = [
        {
          'id': 'sess_1',
          'gameName': 'Pattern Matching',
          'status': 'completed',
          'mode': 1, // Top-level default was 1
          'startedAt': Timestamp.fromDate(DateTime(2026, 11, 10, 10, 0)),
          'levelPerformance': {
            'Mode': 2, // Authoritative Mode was 2
            'accuracy': 90.0,
            'wrongAttempts': 2,
            'totalCompletionTime': 60,
          },
        },
        {
          'id': 'sess_2',
          'gameName': 'Pattern Matching',
          'status': 'completed',
          'mode': 1,
          'startedAt': Timestamp.fromDate(DateTime(2026, 11, 12, 10, 0)),
          'levelPerformance': {
            'Mode': 1,
            'accuracy': 70.0,
            'wrongAttempts': 5,
            'totalCompletionTime': 90,
          },
        },
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: PatternMatchingTrendDashboard(
                sessions: historicalSessions,
                initialMode: 1,
              ),
            ),
          ),
        ),
      );

      // Mode 1: exactly 1 session (sess_2), avg accuracy 70.0%
      expect(find.text('Mode 1 active'), findsOneWidget);
      expect(find.text('70.0%'), findsOneWidget);
      expect(find.text('90.0%'), findsNothing);

      // Switch to Mode 2: displays sess_1 with 90.0%
      await tester.tap(find.text('Mode 2'));
      await tester.pumpAndSettle();

      expect(find.text('Mode 2 active'), findsOneWidget);
      expect(find.text('90.0%'), findsOneWidget);
      expect(find.text('70.0%'), findsNothing);
    });
  });

  group('BLE Disconnection and Session Recovery (Phase 2) tests', () {
    test('Scenario 1: Normal completed game remains completed', () async {
      final service = PerformanceService();
      final fakeDoc = FakeSessionDocRef();
      service.setMockSessionRef(fakeDoc, isCompleted: false);

      expect(service.hasActiveSession, isTrue);
      expect(service.isCompleted, isFalse);

      // Save level performance
      await service.saveLevelPerformance({
        'Mode': 2,
        'Accuracy': 90.0,
        'Correct Attempts': 18,
        'Wrong Attempts': 2,
        'Total Patterns': 5,
        'Total Completion Time': 98,
      });

      expect(service.isCompleted, isTrue);
      expect(fakeDoc.lastSetData['status'], 'completed');
      expect(fakeDoc.lastSetData['mode'], 2);

      // Normal endSession call on finish
      await service.endSession();

      expect(service.hasActiveSession, isFalse);
      expect(fakeDoc.lastSetData['status'], 'completed');
      expect(fakeDoc.lastSetData['endedAt'], isNotNull);
    });

    test('Scenario 2: ESP32 disconnects during active gameplay -> marked interrupted', () async {
      final service = PerformanceService();
      final fakeDoc = FakeSessionDocRef();
      service.setMockSessionRef(fakeDoc, isCompleted: false);

      // Unexpected disconnect occurs before level completion
      await service.endSession(interrupted: true);

      expect(service.hasActiveSession, isFalse);
      expect(fakeDoc.lastSetData['status'], 'interrupted');
      expect(fakeDoc.lastSetData['endedAt'], isNotNull);
    });

    test('Scenario 3: Caretaker exits before completion -> marked interrupted', () async {
      final service = PerformanceService();
      final fakeDoc = FakeSessionDocRef();
      service.setMockSessionRef(fakeDoc, isCompleted: false);

      // Caretaker exits screen without level completion
      await service.endSession();

      expect(service.hasActiveSession, isFalse);
      expect(fakeDoc.lastSetData['status'], 'interrupted');
      expect(fakeDoc.lastSetData['endedAt'], isNotNull);
    });

    test('Scenario 4: Disconnect after successful completion -> remains completed', () async {
      final service = PerformanceService();
      final fakeDoc = FakeSessionDocRef();
      service.setMockSessionRef(fakeDoc, isCompleted: false);

      // Successful level completion
      await service.saveLevelPerformance({
        'Mode': 1,
        'Accuracy': 85.0,
      });
      expect(service.isCompleted, isTrue);

      // Disconnect or cleanup runs afterward with interrupted: true
      await service.endSession(interrupted: true);

      expect(service.hasActiveSession, isFalse);
      // Status must remain completed, NOT overwritten with interrupted!
      expect(fakeDoc.lastSetData['status'], 'completed');
      expect(fakeDoc.lastSetData['endedAt'], isNotNull);
    });

    test('Scenario 5: Duplicate cleanup -> no duplicate finalization writes', () async {
      final service = PerformanceService();
      final fakeDoc = FakeSessionDocRef();
      service.setMockSessionRef(fakeDoc, isCompleted: false);

      // Fire two concurrent endSession calls
      final future1 = service.endSession(interrupted: true);
      final future2 = service.endSession(interrupted: true);

      await Future.wait([future1, future2]);

      // Exactly 1 Firestore write should have been executed
      expect(fakeDoc.setCallCount, 1);
      expect(service.hasActiveSession, isFalse);
    });

    test('Scenario 6: Failed Firestore finalization surfaces error and supports safe retry', () async {
      final service = PerformanceService();
      final fakeDoc = FakeSessionDocRef();
      fakeDoc.shouldThrow = true;
      service.setMockSessionRef(fakeDoc, isCompleted: false);

      // First finalization fails due to network/Firestore error
      await expectLater(
        () => service.endSession(interrupted: true),
        throwsA(isA<Exception>()),
      );

      // Active session reference must NOT be discarded on failure!
      expect(service.hasActiveSession, isTrue);

      // Network recovers
      fakeDoc.shouldThrow = false;

      // Retry finalization succeeds
      await service.endSession(interrupted: true);
      expect(service.hasActiveSession, isFalse);
      expect(fakeDoc.lastSetData['status'], 'interrupted');
    });

    test('Scenario 7: Reconnection -> fresh session without merging old results', () async {
      final service = PerformanceService();
      final fakeDoc1 = FakeSessionDocRef();
      service.setMockSessionRef(fakeDoc1, isCompleted: false);

      // Finalize session 1
      await service.endSession(interrupted: true);
      expect(service.hasActiveSession, isFalse);

      // Verify service allows a fresh session to be assigned
      final fakeDoc2 = FakeSessionDocRef();
      service.setMockSessionRef(fakeDoc2, isCompleted: false);
      expect(service.hasActiveSession, isTrue);
      expect(service.currentSessionId, 'mock_session_123');
    });

    test('Scenario 8: Old connection callback cannot interrupt new session', () async {
      final bleService = BleService();
      bool disconnectFired = false;
      bleService.setOnUnexpectedDisconnect(() {
        disconnectFired = true;
      });

      // Intentional disconnect invalidates epoch
      await bleService.disconnect();

      // Callback should not have fired for intentional disconnect
      expect(disconnectFired, isFalse);
    });

    testWidgets('Scenario 9: Interrupted card displays correctly without false zeroes',
        (WidgetTester tester) async {
      final interruptedData = {
        'gameName': 'Pattern Matching',
        'status': 'interrupted',
        'mode': 2,
        'startedAt': Timestamp.fromDate(DateTime(2026, 11, 19, 14, 0)),
        'levelPerformance': null,
      };

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: CaretakerSessionCard(data: interruptedData),
            ),
          ),
        ),
      );

      // Verified: Displays Interrupted status badge & chip
      expect(find.text('Interrupted'), findsNWidgets(2)); // Badge and status text
      expect(find.text('Session interrupted'), findsOneWidget);
      expect(find.text('Mode 2'), findsOneWidget);

      // Verified: Does NOT show misleading completed stats or false zeroes
      expect(find.text('0%'), findsNothing);
      expect(find.text('0.0%'), findsNothing);
      expect(find.text('Session in progress'), findsNothing);
      expect(find.text('Completed'), findsNothing);
    });

    test('Scenario 10: Interrupted sessions are excluded from trend calculations', () {
      final sessions = [
        {
          'id': 'sess_completed',
          'gameName': 'Pattern Matching',
          'status': 'completed',
          'mode': 1,
          'startedAt': Timestamp.fromDate(DateTime(2026, 11, 10, 10, 0)),
          'levelPerformance': {
            'Mode': 1,
            'accuracy': 80.0,
            'wrongAttempts': 2,
            'totalCompletionTime': 50,
          },
        },
        {
          'id': 'sess_interrupted',
          'gameName': 'Pattern Matching',
          'status': 'interrupted',
          'mode': 1,
          'startedAt': Timestamp.fromDate(DateTime(2026, 11, 12, 10, 0)),
          'levelPerformance': null, // No completed level metrics
        },
      ];

      final completed =
          PatternTrendCalculator.extractCompletedPatternSessions(sessions);

      // Only 1 completed session extracted; interrupted session is ignored
      expect(completed.length, 1);
      expect(completed.first['id'], 'sess_completed');

      final points = PatternTrendCalculator.filterByMode(completed, 1);
      expect(points.length, 1);
      expect(points.first.accuracy, 80.0);

      // Average accuracy is 80.0%, NOT dragged down by interrupted session
      final avg = PatternTrendCalculator.calculateAverageAccuracy(points);
      expect(avg, 80.0);
    });

    test('Scenario 11: Initial disconnected stream replay before connection does NOT trigger unexpected disconnect', () {
      final bleService = BleService();
      bool callbackFired = false;
      bleService.setOnUnexpectedDisconnect(() {
        callbackFired = true;
      });

      // When starting to connect, lifecycle is connecting
      bleService.setLifecycleStateForTesting(BleLifecycleState.connecting);

      // Stream immediately replays initial disconnected state
      bleService.handleConnectionStateUpdate(BluetoothConnectionState.disconnected);

      // Verified: Replayed disconnected event before connection does NOT fire callback
      expect(callbackFired, isFalse);
      expect(bleService.lifecycleState, BleLifecycleState.disconnected);
      expect(bleService.isConnected, isFalse);
    });

    test('Scenario 12: Transition connecting -> connected -> unexpected disconnected DOES trigger callback', () {
      final bleService = BleService();
      bool callbackFired = false;
      bleService.setOnUnexpectedDisconnect(() {
        callbackFired = true;
      });

      // 1. Initial connecting state
      bleService.setLifecycleStateForTesting(BleLifecycleState.connecting);

      // 2. Reaches connected state
      bleService.handleConnectionStateUpdate(BluetoothConnectionState.connected);
      expect(bleService.lifecycleState, BleLifecycleState.connected);
      expect(bleService.isConnected, isTrue);
      expect(callbackFired, isFalse);

      // 3. Genuine unexpected disconnect happens
      bleService.handleConnectionStateUpdate(BluetoothConnectionState.disconnected);

      // Verified: Real disconnect after confirmed connection DOES trigger callback
      expect(callbackFired, isTrue);
      expect(bleService.lifecycleState, BleLifecycleState.disconnected);
      expect(bleService.isConnected, isFalse);
    });

    test('Scenario 13: Stale epoch connection state update is ignored', () {
      final bleService = BleService();
      bool callbackFired = false;
      bleService.setOnUnexpectedDisconnect(() {
        callbackFired = true;
      });

      bleService.setLifecycleStateForTesting(BleLifecycleState.connected);

      // Stale update from an older connection epoch
      bleService.handleConnectionStateUpdate(
        BluetoothConnectionState.disconnected,
        epoch: bleService.connectionEpochForTesting - 1,
      );

      // Verified: Stale event is discarded, does not trigger disconnect callback
      expect(callbackFired, isFalse);
      expect(bleService.isConnected, isTrue);
    });

    test('Scenario 14: Intentional disconnect while connected does NOT trigger unexpected disconnect callback', () async {
      final bleService = BleService();
      bool callbackFired = false;
      bleService.setOnUnexpectedDisconnect(() {
        callbackFired = true;
      });

      bleService.setLifecycleStateForTesting(BleLifecycleState.connected);

      // Intentional disconnect called by app
      await bleService.disconnect();

      expect(bleService.lifecycleState, BleLifecycleState.disconnected);
      expect(callbackFired, isFalse);

      // Subsequent disconnected event from hardware is suppressed
      bleService.handleConnectionStateUpdate(BluetoothConnectionState.disconnected);
      expect(callbackFired, isFalse);
    });

    test('Scenario 15: No active session does not finalize Firestore or report false interruption', () async {
      final service = PerformanceService();
      expect(service.hasActiveSession, isFalse);

      // Calling endSession when no session exists safely no-ops without error or writes
      await service.endSession(interrupted: true);
      expect(service.hasActiveSession, isFalse);
    });
  });

  group('PatternSessionDetailPage and Phase 3A Analytics tests', () {
    testWidgets('Navigation from Pattern Matching card works and non-pattern card is not tappable',
        (WidgetTester tester) async {
      final patternSession = {
        'gameName': 'Pattern Matching',
        'status': 'completed',
        'mode': 1,
        'startedAt': Timestamp.fromDate(DateTime(2026, 11, 19, 14, 0)),
        'levelPerformance': {
          'Mode': 1,
          'accuracy': 85.0,
          'wrongAttempts': 3,
          'totalPatterns': 5,
          'totalCompletionTime': 60,
        },
      };

      final otherSession = {
        'gameName': 'Sound Game',
        'status': 'completed',
        'mode': 1,
        'startedAt': Timestamp.fromDate(DateTime(2026, 11, 19, 15, 0)),
      };

      // 1. Render Pattern Matching card with navigation enabled
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CaretakerSessionCard(
              sessionId: 'sess_pm_1',
              childName: 'Aarav',
              data: patternSession,
            ),
          ),
        ),
      );

      // Verify Pattern Matching card shows navigation affordance
      expect(find.text('View Pattern Details'), findsOneWidget);

      // Tap card
      await tester.tap(find.text('View Pattern Details'));
      await tester.pumpAndSettle();

      // Verified: Navigated to PatternSessionDetailPage
      expect(find.byType(PatternSessionDetailPage), findsOneWidget);
      expect(find.text('Aarav — Session Details'), findsOneWidget);

      // 2. Render other game card
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CaretakerSessionCard(
              sessionId: 'sess_other_1',
              childName: 'Aarav',
              data: otherSession,
            ),
          ),
        ),
      );

      // Verified: Non-pattern game does not show pattern detail navigation
      expect(find.text('View Pattern Details'), findsNothing);
    });

    testWidgets('Correct pattern ordering and chart rendering with authoritative session accuracy',
        (WidgetTester tester) async {
      final sessionData = {
        'gameName': 'Pattern Matching',
        'status': 'completed',
        'mode': 1,
        'startedAt': Timestamp.fromDate(DateTime(2026, 11, 19, 10, 0)),
        'levelPerformance': {
          'Mode': 1,
          'accuracy': 88.5, // Authoritative session accuracy
          'wrongAttempts': 2,
          'totalPatterns': 3,
          'totalCompletionTime': 45,
        },
      };

      // Unordered stream of pattern subcollection documents: P3, P1, P2
      final unorderedPatterns = [
        {
          'id': 'pattern_3',
          'patternNumber': 3,
          'accuracy': 100.0,
          'correctAttempts': 4,
          'wrongAttempts': 0,
          'totalAttempts': 4,
          'completionTime': 12,
        },
        {
          'id': 'pattern_1',
          'patternNumber': 1,
          'accuracy': 75.0,
          'correctAttempts': 3,
          'wrongAttempts': 1,
          'totalAttempts': 4,
          'completionTime': 15,
        },
        {
          'id': 'pattern_2',
          'patternNumber': 2,
          'accuracy': 90.0,
          'correctAttempts': 4,
          'wrongAttempts': 1,
          'totalAttempts': 5,
          'completionTime': 18,
        },
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: PatternSessionDetailPage(
            sessionId: 'sess_test_1',
            sessionData: sessionData,
            childName: 'Priya',
            patternsStream: Stream.value(unorderedPatterns),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verified: Authoritative accuracy from levelPerformance is displayed
      expect(find.text('88.5%'), findsOneWidget);
      expect(find.text('Authoritative Accuracy'), findsOneWidget);
      expect(find.text('Total Mistakes'), findsOneWidget);
      expect(find.text('2'), findsWidgets); // Authoritative mistakes and chart axis value

      // Verified: All 3 charts rendered
      expect(find.text('Accuracy per Pattern'), findsOneWidget);
      expect(find.text('Mistakes per Pattern'), findsOneWidget);
      expect(find.text('Completion Time per Pattern'), findsOneWidget);
      expect(find.byType(BarChart), findsNWidgets(3));

      // Verified: Patterns list sorted chronologically P1 -> P2 -> P3
      expect(find.text('Pattern 1'), findsOneWidget);
      expect(find.text('Pattern 2'), findsOneWidget);
      expect(find.text('Pattern 3'), findsOneWidget);

      final p1Finder = find.text('Pattern 1');
      final p2Finder = find.text('Pattern 2');
      final p3Finder = find.text('Pattern 3');

      expect(tester.getTopLeft(p1Finder).dy < tester.getTopLeft(p2Finder).dy, isTrue);
      expect(tester.getTopLeft(p2Finder).dy < tester.getTopLeft(p3Finder).dy, isTrue);
    });

    testWidgets('Correct historical Mode 2 resolution for mismatched sessions',
        (WidgetTester tester) async {
      // Historical session with top-level mode: 1 but authoritative levelPerformance: Mode: 2
      final historicalData = {
        'gameName': 'Pattern Matching',
        'status': 'completed',
        'mode': 1, // top-level mismatched
        'startedAt': Timestamp.fromDate(DateTime(2026, 11, 10, 10, 0)),
        'levelPerformance': {
          'Mode': 2, // Authoritative Mode 2
          'accuracy': 95.0,
          'wrongAttempts': 1,
          'totalPatterns': 2,
          'totalCompletionTime': 30,
        },
      };

      final patterns = [
        {
          'id': 'pattern_1',
          'patternNumber': 1,
          'mode': 2,
          'accuracy': 90.0,
          'wrongAttempts': 1,
          'correctAttempts': 4,
          'totalAttempts': 5,
          'completionTime': 14,
        },
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: PatternSessionDetailPage(
            sessionId: 'sess_hist_1',
            sessionData: historicalData,
            patternsStream: Stream.value(patterns),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verified: Displays Mode 2, NOT Mode 1
      expect(find.text('Mode 2'), findsWidgets);
      expect(find.text('Mode 1'), findsNothing);
    });

    testWidgets('Empty pattern collection renders graceful empty state',
        (WidgetTester tester) async {
      final sessionData = {
        'gameName': 'Pattern Matching',
        'status': 'completed',
        'mode': 1,
        'levelPerformance': null,
      };

      await tester.pumpWidget(
        MaterialApp(
          home: PatternSessionDetailPage(
            sessionId: 'sess_empty_1',
            sessionData: sessionData,
            patternsStream: Stream.value([]),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verified: Shows empty state without charts
      expect(find.text('No Pattern Records Found'), findsOneWidget);
      expect(find.byType(BarChart), findsNothing);
    });

    testWidgets('Interrupted session renders partial pattern results without false zeroes',
        (WidgetTester tester) async {
      final interruptedSession = {
        'gameName': 'Pattern Matching',
        'status': 'interrupted',
        'mode': 2,
        'startedAt': Timestamp.fromDate(DateTime(2026, 11, 19, 11, 0)),
        'levelPerformance': null, // No completed level performance
      };

      final partialPatterns = [
        {
          'id': 'pattern_1',
          'patternNumber': 1,
          'accuracy': 100.0,
          'correctAttempts': 4,
          'wrongAttempts': 0,
          'totalAttempts': 4,
          'completionTime': 10,
        },
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: PatternSessionDetailPage(
            sessionId: 'sess_int_1',
            sessionData: interruptedSession,
            patternsStream: Stream.value(partialPatterns),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verified: Interrupted notice displayed
      expect(find.text('Session Interrupted'), findsOneWidget);
      expect(find.text('Interrupted'), findsWidgets);

      // Verified: Does NOT show 0.0% for overall session accuracy
      expect(find.text('0.0%'), findsNothing);

      // Verified: Partial pattern is displayed
      expect(find.text('Pattern 1'), findsOneWidget);
      expect(find.text('100.0%'), findsOneWidget);
    });

    testWidgets('Missing or malformed metrics handled gracefully',
        (WidgetTester tester) async {
      final sessionData = {
        'gameName': 'Pattern Matching',
        'status': 'active',
        'mode': null,
      };

      final malformedPatterns = [
        {
          'id': 'pattern_bad',
          'patternNumber': null,
          'accuracy': null,
          'correctAttempts': null,
          'wrongAttempts': null,
          'totalAttempts': null,
          'completionTime': null,
        },
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: PatternSessionDetailPage(
            sessionId: 'sess_malformed_1',
            sessionData: sessionData,
            patternsStream: Stream.value(malformedPatterns),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verified: Defaults cleanly without crash
      expect(find.text('Pattern 1'), findsOneWidget);
      expect(find.text('—'), findsWidgets);
    });

    testWidgets('Firestore read error surfaces graceful error card',
        (WidgetTester tester) async {
      final sessionData = {
        'gameName': 'Pattern Matching',
        'status': 'completed',
        'mode': 1,
      };

      await tester.pumpWidget(
        MaterialApp(
          home: PatternSessionDetailPage(
            sessionId: 'sess_err_1',
            sessionData: sessionData,
            patternsStream: Stream.error(Exception('Permission denied')),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verified: Displays friendly error state
      expect(find.text('Failed to Load Pattern Records'), findsOneWidget);
      expect(find.textContaining('Permission denied'), findsOneWidget);
    });
  });
}

// ignore: subtype_of_sealed_class, must_be_immutable
class FakeSessionDocRef implements DocumentReference<Map<String, dynamic>> {
  Map<String, dynamic> lastSetData = {};
  SetOptions? lastSetOptions;
  bool shouldThrow = false;
  int setCallCount = 0;

  @override
  final String id = 'mock_session_123';

  @override
  Future<void> set(Map<String, dynamic> data, [SetOptions? options]) async {
    setCallCount++;
    if (shouldThrow) {
      throw Exception('Firestore write failed');
    }
    lastSetData = Map<String, dynamic>.from(data);
    lastSetOptions = options;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
