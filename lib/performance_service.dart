import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class PerformanceService {
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>>? _sessionRef;

  // ---------------------------------------------------------
  // CURRENT SESSION INFORMATION
  // ---------------------------------------------------------

  String? _childId;
  String? _caretakerId;
  String? _gameId;
  String? _gameName;

  // ---------------------------------------------------------
  // START A NEW SESSION
  // ---------------------------------------------------------

  Future<void> startSession({
    required int mode,
    required String deviceName,
    String? childId,
    String? caretakerId,
    String? gameId,
    String? gameName,
  }) async {
    if (_sessionRef != null) {
      print(
        'Firestore: Session already active: ${_sessionRef!.id}',
      );
      return;
    }

    final effectiveCaretakerId =
      caretakerId ?? FirebaseAuth.instance.currentUser?.uid;
    final sessionRef = _firestore.collection('sessions').doc();

    final sessionData = <String, dynamic>{
      'mode': mode,
      'deviceName': deviceName,
      'startedAt': FieldValue.serverTimestamp(),
      'status': 'active',
    };

    if (childId != null && childId.isNotEmpty) {
      sessionData['childId'] = childId;
    }

    if (effectiveCaretakerId != null && effectiveCaretakerId.isNotEmpty) {
      sessionData['caretakerId'] = effectiveCaretakerId;
    }

    if (gameId != null && gameId.isNotEmpty) {
      sessionData['gameId'] = gameId;
    }

    if (gameName != null && gameName.isNotEmpty) {
      sessionData['gameName'] = gameName;
    }

    await sessionRef.set(sessionData);
    _sessionRef = sessionRef;
    _childId = childId;
    _caretakerId = effectiveCaretakerId;
    _gameId = gameId;
    _gameName = gameName;
  }

  Future<void> createTestSession() async {
    final sessionRef =
        _firestore.collection('sessions').doc();

    await sessionRef.set({
      'childId': 'YOUR_CHILD_ID',
      'caretakerId': 'YOUR_CARETAKER_ID',
      'gameId': 'YOUR_GAME_ID',
      'gameName': 'Test Game',
      'mode': 1,
      'deviceName': 'Test Device',
      'startedAt': FieldValue.serverTimestamp(),
      'status': 'completed',
      'endedAt': FieldValue.serverTimestamp(),
    });

    debugPrint(
      'TEST SESSION CREATED: ${sessionRef.id}',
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
      debugPrint(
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

    debugPrint(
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
      debugPrint(
        'Firestore: No active session.',
      );
      return;
    }

    final dynamic patternNumber =
        data['Pattern'];

    final dynamic mode =
        data['Mode'];

    final dynamic totalAttempts =
        data['Total Attempts'];

    final dynamic correctAttempts =
        data['Correct Attempts'];

    final dynamic wrongAttempts =
        data['Wrong Attempts'];

    final dynamic accuracy =
        data['Accuracy'];

    final dynamic completionTime =
        data['Completion Time'];

    if (patternNumber == null) {
      debugPrint(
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

    debugPrint(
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
      debugPrint(
        'Firestore: No active session.',
      );
      return;
    }

    final dynamic mode =
        data['Mode'];

    final dynamic totalPatterns =
        data['Total Patterns'];

    final dynamic totalAttempts =
        data['Total Attempts'];

    final dynamic correctAttempts =
        data['Correct Attempts'];

    final dynamic wrongAttempts =
        data['Wrong Attempts'];

    final dynamic accuracy =
        data['Accuracy'];

    final dynamic totalCompletionTime =
        data['Total Completion Time'];

    // -------------------------------------------------------
    // Store a summary inside the session.
    // -------------------------------------------------------

    final Map<String, dynamic> levelPerformance = {
      'mode': mode,
      'totalPatterns': totalPatterns,
      'totalAttempts': totalAttempts,
      'correctAttempts': correctAttempts,
      'wrongAttempts': wrongAttempts,
      'accuracy': accuracy,
      'totalCompletionTime': totalCompletionTime,

      // Preserve the complete parsed performance payload.
      'rawData': Map<String, dynamic>.from(data),
    };

    await _sessionRef!.set({
      'levelPerformance': levelPerformance,

      // This allows the Admin/Caretaker analytics
      // to quickly identify completed sessions.
      'completedAt':
          FieldValue.serverTimestamp(),

      'status': 'completed',
    }, SetOptions(merge: true));

    debugPrint(
      'Firestore: Level performance saved.',
    );
  }

  // ---------------------------------------------------------
  // END SESSION
  // ---------------------------------------------------------

  Future<void> endSession() async {
    if (_sessionRef == null) {
      debugPrint(
        'Firestore: No active session to end.',
      );
      return;
    }

    final DocumentReference<Map<String, dynamic>>
        session = _sessionRef!;

    await session.set({
      'endedAt':
          FieldValue.serverTimestamp(),
      'status': 'completed',
    }, SetOptions(merge: true));

    debugPrint(
      'Firestore: Session ended: ${session.id}',
    );

    // Clear local session information.
    _sessionRef = null;
    _childId = null;
    _caretakerId = null;
    _gameId = null;
    _gameName = null;
  }

  // ---------------------------------------------------------
  // SET SESSION CONTEXT
  // ---------------------------------------------------------
  //
  // This will be useful later when the caretaker selects:
  //
  // Child → Play Game → Select Game → Connect
  //
  // We can set the child/caretaker/game before starting
  // the actual BLE session.
  // ---------------------------------------------------------

  void setSessionContext({
    String? childId,
    String? caretakerId,
    String? gameId,
    String? gameName,
  }) {
    _childId = _cleanValue(childId);
    _caretakerId = _cleanValue(caretakerId);
    _gameId = _cleanValue(gameId);
    _gameName = _cleanValue(gameName);

    debugPrint(
      'Firestore: Session context updated.',
    );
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

  String? get currentGameName {
    return _gameName;
  }

  // ---------------------------------------------------------
  // HELPER
  // ---------------------------------------------------------

  String? _cleanValue(String? value) {
    if (value == null) {
      return null;
    }

    final String cleaned = value.trim();

    if (cleaned.isEmpty) {
      return null;
    }

    return cleaned;
  }
}