const fs = require("node:fs");
const path = require("node:path");
const { after, before, beforeEach, test } = require("node:test");
const {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} = require("@firebase/rules-unit-testing");
const {
  collection,
  doc,
  getDoc,
  getDocs,
  setDoc,
  updateDoc,
  where,
  query,
} = require("firebase/firestore");

let environment;

before(async () => {
  environment = await initializeTestEnvironment({
    projectId: "demo-atl",
    firestore: {
      rules: fs.readFileSync(path.join(__dirname, "../../firestore.rules"), "utf8"),
    },
  });
});

after(async () => {
  await environment.cleanup();
});

beforeEach(async () => {
  await environment.clearFirestore();
  await environment.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, "users/admin"), { role: "admin", status: "active" });
    await setDoc(doc(db, "users/caretaker"), { role: "caretaker", status: "active" });
    await setDoc(doc(db, "users/parent"), { role: "parent", status: "active" });
    await setDoc(doc(db, "children/assigned"), {
      name: "Assigned child",
      caretakerId: "caretaker",
      parentId: "parent",
      status: "active",
    });
    await setDoc(doc(db, "children/unassigned"), {
      name: "Another child",
      status: "active",
    });
  });
});

test("administrator can list profiles and manage child documents", async () => {
  const db = environment.authenticatedContext("admin").firestore();
  await assertSucceeds(getDocs(collection(db, "users")));
  await assertSucceeds(setDoc(doc(db, "children/new-child"), {
    name: "New child",
    status: "active",
  }));
  await assertSucceeds(updateDoc(doc(db, "children/new-child"), {
    status: "inactive",
  }));
});

test("caretakers can read only assigned children and cannot edit them", async () => {
  const db = environment.authenticatedContext("caretaker").firestore();
  await assertSucceeds(getDoc(doc(db, "children/assigned")));
  await assertSucceeds(getDocs(query(
    collection(db, "children"),
    where("caretakerId", "==", "caretaker"),
  )));
  await assertFails(getDoc(doc(db, "children/unassigned")));
  await assertFails(updateDoc(doc(db, "children/assigned"), { name: "Changed" }));
});

test("clients cannot modify their role or create user profiles", async () => {
  const db = environment.authenticatedContext("caretaker").firestore();
  await assertFails(updateDoc(doc(db, "users/caretaker"), { role: "admin" }));
  await assertFails(setDoc(doc(db, "users/fake-admin"), {
    role: "admin",
    status: "active",
  }));
});

test("parents can read only children linked to their profile", async () => {
  const db = environment.authenticatedContext("parent").firestore();
  await assertSucceeds(getDoc(doc(db, "children/assigned")));
  await assertFails(getDoc(doc(db, "children/unassigned")));
});
