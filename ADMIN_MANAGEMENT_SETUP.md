# Admin Management Backend Setup

Caretaker Authentication accounts are created, renamed, and disabled by callable Cloud Functions using the Admin SDK. The Flutter client never creates or deletes another user's Auth identity. Child records remain in `children/{childId}` and use the existing `name`, `dateOfBirth`, `caretakerId`, `parentId`, and `status` fields. Archiving changes `status` to `inactive`; it does not delete child records or session history.

## Prerequisites

- Firebase CLI authenticated for the `atl-learning-performance` project (`firebase login`).
- Node.js 20 for Cloud Functions development and deployment. The project currently declares Node 20 as its runtime.
- JDK 21 or newer to run the current Firebase Firestore emulator.
- A Firebase project plan that supports deploying Cloud Functions.

## Bootstrap Administrator

The initial administrator profile must be provisioned by a trusted operator in Firestore at `users/{Firebase Auth UID}` with `role: "admin"` and `status: "active"`. Client writes to all `users` documents are denied by the new rules, so users cannot grant themselves administrator access. Do not publish a temporary open rule to bootstrap this record.

## Install and Deploy

From the app root:

```powershell
Set-Location functions
npm ci
Set-Location ..
firebase use atl
firebase deploy --only firestore:rules,firestore:indexes,functions
```

Use Node.js 20 for Functions commands. Use JDK 21 or later for the current Firebase CLI/emulator; older Java installations are rejected by the installed Firebase CLI.

The caretaker creation form requires an initial password of at least six characters. Share it with the caretaker through a separate secure channel; it is not stored in the profile. Creating the account through the callable function leaves the current administrator signed in.

Before deactivating a caretaker, reassign or unassign every child whose `caretakerId` points to that account. Deactivation then disables the Auth account and marks its profile inactive. Session records are retained. If the Auth or Firestore status update partially fails, retry the operation and inspect both the Auth account and profile status.

## Local Authorization Tests

With JDK 21+ installed, run from the app root:

```powershell
firebase emulators:exec --only firestore --project demo-atl "cd functions && npm test"
```

The test suite checks admin operations, caretaker and parent relationship scoping, and rejection of client-side role changes. Deploying rules or functions to production was not part of implementation verification.
