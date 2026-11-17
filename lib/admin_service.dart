import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

class AdminService {
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;
  final FirebaseFunctions _functions =
      FirebaseFunctions.instanceFor(region: 'us-central1');

  Future<String> createCaretakerAccount({
    required String name,
    required String email,
    required String password,
  }) async {
    final result = await _functions
        .httpsCallable('createCaretakerAccount')
        .call({
      'name': name.trim(), 
      'email': email.trim(),
      'password': password,
    });
    return result.data['uid'] as String;
  }

  Future<void> setCaretakerActive({
    required String caretakerId,
    required bool active,
  }) async {
    await _functions
        .httpsCallable('setCaretakerStatus')
        .call({
      'caretakerId': caretakerId,
      'active': active,
    });
  }

  Future<void> updateCaretakerName({
    required String caretakerId,
    required String name,
  }) async {
    await _functions
        .httpsCallable('updateCaretakerName')
        .call({
      'caretakerId': caretakerId,
      'name': name.trim(),
    });
  }

  // =========================================================
  // CARETAKERS
  // =========================================================

  Stream<QuerySnapshot<Map<String, dynamic>>>
      getCaretakers() {
    return _firestore
        .collection('users')
        .where('role', isEqualTo: 'caretaker')
        .orderBy('name')
        .snapshots();
  }

  // =========================================================
  // PARENTS
  // =========================================================

  Stream<QuerySnapshot<Map<String, dynamic>>>
      getParents() {
    return _firestore
        .collection('users')
        .where('role', isEqualTo: 'parent')
        .orderBy('name')
        .snapshots();
  }

  // =========================================================
  // CHILDREN
  // =========================================================

  Stream<QuerySnapshot<Map<String, dynamic>>>
      getChildren() {
    return _firestore
        .collection('children')
        .orderBy('name')
        .snapshots();
  }

  // =========================================================
  // SINGLE CHILD
  // =========================================================

  Stream<DocumentSnapshot<Map<String, dynamic>>>
      getChild(String childId) {
    return _firestore
        .collection('children')
        .doc(childId)
        .snapshots();
  }

  // =========================================================
  // CHILDREN ASSIGNED TO CARETAKER
  // =========================================================

  Stream<QuerySnapshot<Map<String, dynamic>>>
      getChildrenForCaretaker(
    String caretakerId,
  ) {
    return _firestore
        .collection('children')
        .where(
          'caretakerId',
          isEqualTo: caretakerId,
        )
        .snapshots();
  }

  // =========================================================
  // ADD CHILD
  // =========================================================

  Future<String> addChild({
    required String name,
    String? dateOfBirth,
    String? caretakerId,
    String? parentId,
  }) async {
    final document =
        await _firestore.collection('children').add({
      'name': name.trim(),
      'dateOfBirth': dateOfBirth,
      'caretakerId': caretakerId,
      'parentId': parentId,
      'status': 'active',
      'createdAt':
          FieldValue.serverTimestamp(),
      'updatedAt':
          FieldValue.serverTimestamp(),
    });

    return document.id;
  }

  // =========================================================
  // UPDATE CHILD
  // =========================================================

  Future<void> updateChild({
    required String childId,
    String? name,
    String? dateOfBirth,
    bool clearDateOfBirth = false,
    String? caretakerId,
    bool clearCaretaker = false,
    String? parentId,
    String? status,
  }) async {
    final Map<String, dynamic> updates = {
      'updatedAt':
          FieldValue.serverTimestamp(),
    };

    if (name != null) {
      updates['name'] = name.trim();
    }

    if (clearDateOfBirth || dateOfBirth != null) {
      updates['dateOfBirth'] = clearDateOfBirth
          ? null
          : dateOfBirth;
    }

    if (clearCaretaker || caretakerId != null) {
      updates['caretakerId'] = clearCaretaker
          ? null
          : caretakerId;
    }

    if (parentId != null) {
      updates['parentId'] =
          parentId;
    }

    if (status != null) {
      updates['status'] = status;
    }

    await _firestore
        .collection('children')
        .doc(childId)
        .update(updates);
  }

