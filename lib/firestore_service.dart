import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ---------------------------------------------------------
  // CREATE CHILD
  // ---------------------------------------------------------

  Future<void> createChild({
    required String childId,
    required String name,
  }) async {
    await _db.collection('children').doc(childId).set({
      'name': name,
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // ---------------------------------------------------------
  // CREATE SESSION
  // ---------------------------------------------------------

  Future<void> createSession({
    required String childId,
    required String sessionId,
    required int level,
    required int mode,
    required int totalPatterns,
  }) async {
    await _db
        .collection('children')
        .doc(childId)
        .collection('sessions')
        .doc(sessionId)
        .set({
      'level': level,
      'mode': mode,
      'totalPatterns': totalPatterns,

      'totalAttempts': 0,
      'totalCorrect': 0,
      'totalWrong': 0,
      'accuracy': 0,

      'totalTimeSeconds': 0,

      'startedAt': FieldValue.serverTimestamp(),
      'completedAt': null,
    });
  }

  // ---------------------------------------------------------
  // SAVE PATTERN PERFORMANCE
  // ---------------------------------------------------------

  Future<void> savePatternPerformance({
    required String childId,
    required String sessionId,
    required int patternNumber,
    required int totalAttempts,
    required int correctAttempts,
    required int wrongAttempts,
    required int completionTimeSeconds,
  }) async {
    final sessionRef = _db
        .collection('children')
        .doc(childId)
        .collection('sessions')
        .doc(sessionId);

    final patternRef = sessionRef
        .collection('patterns')
        .doc('pattern_$patternNumber');

    final accuracy = totalAttempts > 0
        ? (correctAttempts / totalAttempts) * 100
        : 0;

    await patternRef.set({
      'patternNumber': patternNumber,
      'totalAttempts': totalAttempts,
      'correctAttempts': correctAttempts,
      'wrongAttempts': wrongAttempts,
      'accuracy': accuracy,
      'completionTimeSeconds': completionTimeSeconds,
      'completedAt': FieldValue.serverTimestamp(),
    });

    // Update session totals
    await _db.runTransaction((transaction) async {
      final snapshot = await transaction.get(sessionRef);

      int oldAttempts = 0;
      int oldCorrect = 0;
      int oldWrong = 0;
      int oldTime = 0;

      if (snapshot.exists) {
        final data = snapshot.data();

        oldAttempts = (data?['totalAttempts'] ?? 0) as int;
        oldCorrect = (data?['totalCorrect'] ?? 0) as int;
        oldWrong = (data?['totalWrong'] ?? 0) as int;
        oldTime = (data?['totalTimeSeconds'] ?? 0) as int;
      }

      final newAttempts = oldAttempts + totalAttempts;
      final newCorrect = oldCorrect + correctAttempts;
      final newWrong = oldWrong + wrongAttempts;
      final newTime = oldTime + completionTimeSeconds;

      final sessionAccuracy = newAttempts > 0
          ? (newCorrect / newAttempts) * 100
          : 0;

      transaction.update(sessionRef, {
        'totalAttempts': newAttempts,
        'totalCorrect': newCorrect,
        'totalWrong': newWrong,
        'accuracy': sessionAccuracy,
        'totalTimeSeconds': newTime,
      });
    });
  }

  // ---------------------------------------------------------
  // COMPLETE SESSION
  // ---------------------------------------------------------

  Future<void> completeSession({
    required String childId,
    required String sessionId,
  }) async {
    await _db
        .collection('children')
        .doc(childId)
        .collection('sessions')
        .doc(sessionId)
        .update({
      'completedAt': FieldValue.serverTimestamp(),
    });
  }
}