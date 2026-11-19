import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class PerformanceService {
  final FirebaseFirestore? _firestoreOverride;
  final FirebaseAuth? _authOverride;

  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;
  FirebaseAuth get _auth =>
      _authOverride ?? FirebaseAuth.instance;

  DocumentReference<Map<String, dynamic>>? _sessionRef;

  // ---------------------------------------------------------
  // CURRENT SESSION INFORMATION
  // ---------------------------------------------------------

  String? _childId;
  String? _caretakerId;
  String? _gameId;
  String? _gameName;
  int? _mode;

  bool _isCompleted = false;
  bool _isFinalizing = false;

  bool get isCompleted => _isCompleted;
  bool get isFinalizing => _isFinalizing;

  PerformanceService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestoreOverride = firestore,
        _authOverride = auth;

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
    if (_isFinalizing) {
      debugPrint(
        'Firestore: Cannot start session while finalization is in progress.',
      );
      throw StateError(
        'Cannot start a new session while finalization is in progress.',
      );
    }

    if (_sessionRef != null) {
      debugPrint(
        'Firestore: Session already active: ${_sessionRef!.id}',
      );
      return;
    }

    final effectiveChildId = _cleanValue(childId) ?? _childId;
    if (effectiveChildId == null || effectiveChildId.isEmpty) {
      debugPrint('Firestore: Cannot start session without a valid childId.');
      throw ArgumentError(
        'A valid childId is required to start a game session.',
      );
    }

    final effectiveCaretakerId = _cleanValue(caretakerId) ??
        _caretakerId ??
        _auth.currentUser?.uid;
    final effectiveGameId = _cleanValue(gameId) ?? _gameId;
    final effectiveGameName = _cleanValue(gameName) ?? _gameName;

    final sessionRef = _firestore.collection('sessions').doc();

    final sessionData = <String, dynamic>{
      'childId': effectiveChildId,
      'mode': mode,
      'deviceName': deviceName,
      'startedAt': FieldValue.serverTimestamp(),
      'status': 'active',
    };

    if (effectiveCaretakerId != null && effectiveCaretakerId.isNotEmpty) {
      sessionData['caretakerId'] = effectiveCaretakerId;
    }

    if (effectiveGameId != null && effectiveGameId.isNotEmpty) {
      sessionData['gameId'] = effectiveGameId;
    }

    if (effectiveGameName != null && effectiveGameName.isNotEmpty) {
      sessionData['gameName'] = effectiveGameName;
    }

    await sessionRef.set(sessionData);
    _sessionRef = sessionRef;
    _childId = effectiveChildId;
    _caretakerId = effectiveCaretakerId;
    _gameId = effectiveGameId;
    _gameName = effectiveGameName;
    _mode = mode;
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

    final dynamic rawMode = data['Mode'] ?? data['mode'];
    final int? authoritativeMode = rawMode is int
        ? rawMode
        : (rawMode is num
            ? rawMode.toInt()
            : int.tryParse(rawMode?.toString().trim() ?? ''));

    final Map<String, dynamic> sessionUpdate = {
      'levelPerformance': levelPerformance,
      'completedAt': FieldValue.serverTimestamp(),
      'status': 'completed',
    };

    if (authoritativeMode != null) {
      sessionUpdate['mode'] = authoritativeMode;
      _mode = authoritativeMode;
    }

    await _sessionRef!.set(sessionUpdate, SetOptions(merge: true));

    // ONLY mark completed after Firestore write succeeds
    _isCompleted = true;

    debugPrint(
      'Firestore: Level performance saved with authoritative mode: $authoritativeMode.',
    );
  }

  // ---------------------------------------------------------
  // UPDATE ACTIVE SESSION MODE
  // ---------------------------------------------------------

  Future<void> updateMode(int mode) async {
    if (_sessionRef == null) {
      debugPrint('Firestore: No active session to update mode.');
      return;
    }

    _mode = mode;

    try {
      await _sessionRef!.set({
        'mode': mode,
      }, SetOptions(merge: true));

      debugPrint('Firestore: Active session mode updated to $mode.');
    } catch (e) {
      debugPrint('Firestore: Failed to update session mode: $e');
    }
  }

  // ---------------------------------------------------------
  // END SESSION
  // ---------------------------------------------------------

  Future<void> endSession({bool interrupted = false}) async {
    if (_sessionRef == null) {
      debugPrint(
        'Firestore: No active session to end.',
      );
      return;
    }

    if (_isFinalizing) {
      debugPrint(
        'Firestore: Finalization already in progress for ${_sessionRef!.id}.',
      );
      return;
    }

    _isFinalizing = true;
    final DocumentReference<Map<String, dynamic>> session = _sessionRef!;

    try {
      // If saveLevelPerformance succeeded, status is already completed and must stay completed.
      // If game ended before level completion (or interrupted is requested), mark as interrupted.
      final String finalStatus = _isCompleted ? 'completed' : 'interrupted';

      await session.set({
        'endedAt': FieldValue.serverTimestamp(),
        'status': finalStatus,
      }, SetOptions(merge: true));

      debugPrint(
        'Firestore: Session ended: ${session.id} with status: $finalStatus',
      );

      // ONLY on success: clear active session reference and status
      _sessionRef = null;
      _mode = null;
      _isCompleted = false;
    } catch (e) {
      debugPrint('Firestore: Failed to finalize session: $e');
      // Do NOT discard _sessionRef on error to allow retry
      rethrow;
    } finally {
      _isFinalizing = false;
    }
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

  int? get currentMode {
    return _mode;
  }

  @visibleForTesting
  void setMockSessionRef(
    DocumentReference<Map<String, dynamic>>? ref, {
    bool isCompleted = false,
  }) {
    _sessionRef = ref;
    _isCompleted = isCompleted;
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