/**
 * Learnio — Firestore Security Rules Unit Tests
 *
 * Covers every concern from the Final Firestore Security Hardening task:
 *   1. Parents: read-only on sessions, buttonResponses, patterns
 *   2. Caretakers: cannot modify completed sessions (except endSession write)
 *   3. Session create: childId optional, caretakerId enforced
 *   4. Completed-session guard on update
 *   5. buttonResponses: create-only, active sessions only
 *   6. patterns: create+update, active sessions only
 *   7. Privilege escalation blocked
 *   8. Unauthenticated access blocked
 *   9. Admin bypass works correctly
 *
 * Run from: c:\Users\varen\Documents\ATL\atl_app\functions\
 *   npm test
 *
 * Requires Java (present) and the Firebase Emulator jar.
 * @firebase/rules-unit-testing downloads the jar on first run.
 * The jar is ~50 MB; allow ~2 min on first execution.
 */

"use strict";

const fs   = require("node:fs");
const path = require("node:path");
const { after, before, beforeEach, test } = require("node:test");
const {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} = require("@firebase/rules-unit-testing");
const {
  collection,
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  query,
  setDoc,
  updateDoc,
  where,
} = require("firebase/firestore");

// ---------------------------------------------------------------------------
// ENVIRONMENT SETUP
// ---------------------------------------------------------------------------

let environment;

const RULES_PATH = path.join(__dirname, "../../firestore.rules");

before(async () => {
  environment = await initializeTestEnvironment({
    projectId: "demo-atl",
    firestore: {
      rules: fs.readFileSync(RULES_PATH, "utf8"),
      host: "127.0.0.1",
      port: 8080,
    },
  });
});

after(async () => {
  await environment.cleanup();
});

beforeEach(async () => {
  await environment.clearFirestore();

  // Seed baseline data bypassing security rules
  await environment.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();

    // User profiles
    await setDoc(doc(db, "users/admin"),     { role: "admin",     status: "active" });
    await setDoc(doc(db, "users/caretaker"), { role: "caretaker", status: "active" });
    await setDoc(doc(db, "users/caretaker2"),{ role: "caretaker", status: "active" });
    await setDoc(doc(db, "users/parent"),    { role: "parent",    status: "active" });
    await setDoc(doc(db, "users/inactive"),  { role: "caretaker", status: "inactive" });

    // Children
    await setDoc(doc(db, "children/child1"), {
      name: "Child One", caretakerId: "caretaker", parentId: "parent", status: "active",
    });
    await setDoc(doc(db, "children/child2"), {
      name: "Child Two", caretakerId: "caretaker2", status: "active",
    });
    await setDoc(doc(db, "children/unassigned"), {
      name: "Unassigned", status: "active",
    });

    // Sessions
    // active session owned by caretaker for child1
    await setDoc(doc(db, "sessions/active-session"), {
      caretakerId: "caretaker", childId: "child1",
      gameId: "g1", gameName: "Pattern Matching",
      mode: 1, deviceName: "ATL Device",
      startedAt: new Date(), status: "active",
    });
    // completed session owned by caretaker for child1
    await setDoc(doc(db, "sessions/completed-session"), {
      caretakerId: "caretaker", childId: "child1",
      gameId: "g1", gameName: "Pattern Matching",
      mode: 1, deviceName: "ATL Device",
      startedAt: new Date(), status: "completed",
      levelPerformance: { accuracy: 90, totalPatterns: 5, totalAttempts: 10, correctAttempts: 9, wrongAttempts: 1, totalCompletionTime: 120 },
      completedAt: new Date(),
    });
    // session without childId (BLE started without child context)
    await setDoc(doc(db, "sessions/no-child-session"), {
      caretakerId: "caretaker",
      mode: 1, deviceName: "ATL Device",
      startedAt: new Date(), status: "active",
    });
    // session owned by caretaker2
    await setDoc(doc(db, "sessions/other-caretaker-session"), {
      caretakerId: "caretaker2", childId: "child2",
      mode: 1, deviceName: "ATL Device",
      startedAt: new Date(), status: "active",
    });

    // buttonResponses for active session
    await setDoc(doc(db, "sessions/active-session/buttonResponses/resp1"), {
      mode: 1, button: 1, correct: true, responseTime: 450, timestamp: new Date(),
    });
    // patterns for active session
    await setDoc(doc(db, "sessions/active-session/patterns/pattern_1"), {
      patternNumber: 1, totalAttempts: 3, correctAttempts: 2,
      wrongAttempts: 1, accuracy: 66.7, completionTime: 30, timestamp: new Date(),
    });
    // buttonResponses for completed session
    await setDoc(doc(db, "sessions/completed-session/buttonResponses/resp1"), {
      mode: 1, button: 2, correct: false, responseTime: 800, timestamp: new Date(),
    });
    // patterns for completed session
    await setDoc(doc(db, "sessions/completed-session/patterns/pattern_1"), {
      patternNumber: 1, totalAttempts: 2, correctAttempts: 2,
      wrongAttempts: 0, accuracy: 100, completionTime: 25, timestamp: new Date(),
    });

    // Games
    await setDoc(doc(db, "games/active-game"),   { name: "Pattern Matching", active: true });
    await setDoc(doc(db, "games/inactive-game"),  { name: "Hidden Game",      active: false });
  });
});

