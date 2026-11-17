import 'package:cloud_firestore/cloud_firestore.dart';

class AdminPerformanceService {
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  // =========================================================
  // ALL SESSIONS
  // =========================================================

  Stream<QuerySnapshot<Map<String, dynamic>>>
      getSessions() {
    return _firestore
        .collection('sessions')
        .orderBy(
          'startedAt',
          descending: true,
        )
        .snapshots();
  }

  // =========================================================
  // CHILD SESSIONS
  // =========================================================

  Stream<QuerySnapshot<Map<String, dynamic>>>
      getChildSessions(
    String childId,
  ) {
    return _firestore
        .collection('sessions')
        .where(
          'childId',
          isEqualTo: childId,
        )
        .snapshots();
  }

  // =========================================================
  // CARETAKER SESSIONS
  // =========================================================

  Stream<QuerySnapshot<Map<String, dynamic>>>
      getCaretakerSessions(
    String caretakerId,
  ) {
    return _firestore
        .collection('sessions')
        .where(
          'caretakerId',
          isEqualTo: caretakerId,
        )
        .snapshots();
  }

  // =========================================================
  // GAME SESSIONS
  // =========================================================

  Stream<QuerySnapshot<Map<String, dynamic>>>
      getGameSessions(
    String gameId,
  ) {
    return _firestore
        .collection('sessions')
        .where(
          'gameId',
          isEqualTo: gameId,
        )
        .snapshots();
  }

  // =========================================================
  // SESSION
  // =========================================================

  Future<DocumentSnapshot<Map<String, dynamic>>>
      getSession(
    String sessionId,
  ) {
    return _firestore
        .collection('sessions')
        .doc(sessionId)
        .get();
  }

  // =========================================================
  // BUTTON RESPONSES
  // =========================================================

  Stream<QuerySnapshot<Map<String, dynamic>>>
      getButtonResponses(
    String sessionId,
  ) {
    return _firestore
        .collection('sessions')
        .doc(sessionId)
        .collection('buttonResponses')
        .snapshots();
  }

  // =========================================================
  // PATTERNS
  // =========================================================

  Stream<QuerySnapshot<Map<String, dynamic>>>
      getPatterns(
    String sessionId,
  ) {
    return _firestore
        .collection('sessions')
        .doc(sessionId)
        .collection('patterns')
        .snapshots();
  }

  // =========================================================
  // CALCULATE SESSION STATISTICS
  // =========================================================

  Map<String, dynamic> calculateSessionStatistics(
    Map<String, dynamic> data,
  ) {
    final level =
        data['levelPerformance'];

    if (level is! Map) {
      return {
        'accuracy': 0.0,
        'totalAttempts': 0,
        'correctAttempts': 0,
        'wrongAttempts': 0,
        'completionTime': 0.0,
      };
    }

    return {
      'accuracy':
          _toDouble(level['accuracy']),
      'totalAttempts':
          _toInt(level['totalAttempts']),
      'correctAttempts':
          _toInt(level['correctAttempts']),
      'wrongAttempts':
          _toInt(level['wrongAttempts']),
      'completionTime':
          _toDouble(
            level['totalCompletionTime'],
          ),
    };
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

  double _toDouble(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }

    return double.tryParse(
          value?.toString() ?? '',
        ) ??
        0;
  }
}