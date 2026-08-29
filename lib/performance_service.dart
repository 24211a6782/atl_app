import 'package:cloud_firestore/cloud_firestore.dart';

class PerformanceService {
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>>? _sessionRef;

  // Current session information
  String? _childId;
  String? _caretakerId;
  String? _gameId;

  // ---------------------------------------------------------
  // START A NEW SESSION
  // ---------------------------------------------------------

  Future<void> startSession({
    required int mode,
    required String deviceName,

    // These are optional for now so that the existing
    // BLE/game code continues to work.
    //
    // The caretaker game flow will provide them later.
    String? childId,
    String? caretakerId,
    String? gameId,
  }) async {
    // Don't create another session if one is already active.
    if (_sessionRef != null) {
      print(
        'Firestore: Session already active: ${_sessionRef!.id}',
      );
      return;
    }

    _childId = childId;
    _caretakerId = caretakerId;
    _gameId = gameId;

    _sessionRef =
        _firestore.collection('sessions').doc();

    final sessionData = <String, dynamic>{
      'mode': mode,
      'deviceName': deviceName,
      'startedAt': FieldValue.serverTimestamp(),
      'status': 'active',
    };

    // Add child/caretaker/game only when available.
    if (childId != null && childId.isNotEmpty) {
      sessionData['childId'] = childId;
    }

    if (caretakerId != null && caretakerId.isNotEmpty) {
      sessionData['caretakerId'] = caretakerId;
    }

    if (gameId != null && gameId.isNotEmpty) {
      sessionData['gameId'] = gameId;
    }

    await _sessionRef!.set(sessionData);

    print(
      'Firestore: Session started: ${_sessionRef!.id}',
    );

    if (childId != null) {
      print(
        'Firestore: Child: $childId',
      );
    }

    if (caretakerId != null) {
      print(
        'Firestore: Caretaker: $caretakerId',
      );
    }

    if (gameId != null) {
      print(
        'Firestore: Game: $gameId',
      );
    }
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
      'timestamp':
          FieldValue.serverTimestamp(),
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

    final mode =
        data['Mode'];

    final totalPatterns =
        data['Total Patterns'];

    final totalAttempts =
        data['Total Attempts'];

    final correctAttempts =
        data['Correct Attempts'];

    final wrongAttempts =
        data['Wrong Attempts'];

    final accuracy =
        data['Accuracy'];

    final totalCompletionTime =
        data['Total Completion Time'];

    await _sessionRef!.set({
      'levelPerformance': {
        'mode': mode,
        'totalPatterns': totalPatterns,
        'totalAttempts': totalAttempts,
        'correctAttempts':
            correctAttempts,
        'wrongAttempts':
            wrongAttempts,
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

    _childId = null;
    _caretakerId = null;
    _gameId = null;
  }
  // ---------------------------------------------------------
  // CURRENT SESSION
  // ---------------------------------------------------------

  bool get hasActiveSession {
    return _sessionRef != null;
  }

  String? get currentSessionId {
    return _sessionRef?.id;
  }

  String? get currentChildId {
    return _childId;
  }

  String? get currentCaretakerId {
    return _caretakerId;
  }

  String? get currentGameId {
    return _gameId;
  }
}