// ===========================================================================
// HELPERS
// ===========================================================================

const db  = (uid) => environment.authenticatedContext(uid).firestore();
const adb = ()    => environment.unauthenticatedContext().firestore();

// ===========================================================================
// 1. USERS COLLECTION
// ===========================================================================

test("users — admin can list all profiles", async () => {
  await assertSucceeds(getDocs(collection(db("admin"), "users")));
});

test("users — user can read own profile", async () => {
  await assertSucceeds(getDoc(doc(db("caretaker"), "users/caretaker")));
});

test("users — user cannot read another's profile", async () => {
  await assertFails(getDoc(doc(db("caretaker"), "users/admin")));
});

test("users — caretaker cannot list users", async () => {
  await assertFails(getDocs(collection(db("caretaker"), "users")));
});

test("users — caretaker cannot escalate own role to admin [privilege escalation]", async () => {
  await assertFails(updateDoc(doc(db("caretaker"), "users/caretaker"), { role: "admin" }));
});

test("users — caretaker cannot create a fake admin account [privilege escalation]", async () => {
  await assertFails(setDoc(doc(db("caretaker"), "users/fake-admin"), { role: "admin", status: "active" }));
});

test("users — parent cannot modify own profile", async () => {
  await assertFails(updateDoc(doc(db("parent"), "users/parent"), { role: "admin" }));
});

test("users — unauthenticated cannot read any profile", async () => {
  await assertFails(getDoc(doc(adb(), "users/admin")));
});

// ===========================================================================
// 2. CHILDREN COLLECTION
// ===========================================================================

test("children — admin can read any child", async () => {
  await assertSucceeds(getDoc(doc(db("admin"), "children/child1")));
  await assertSucceeds(getDoc(doc(db("admin"), "children/unassigned")));
});

test("children — admin can create and update a child", async () => {
  await assertSucceeds(setDoc(doc(db("admin"), "children/new-child"), { name: "New", status: "active" }));
  await assertSucceeds(updateDoc(doc(db("admin"), "children/new-child"), { status: "inactive" }));
});

test("children — admin cannot delete a child", async () => {
  await assertFails(deleteDoc(doc(db("admin"), "children/child1")));
});

test("children — caretaker can read own assigned child", async () => {
  await assertSucceeds(getDoc(doc(db("caretaker"), "children/child1")));
});

test("children — caretaker can list own children via query filter", async () => {
  await assertSucceeds(getDocs(query(
    collection(db("caretaker"), "children"),
    where("caretakerId", "==", "caretaker"),
  )));
});

test("children — caretaker cannot read unassigned child", async () => {
  await assertFails(getDoc(doc(db("caretaker"), "children/unassigned")));
});

test("children — caretaker cannot read another caretaker's child", async () => {
  await assertFails(getDoc(doc(db("caretaker"), "children/child2")));
});

test("children — caretaker cannot create or update a child", async () => {
  await assertFails(setDoc(doc(db("caretaker"), "children/new-child"), { name: "New", status: "active" }));
  await assertFails(updateDoc(doc(db("caretaker"), "children/child1"), { name: "Changed" }));
});

