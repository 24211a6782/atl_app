const { initializeApp } = require("firebase-admin/app");
const { getAuth } = require("firebase-admin/auth");
const { FieldValue, getFirestore } = require("firebase-admin/firestore");
const { HttpsError, onCall } = require("firebase-functions/v2/https");

initializeApp();

const db = getFirestore();
const auth = getAuth();

async function requireAdmin(request) {
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "Sign in is required.");
  }

  const snapshot = await db.collection("users").doc(request.auth.uid).get();
  const profile = snapshot.data();

  if (
    !snapshot.exists ||
    profile.role !== "admin" ||
    profile.status === "inactive" ||
    profile.status === "disabled"
  ) {
    throw new HttpsError("permission-denied", "Administrator access is required.");
  }
}

exports.createCaretakerAccount = onCall({ region: "us-central1" }, async (request) => {
  await requireAdmin(request);

  const name = typeof request.data?.name === "string" ? request.data.name.trim() : "";
  const email = typeof request.data?.email === "string" ? request.data.email.trim().toLowerCase() : "";
  const password = typeof request.data?.password === "string" ? request.data.password : "";

  if (!name || !email || password.length < 6) {
    throw new HttpsError("invalid-argument", "Name, valid email, and a password of at least 6 characters are required.");
  }

  let userRecord;
  try {
    userRecord = await auth.createUser({ email, password, displayName: name });
    const profileRef = db.collection("users").doc(userRecord.uid);
    const existingProfile = await profileRef.get();

    if (existingProfile.exists) {
      throw new HttpsError("already-exists", "A profile already exists for this account.");
    }

    await profileRef.create({
      name,
      email,
      role: "caretaker",
      status: "active",
      createdAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    });
  } catch (error) {
    if (userRecord) {
      await auth.deleteUser(userRecord.uid).catch(() => {});
    }

    if (error instanceof HttpsError) {
      throw error;
    }
    if (error.code === "auth/email-already-exists") {
      throw new HttpsError("already-exists", "An account already uses this email address.");
    }
    throw new HttpsError("internal", "Caretaker account could not be created.");
  }

  return { uid: userRecord.uid };
});

exports.setCaretakerStatus = onCall({ region: "us-central1" }, async (request) => {
  await requireAdmin(request);

  const caretakerId = typeof request.data?.caretakerId === "string" ? request.data.caretakerId.trim() : "";
  const active = request.data?.active;

  if (!caretakerId || typeof active !== "boolean") {
    throw new HttpsError("invalid-argument", "Caretaker ID and active status are required.");
  }
  if (caretakerId === request.auth.uid) {
    throw new HttpsError("failed-precondition", "You cannot deactivate your own administrator account.");
  }

  const profileRef = db.collection("users").doc(caretakerId);
  const profileSnapshot = await profileRef.get();
  const profile = profileSnapshot.data();

  if (!profileSnapshot.exists || profile.role !== "caretaker") {
    throw new HttpsError("not-found", "Caretaker account was not found.");
  }

  if (!active) {
    const assignedChildren = await db.collection("children")
      .where("caretakerId", "==", caretakerId)
      .limit(1)
      .get();

    if (!assignedChildren.empty) {
      throw new HttpsError(
        "failed-precondition",
        "Reassign or unassign this caretaker's children before deactivation.",
      );
    }
  }

  const userRecord = await auth.getUser(caretakerId);
  const previousDisabled = userRecord.disabled;
  const nextStatus = active ? "active" : "inactive";

  try {
    await auth.updateUser(caretakerId, { disabled: !active });
    await profileRef.update({ status: nextStatus, updatedAt: FieldValue.serverTimestamp() });
  } catch (error) {
    await auth.updateUser(caretakerId, { disabled: previousDisabled }).catch(() => {});
    throw new HttpsError("internal", "Caretaker status could not be updated. Retry the operation.");
  }

  return { caretakerId, status: nextStatus };
});

exports.updateCaretakerName = onCall({ region: "us-central1" }, async (request) => {
  await requireAdmin(request);

  const caretakerId = typeof request.data?.caretakerId === "string" ? request.data.caretakerId.trim() : "";
  const name = typeof request.data?.name === "string" ? request.data.name.trim() : "";

  if (!caretakerId || !name) {
    throw new HttpsError("invalid-argument", "Caretaker ID and name are required.");
  }

  const profileRef = db.collection("users").doc(caretakerId);
  const profileSnapshot = await profileRef.get();
  const profile = profileSnapshot.data();
  if (!profileSnapshot.exists || profile.role !== "caretaker") {
    throw new HttpsError("not-found", "Caretaker account was not found.");
  }

  const userRecord = await auth.getUser(caretakerId);
  const previousName = userRecord.displayName || "";
  try {
    await auth.updateUser(caretakerId, { displayName: name });
    await profileRef.update({ name, updatedAt: FieldValue.serverTimestamp() });
  } catch (error) {
    await auth.updateUser(caretakerId, { displayName: previousName }).catch(() => {});
    throw new HttpsError("internal", "Caretaker profile could not be updated.");
  }

  return { caretakerId, name };
});
