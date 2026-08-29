import 'package:cloud_firestore/cloud_firestore.dart';

class PerformanceService {
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>>? _sessionRef;

  // ---------------------------------------------------------
  // START A NEW SESSION
  // ---------------------------------------------------------

  Future<void> startSession({
    required int mode,
    required String deviceName,
  }) async {
    // Don't create another session if one is already active.
    if (_sessionRef != null) {
      print(
        'Firestore: Session already active: ${_sessionRef!.id}',
      );
      return;
    }

    _sessionRef =
        _firestore.collection('sessions').doc();

    await _sessionRef!.set({
      'mode': mode,
      'deviceName': deviceName,
      'startedAt': FieldValue.serverTimestamp(),
      'status': 'active',
    });

    print(
      'Firestore: Session started: ${_sessionRef!.id}',
    );
  }

  // ---------------------------------------------------------
  // SAVE BUTTON RESPONSE
  // ---------------------------------------------------------

  Future<void> saveButtonResponse({
    required int mode,
    required int button,
    required bool correct,
    required int responseTime,
  }) async {
    if (_sessionRef == null) {
      print(
        'Firestore: No active session.',
      );
      return;
    }

    await _sessionRef!
        .collection('buttonResponses')
        .add({
      'mode': mode,
      'button': button,
      'correct': correct,
      'responseTime': responseTime,
      'timestamp': FieldValue.serverTimestamp(),
    });

    print(
      'Firestore: Button response saved.',
    );
  }

  // ---------------------------------------------------------
  // SAVE PATTERN PERFORMANCE
  // ---------------------------------------------------------

  Future<void> savePatternPerformance(
    Map<String, dynamic> data,
  ) async {
    if (_sessionRef == null) {
        print(
        'Firestore: No active session.',
        );
        return;
    }

    final patternNumber =
        data['Pattern'];

    final mode =
        data['Mode'];

    final totalAttempts =
        data['Total Attempts'];

    final correctAttempts =
        data['Correct Attempts'];

    final wrongAttempts =
        data['Wrong Attempts'];

    final accuracy =
        data['Accuracy'];

    final completionTime =
        data['Completion Time'];

    if (patternNumber == null) {
        print(
        'Firestore: Pattern number missing.',
        );
        return;
    }

    await _sessionRef!
        .collection('patterns')
        .doc(
            'pattern_$patternNumber',
        )
        .set({
        'mode': mode,
        'patternNumber': patternNumber,
        'totalAttempts': totalAttempts,
        'correctAttempts': correctAttempts,
        'wrongAttempts': wrongAttempts,
        'accuracy': accuracy,
        'completionTime': completionTime,
        'timestamp':
            FieldValue.serverTimestamp(),
    });

    print(
        'Firestore: Pattern performance saved.',
    );
  }

  // ---------------------------------------------------------
  // SAVE LEVEL PERFORMANCE
  // ---------------------------------------------------------

  Future<void> saveLevelPerformance(
    Map<String, dynamic> data,
  ) async {
    if (_sessionRef == null) {
        print(
        'Firestore: No active session.',
        );
        return;
    }

    final mode = data['Mode'];
    final totalPatterns = data['Total Patterns'];
    final totalAttempts = data['Total Attempts'];
    final correctAttempts = data['Correct Attempts'];
    final wrongAttempts = data['Wrong Attempts'];
    final accuracy = data['Accuracy'];
    final totalCompletionTime =
        data['Total Completion Time'];

    await _sessionRef!.set({
        'levelPerformance': {
        'mode': mode,
        'totalPatterns': totalPatterns,
        'totalAttempts': totalAttempts,
        'correctAttempts': correctAttempts,
        'wrongAttempts': wrongAttempts,
        'accuracy': accuracy,
        'totalCompletionTime':
            totalCompletionTime,
        },
        'completedAt':
            FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    print(
        'Firestore: Level performance saved.',
    );
  }

  // ---------------------------------------------------------
  // END SESSION
  // ---------------------------------------------------------

  Future<void> endSession() async {
    if (_sessionRef == null) {
      print(
        'Firestore: No active session to end.',
      );
      return;
    }

    await _sessionRef!.set({
      'endedAt':
          FieldValue.serverTimestamp(),
      'status': 'completed',
    }, SetOptions(merge: true));

    print(
      'Firestore: Session ended.',
    );

    _sessionRef = null;
  }
}