test("children — parent can read own assigned child", async () => {
  await assertSucceeds(getDoc(doc(db("parent"), "children/child1")));
});

test("children — parent cannot read unassigned child", async () => {
  await assertFails(getDoc(doc(db("parent"), "children/unassigned")));
});

test("children — parent cannot read another parent's child", async () => {
  await assertFails(getDoc(doc(db("parent"), "children/child2")));
});

test("children — parent cannot update a child", async () => {
  await assertFails(updateDoc(doc(db("parent"), "children/child1"), { parentId: "parent" }));
});

test("children — inactive caretaker cannot read assigned child", async () => {
  await assertFails(getDoc(doc(db("inactive"), "children/child1")));
});

test("children — unauthenticated cannot read any child", async () => {
  await assertFails(getDoc(doc(adb(), "children/child1")));
});

// ===========================================================================
// 3. SESSIONS — READS
// ===========================================================================

test("sessions — admin can read any session", async () => {
  await assertSucceeds(getDoc(doc(db("admin"), "sessions/active-session")));
  await assertSucceeds(getDoc(doc(db("admin"), "sessions/other-caretaker-session")));
});

test("sessions — caretaker can read own session (with childId)", async () => {
  await assertSucceeds(getDoc(doc(db("caretaker"), "sessions/active-session")));
  await assertSucceeds(getDoc(doc(db("caretaker"), "sessions/completed-session")));
});

test("sessions — caretaker can read own session without childId", async () => {
  await assertSucceeds(getDoc(doc(db("caretaker"), "sessions/no-child-session")));
});

test("sessions — caretaker cannot read another caretaker's session", async () => {
  await assertFails(getDoc(doc(db("caretaker"), "sessions/other-caretaker-session")));
});

test("sessions — parent can read session linked to their child", async () => {
  await assertSucceeds(getDoc(doc(db("parent"), "sessions/active-session")));
  await assertSucceeds(getDoc(doc(db("parent"), "sessions/completed-session")));
});

test("sessions — parent cannot read session not linked to their child", async () => {
  await assertFails(getDoc(doc(db("parent"), "sessions/other-caretaker-session")));
  await assertFails(getDoc(doc(db("parent"), "sessions/no-child-session")));
});

test("sessions — unauthenticated cannot read any session", async () => {
  await assertFails(getDoc(doc(adb(), "sessions/active-session")));
});

// ===========================================================================
// 4. SESSIONS — CREATE
// ===========================================================================

test("sessions — caretaker can create session with assigned child", async () => {
  await assertSucceeds(setDoc(doc(db("caretaker"), "sessions/new-session"), {
    caretakerId: "caretaker", childId: "child1",
    gameId: "g1", gameName: "Pattern Matching",
    mode: 1, deviceName: "ATL Device",
    startedAt: new Date(), status: "active",
  }));
});

test("sessions — caretaker can create session WITHOUT childId (BLE without child context)", async () => {
  await assertSucceeds(setDoc(doc(db("caretaker"), "sessions/no-child-new"), {
    caretakerId: "caretaker",
    mode: 1, deviceName: "ATL Device",
    startedAt: new Date(), status: "active",
  }));
});

test("sessions — caretaker cannot create session with another caretaker's child", async () => {
  await assertFails(setDoc(doc(db("caretaker"), "sessions/bad-session"), {
    caretakerId: "caretaker", childId: "child2",
    mode: 1, deviceName: "ATL Device",
    startedAt: new Date(), status: "active",
  }));
});

test("sessions — caretaker cannot create session with wrong caretakerId [privilege escalation]", async () => {
  await assertFails(setDoc(doc(db("caretaker"), "sessions/bad-session"), {
    caretakerId: "admin",   // not caller's uid
    childId: "child1", mode: 1, deviceName: "ATL Device",
    startedAt: new Date(), status: "active",
  }));
});

test("sessions — caretaker cannot create session with status:'completed' [fake history]", async () => {
  await assertFails(setDoc(doc(db("caretaker"), "sessions/fake-completed"), {
    caretakerId: "caretaker", childId: "child1",
    mode: 1, deviceName: "ATL Device",
    startedAt: new Date(), status: "completed",
  }));
});