  // =========================================================
  // ASSIGN CHILD TO CARETAKER
  // =========================================================

  Future<void> assignChildToCaretaker({
    required String childId,
    required String caretakerId,
  }) async {
    await _firestore
        .collection('children')
        .doc(childId)
        .update({
      'caretakerId': caretakerId,
      'updatedAt':
          FieldValue.serverTimestamp(),
    });
  }

  // =========================================================
  // REMOVE CHILD FROM CARETAKER
  // =========================================================

  Future<void> removeChildFromCaretaker(
    String childId,
  ) async {
    await _firestore
        .collection('children')
        .doc(childId)
        .update({
      'caretakerId': null,
      'updatedAt':
          FieldValue.serverTimestamp(),
    });
  }

  // =========================================================
  // ASSIGN PARENT TO CHILD
  // =========================================================

  Future<void> assignParentToChild({
    required String childId,
    required String parentId,
  }) async {
    await _firestore
        .collection('children')
        .doc(childId)
        .update({
      'parentId': parentId,
      'updatedAt':
          FieldValue.serverTimestamp(),
    });
  }

  // =========================================================
  // REMOVE PARENT FROM CHILD
  // =========================================================

  Future<void> removeParentFromChild(
    String childId,
  ) async {
    await _firestore
        .collection('children')
        .doc(childId)
        .update({
      'parentId': null,
      'updatedAt':
          FieldValue.serverTimestamp(),
    });
  }

  // =========================================================
  // DEACTIVATE USER
  // =========================================================

  Future<void> deactivateUser(
    String userId,
  ) async {
    await setCaretakerActive(
      caretakerId: userId,
      active: false,
    );
  }

  // =========================================================
  // ACTIVATE USER
  // =========================================================

  Future<void> activateUser(
    String userId,
  ) async {
    await setCaretakerActive(
      caretakerId: userId,
      active: true,
    );
  }

  // =========================================================
  // DELETE CHILD
  // =========================================================

  Future<void> deleteChild(
    String childId,
  ) async {
    await _firestore
        .collection('children')
        .doc(childId)
        .update({
      'status': 'inactive',
      'updatedAt':
          FieldValue.serverTimestamp(),
    });
  }

  // =========================================================
  // GAMES
  // =========================================================

  Stream<QuerySnapshot<Map<String, dynamic>>> getGames() {
    return _firestore
        .collection('games')
        .where(
          'active',
          isEqualTo: true,
        )
        .snapshots();
  }

  // =========================================================
  // ADD GAME
  // =========================================================

  Future<String> addGame({
    required String gameId,
    required String name,
    required String description,
  }) async {
    await _firestore
        .collection('games')
        .doc(gameId)
        .set({
      'name': name.trim(),
      'description':
          description.trim(),
      'active': true,
      'createdAt':
          FieldValue.serverTimestamp(),
      'updatedAt':
          FieldValue.serverTimestamp(),
    });

    return gameId;
  }

  // =========================================================
  // DISABLE GAME
  // =========================================================

  Future<void> disableGame(
    String gameId,
  ) async {
    await _firestore
        .collection('games')
        .doc(gameId)
        .update({
      'active': false,
      'updatedAt':
          FieldValue.serverTimestamp(),
    });
  }

  // =========================================================
  // GAME SESSIONS FOR A CHILD
  // =========================================================

  Stream<QuerySnapshot<Map<String, dynamic>>>
        getChildGameSessions({
      required String childId,
      required String gameId,
    }) {
      return _firestore
          .collection('sessions')
          .where(
            'childId',
            isEqualTo: childId,
          )
          .where(
            'gameId',
            isEqualTo: gameId,
          )
          .snapshots();
    }
    Stream<QuerySnapshot<Map<String, dynamic>>>
        getChildSessions({
    required String childId,
    required String caretakerId,
  }) {
      return _firestore
          .collection('sessions')
          .where(
            'childId',
            isEqualTo: childId,
          )
        .where(
          'caretakerId',
          isEqualTo: caretakerId,
        )
          .snapshots();
    }
}