test("sessions — parent cannot create a session", async () => {
  await assertFails(setDoc(doc(db("parent"), "sessions/parent-session"), {
    caretakerId: "parent", childId: "child1",
    mode: 1, deviceName: "ATL Device",
    startedAt: new Date(), status: "active",
  }));
});

test("sessions — unauthenticated cannot create a session", async () => {
  await assertFails(setDoc(doc(adb(), "sessions/anon-session"), {
    caretakerId: "anon", mode: 1, deviceName: "ATL Device",
    startedAt: new Date(), status: "active",
  }));
});

// ===========================================================================
// 5. SESSIONS — UPDATE (saveLevelPerformance, endSession, completed-session guard)
// ===========================================================================

test("sessions — caretaker can run saveLevelPerformance() on active session", async () => {
  // Simulates: set({levelPerformance, completedAt, status:'completed'}, merge:true)
  await assertSucceeds(setDoc(doc(db("caretaker"), "sessions/active-session"), {
    levelPerformance: { accuracy: 85, totalPatterns: 5, totalAttempts: 10,
                        correctAttempts: 8, wrongAttempts: 2, totalCompletionTime: 90 },
    completedAt: new Date(),
    status: "completed",
  }, { merge: true }));
});

test("sessions — caretaker can run endSession() on already-completed session", async () => {
  // Simulates: set({endedAt, status:'completed'}, merge:true) after saveLevelPerformance
  await assertSucceeds(setDoc(doc(db("caretaker"), "sessions/completed-session"), {
    endedAt: new Date(),
    status: "completed",   // unchanged value
  }, { merge: true }));
});

test("sessions — caretaker cannot re-write levelPerformance on completed session [historical tampering]", async () => {
  await assertFails(setDoc(doc(db("caretaker"), "sessions/completed-session"), {
    levelPerformance: { accuracy: 100, totalPatterns: 5, totalAttempts: 5,
                        correctAttempts: 5, wrongAttempts: 0, totalCompletionTime: 10 },
    status: "completed",
  }, { merge: true }));
});

test("sessions — caretaker cannot revert status from completed to active [unlock attack]", async () => {
  await assertFails(setDoc(doc(db("caretaker"), "sessions/completed-session"), {
    status: "active",
  }, { merge: true }));
});

test("sessions — caretaker cannot change caretakerId on existing session [ownership hijack]", async () => {
  await assertFails(setDoc(doc(db("caretaker"), "sessions/active-session"), {
    caretakerId: "caretaker2",
    status: "active",
  }, { merge: true }));
});

test("sessions — caretaker cannot change childId on existing session [child hijack]", async () => {
  await assertFails(setDoc(doc(db("caretaker"), "sessions/active-session"), {
    childId: "child2",
    status: "active",
  }, { merge: true }));
});

test("sessions — parent cannot update a session", async () => {
  await assertFails(setDoc(doc(db("parent"), "sessions/active-session"), {
    endedAt: new Date(), status: "completed",
  }, { merge: true }));
});

test("sessions — caretaker cannot update another caretaker's session", async () => {
  await assertFails(setDoc(doc(db("caretaker"), "sessions/other-caretaker-session"), {
    endedAt: new Date(), status: "completed",
  }, { merge: true }));
});

// ===========================================================================
// 6. SESSIONS — DELETE
// ===========================================================================

test("sessions — nobody can delete a session", async () => {
  await assertFails(deleteDoc(doc(db("admin"),     "sessions/active-session")));
  await assertFails(deleteDoc(doc(db("caretaker"), "sessions/active-session")));
  await assertFails(deleteDoc(doc(db("parent"),    "sessions/active-session")));
});

// ===========================================================================
// 7. buttonResponses — READS
// ===========================================================================

test("buttonResponses — admin can read responses", async () => {
  await assertSucceeds(getDocs(collection(db("admin"), "sessions/active-session/buttonResponses")));
  await assertSucceeds(getDocs(collection(db("admin"), "sessions/completed-session/buttonResponses")));
});

test("buttonResponses — caretaker can read own session's responses", async () => {
  await assertSucceeds(getDocs(collection(db("caretaker"), "sessions/active-session/buttonResponses")));
  await assertSucceeds(getDocs(collection(db("caretaker"), "sessions/completed-session/buttonResponses")));
});

test("buttonResponses — parent can read responses for their child's session", async () => {
  await assertSucceeds(getDocs(collection(db("parent"), "sessions/active-session/buttonResponses")));
  await assertSucceeds(getDocs(collection(db("parent"), "sessions/completed-session/buttonResponses")));
});

test("buttonResponses — caretaker cannot read another caretaker's session responses", async () => {
  await assertFails(getDocs(collection(db("caretaker"), "sessions/other-caretaker-session/buttonResponses")));
});

test("buttonResponses — unauthenticated cannot read responses", async () => {
  await assertFails(getDocs(collection(adb(), "sessions/active-session/buttonResponses")));
});

// ===========================================================================
// 8. buttonResponses — WRITES
// ===========================================================================

test("buttonResponses — caretaker can add() response to active session", async () => {
  // add() = create with auto-generated ID; use setDoc with auto-id equivalent
  await assertSucceeds(setDoc(doc(collection(db("caretaker"), "sessions/active-session/buttonResponses")), {
    mode: 1, button: 2, correct: false, responseTime: 600, timestamp: new Date(),
  }));
});

test("buttonResponses — caretaker cannot add() response to completed session [backdating]", async () => {
  await assertFails(setDoc(doc(collection(db("caretaker"), "sessions/completed-session/buttonResponses")), {
    mode: 1, button: 1, correct: true, responseTime: 200, timestamp: new Date(),
  }));
});

test("buttonResponses — parent cannot create a response", async () => {
  await assertFails(setDoc(doc(collection(db("parent"), "sessions/active-session/buttonResponses")), {
    mode: 1, button: 1, correct: true, responseTime: 300, timestamp: new Date(),
  }));
});

test("buttonResponses — caretaker cannot update an existing response [immutability]", async () => {
  await assertFails(updateDoc(
    doc(db("caretaker"), "sessions/active-session/buttonResponses/resp1"),
    { correct: true }
  ));
});

test("buttonResponses — caretaker cannot delete a response", async () => {
  await assertFails(deleteDoc(doc(db("caretaker"), "sessions/active-session/buttonResponses/resp1")));
});

test("buttonResponses — admin cannot delete a response", async () => {
  await assertFails(deleteDoc(doc(db("admin"), "sessions/active-session/buttonResponses/resp1")));
});

test("buttonResponses — unauthenticated cannot create a response", async () => {
  await assertFails(setDoc(doc(collection(adb(), "sessions/active-session/buttonResponses")), {
    mode: 1, button: 1, correct: true, responseTime: 100, timestamp: new Date(),
  }));
});

// ===========================================================================
// 9. patterns — READS
// ===========================================================================

test("patterns — admin can read patterns", async () => {
  await assertSucceeds(getDocs(collection(db("admin"), "sessions/active-session/patterns")));
});

test("patterns — caretaker can read own session's patterns", async () => {
  await assertSucceeds(getDocs(collection(db("caretaker"), "sessions/active-session/patterns")));
  await assertSucceeds(getDocs(collection(db("caretaker"), "sessions/completed-session/patterns")));
});

test("patterns — parent can read patterns for their child's session", async () => {
  await assertSucceeds(getDocs(collection(db("parent"), "sessions/active-session/patterns")));
  await assertSucceeds(getDocs(collection(db("parent"), "sessions/completed-session/patterns")));
});

test("patterns — caretaker cannot read another caretaker's session patterns", async () => {
  await assertFails(getDocs(collection(db("caretaker"), "sessions/other-caretaker-session/patterns")));
});

test("patterns — unauthenticated cannot read patterns", async () => {
  await assertFails(getDocs(collection(adb(), "sessions/active-session/patterns")));
});

// ===========================================================================
// 10. patterns — WRITES
// ===========================================================================

test("patterns — caretaker can set() (create) a pattern on active session", async () => {
  await assertSucceeds(setDoc(doc(db("caretaker"), "sessions/active-session/patterns/pattern_2"), {
    patternNumber: 2, totalAttempts: 4, correctAttempts: 3,
    wrongAttempts: 1, accuracy: 75, completionTime: 20, timestamp: new Date(),
  }));
});

test("patterns — caretaker can set() (overwrite/update) an existing pattern on active session [ESP32 re-send]", async () => {
  await assertSucceeds(setDoc(doc(db("caretaker"), "sessions/active-session/patterns/pattern_1"), {
    patternNumber: 1, totalAttempts: 5, correctAttempts: 4,
    wrongAttempts: 1, accuracy: 80, completionTime: 35, timestamp: new Date(),
  }));
});

test("patterns — caretaker cannot write pattern to completed session [post-game injection]", async () => {
  await assertFails(setDoc(doc(db("caretaker"), "sessions/completed-session/patterns/pattern_2"), {
    patternNumber: 2, totalAttempts: 2, correctAttempts: 2,
    wrongAttempts: 0, accuracy: 100, completionTime: 15, timestamp: new Date(),
  }));
});

test("patterns — parent cannot write a pattern", async () => {
  await assertFails(setDoc(doc(db("parent"), "sessions/active-session/patterns/pattern_3"), {
    patternNumber: 3, totalAttempts: 1, correctAttempts: 1,
    wrongAttempts: 0, accuracy: 100, completionTime: 5, timestamp: new Date(),
  }));
});

test("patterns — caretaker cannot delete a pattern", async () => {
  await assertFails(deleteDoc(doc(db("caretaker"), "sessions/active-session/patterns/pattern_1")));
});

test("patterns — admin cannot delete a pattern", async () => {
  await assertFails(deleteDoc(doc(db("admin"), "sessions/active-session/patterns/pattern_1")));
});

test("patterns — unauthenticated cannot write a pattern", async () => {
  await assertFails(setDoc(doc(adb(), "sessions/active-session/patterns/pattern_x"), {
    patternNumber: 99, totalAttempts: 0, correctAttempts: 0,
    wrongAttempts: 0, accuracy: 0, completionTime: 0, timestamp: new Date(),
  }));
});

// ===========================================================================
// 11. GAMES COLLECTION
// ===========================================================================

test("games — admin can read active and inactive games", async () => {
  await assertSucceeds(getDoc(doc(db("admin"), "games/active-game")));
  await assertSucceeds(getDoc(doc(db("admin"), "games/inactive-game")));
});

test("games — caretaker can read active game", async () => {
  await assertSucceeds(getDoc(doc(db("caretaker"), "games/active-game")));
});

test("games — caretaker cannot read inactive game", async () => {
  await assertFails(getDoc(doc(db("caretaker"), "games/inactive-game")));
});

test("games — caretaker can list games with active:true filter", async () => {
  await assertSucceeds(getDocs(query(
    collection(db("caretaker"), "games"),
    where("active", "==", true),
  )));
});

test("games — caretaker cannot create a game", async () => {
  await assertFails(setDoc(doc(db("caretaker"), "games/new-game"), { name: "Hack", active: true }));
});

test("games — admin can create and update a game", async () => {
  await assertSucceeds(setDoc(doc(db("admin"), "games/new-game"), { name: "New", active: true }));
  await assertSucceeds(updateDoc(doc(db("admin"), "games/new-game"), { active: false }));
});

test("games — nobody can delete a game", async () => {
  await assertFails(deleteDoc(doc(db("admin"),     "games/active-game")));
  await assertFails(deleteDoc(doc(db("caretaker"), "games/active-game")));
});

test("games — unauthenticated cannot read any game", async () => {
  await assertFails(getDoc(doc(adb(), "games/active-game")));
});

// ===========================================================================
// 12. CATCH-ALL — arbitrary collections
// ===========================================================================

test("catch-all — nobody can read or write an unlisted collection", async () => {
  await assertFails(getDoc(doc(db("admin"),     "audit/log1")));
  await assertFails(setDoc(doc(db("admin"),     "audit/log1"), { data: true }));
  await assertFails(getDoc(doc(db("caretaker"), "audit/log1")));
  await assertFails(getDoc(doc(adb(),           "audit/log1")));
});
