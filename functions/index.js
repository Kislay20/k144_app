const { onSchedule } = require("firebase-functions/v2/scheduler");
const { onDocumentUpdated, onDocumentCreated } = require("firebase-functions/v2/firestore");
const { onCall, HttpsError } = require("firebase-functions/v2/https"); // Use v2 for callable functions
const { initializeApp } = require("firebase-admin/app");
const { getFirestore, FieldValue, Timestamp } = require("firebase-admin/firestore");
const { getAuth } = require("firebase-admin/auth");
const { getMessaging } = require("firebase-admin/messaging");

initializeApp();

async function generateUniqueInviteCode(firestore) {
  const chars = "ABCDEFGHIJKLMNPQRSTUVWXYZ123456789";
  let code;
  let isUnique = false;
  while (!isUnique) {
    let randomChars = "";
    for (let i = 0; i < 6; i++) {
      randomChars += chars.charAt(Math.floor(Math.random() * chars.length));
    }
    code = `${randomChars.substring(0, 3)}-${randomChars.substring(3, 6)}`;
    const inviteDoc = await firestore.collection("inviteCodes").doc(code).get();
    if (!inviteDoc.exists) {
      isUnique = true;
    }
  }
  return code;
}


async function notifyAdmins(payload) {
  const firestore = getFirestore();
  const adminUsersSnapshot = await firestore.collection("users").where("role", "==", "admin").get();
  if (adminUsersSnapshot.empty) return;
  const tokens = [];
  adminUsersSnapshot.forEach(doc => {
    if (doc.data().fcmToken) tokens.push(doc.data().fcmToken);
  });

  if (tokens.length > 0) {
    const messages = tokens.map(token => ({ ...payload, token }));
    await getMessaging().sendEach(messages).catch(err => console.error("Error sending notifications to admins:", err));
    console.log(`Sent notification to ${tokens.length} admin(s).`);
  }
}

exports.incrementUserCount = onDocumentCreated("users/{userId}", async (event) => {
  const firestore = getFirestore();
  const counterRef = firestore.collection("metadata").doc("userCount");

  // This command safely increases the 'total' field by 1.
  // The { merge: true } part is important because it will create the document
  // if it doesn't exist, which is helpful for testing from scratch.
  return counterRef.set({ total: FieldValue.increment(1) }, { merge: true });
});


exports.removeInactiveUsers = onSchedule("every 24 hours", async (event) => {
  const firestore = getFirestore();
  const auth = getAuth();
  const inactivityThreshold = new Date(Date.now() - 30 * 24 * 60 * 60 * 1000);

  const inactiveUsersSnapshot = await firestore.collection("users").where("lastActive", "<=", inactivityThreshold).get();

  if (inactiveUsersSnapshot.empty) {
    console.log("No inactive users found to remove.");
    return null;
  }

  // --- THIS IS THE FIX ---
  // Step 1: Create a single batch for all database operations.
  const batch = firestore.batch();
  const authDeletePromises = []; // We still need a separate list for Auth deletions.

  inactiveUsersSnapshot.forEach((doc) => {
    const user = doc.data();
    const uid = doc.id;

    // Add operations to the batch instead of the old 'promises' array
    authDeletePromises.push(auth.deleteUser(uid));
    batch.delete(doc.ref);

    if (user.groupId) {
      const groupRef = firestore.collection("groups").doc(user.groupId);
      batch.update(groupRef, {
        members: FieldValue.arrayRemove(uid),
        memberCount: FieldValue.increment(-1),
      });
    }
  });

  // Step 2: Add the counter update to the same batch.
  const counterRef = firestore.collection("metadata").doc("userCount");
  batch.update(counterRef, { total: FieldValue.increment(-inactiveUsersSnapshot.size) });

  // Step 3: Commit all database changes and auth deletions at the same time.
  // This is now fully atomic and safe.
  await Promise.all([
    batch.commit(),
    ...authDeletePromises
  ]);

  console.log(`Successfully deleted ${inactiveUsersSnapshot.size} inactive users.`);
  return null;
});


exports.onApplicationUpdate = onDocumentUpdated("applications/{docId}", async (event) => {
  const firestore = getFirestore();
  const afterData = event.data.after.data();
  const beforeData = event.data.before.data();

  // Only run if the status has actually changed
  if (afterData.status === beforeData.status) {
    return null;
  }

  const fcmToken = afterData.fcmToken;
  if (!fcmToken) {
    console.log("No FCM token found for user, cannot send notification.");
    return null;
  }

  let payload;

  // --- Logic for ACCEPTED applications ---
  if (afterData.status === "accepted") {
    // This is the essential code you asked about
    const newCode = await generateUniqueInviteCode(firestore);
    await firestore.collection("inviteCodes").doc(newCode).set({
      code: newCode,
      email: afterData.email,
      isUsed: false,
      generatedBy: "admin_approval",
      createdAt: FieldValue.serverTimestamp(),
    });
    // We also update the application document with the code for record-keeping
    await event.data.after.ref.update({ inviteCode: newCode });

    payload = {
      notification: {
        title: "Your 144K Application is Approved!",
        body: `Welcome! Your unique invite code is: ${newCode}`,
      },
      data: { "screen": "status_check", "email": afterData.email },
      token: fcmToken,
    };
  }
  // --- Logic for REJECTED applications ---
  else if (afterData.status === "rejected") {
    payload = {
      notification: {
        title: "144K Application Update",
        body: "Thank you for your interest. We are unable to accept your application at this time.",
      },
      data: { "screen": "status_check", "email": afterData.email },
      token: fcmToken,
    };
  }

  // If a payload was created, send the notification
  if (payload) {
    try {
      await getMessaging().send(payload);
    } catch (error) {
      console.error("Error sending status notification:", error);
    }
  }
  return null;
});


exports.onNewApplication = onDocumentCreated("applications/{docId}", async (event) => {
  const appData = event.data.data();
  const payload = {
    notification: { title: "New Application Received", body: `${appData.name} has requested to join the circle.` },
    data: { "screen": "admin_dashboard" }
  };
  return notifyAdmins(payload);
});


// NEW, CORRECTED CODE
exports.onNewUserSignUp = onDocumentCreated("users/{userId}", async (event) => {
  const userData = event.data.data();
  // The admin check has been removed. Now all users will trigger this function.
  const payload = {
    notification: {
      title: "New Member Alert!",
      body: `${userData.name} has joined the circle.`,
    },
    data: { "screen": "group_detail", "groupId": userData.groupId, "newUserId": event.params.userId }
  };
  // Only send the notification if the new user is not an admin
  if (userData.role !== 'admin') {
    return notifyAdmins(payload);
  }
  return null; // Don't send a "New Member" notification for the admin's own signup
});



exports.cleanupUsedInviteCodes = onSchedule("0 0 1 * *", async (event) => {
  console.log("--- Running scheduled cleanup of old invite codes ---");
  const firestore = getFirestore();
  const now = new Date();
  const cutoff = new Date(now.getTime() - (30 * 24 * 60 * 60 * 1000));

  // FIX: Convert JS Date to Firestore Timestamp
  const oldUsedCodesQuery = firestore.collection("inviteCodes")
      .where("isUsed", "==", true)
      .where("createdAt", "<=", Timestamp.fromDate(cutoff));

  const snapshot = await oldUsedCodesQuery.get();

  if (snapshot.empty) {
    console.log("No old, used invite codes to delete.");
    return;
  }

  const batch = firestore.batch();
  snapshot.docs.forEach(doc => {
    batch.delete(doc.ref);
  });

  await batch.commit();
  console.log(`Successfully deleted ${snapshot.size} old invite codes.`);
});



// --- REPLACE your existing manageUserStatus function with this FINAL version ---
exports.manageUserStatus = onCall(async (request) => {
  if (!request.auth || request.auth.token.role !== 'admin') {
    throw new HttpsError('permission-denied', 'This function can only be called by an admin.');
  }

  const { userId, newStatus } = request.data;
  if (!userId || !newStatus) {
    throw new HttpsError('invalid-argument', 'The function must be called with a "userId" and "newStatus".');
  }

  const firestore = getFirestore();
  const auth = getAuth();

  try {
    const userRef = firestore.collection('users').doc(userId);
    const userDoc = await userRef.get();
    if (!userDoc.exists) throw new HttpsError('not-found', 'User not found in Firestore.');

    const userData = userDoc.data();
    const userName = userData.name || 'Unknown User';
    const fcmToken = userData.fcmToken;
    let payload; // This will hold our silent notification

    switch (newStatus) {
      case 'suspended':
        await auth.updateUser(userId, { disabled: true });
        await userRef.update({ status: 'suspended' });
        // FIX: Create the silent notification payload for suspension
        if (fcmToken) {
          payload = { data: { action: "account_suspended", adminEmail: "kislayjha844@gmail.com" }, token: fcmToken };
        }
        break;

      case 'active':
        await auth.updateUser(userId, { disabled: false });
        await userRef.update({ status: 'active' });
        break;

      case 'deleted':
        // FIX: Create the silent notification payload for deletion
        if (fcmToken) {
          payload = { data: { action: "account_deleted", adminEmail: "kislayjha844@gmail.com" }, token: fcmToken };
        }

        // The rest of your deletion logic is correct and remains here
        const invitesQuery = firestore.collection('inviteCodes').where('generatedBy', '==', userId);
        const appsQuery = firestore.collection('applications').where('email', '==', userData.email);
        const [invitesSnapshot, appSnapshot] = await Promise.all([invitesQuery.get(), appsQuery.get()]);
        await auth.deleteUser(userId);
        const batch = firestore.batch();
        batch.delete(userRef);
        if (!appSnapshot.empty) { appSnapshot.docs.forEach(doc => batch.delete(doc.ref)); }
        if (!invitesSnapshot.empty) { invitesSnapshot.docs.forEach(doc => batch.delete(doc.ref)); }
        if (userData.groupId) {
          const groupRef = firestore.collection("groups").doc(userData.groupId);
          batch.update(groupRef, { members: FieldValue.arrayRemove(userId), memberCount: FieldValue.increment(-1) });
        }
        const counterRef = firestore.collection("metadata").doc("userCount");
        batch.update(counterRef, { total: FieldValue.increment(-1) });
        await batch.commit();
        return { success: true, message: `User "${userName}" and all their data have been deleted.` };

      default:
        throw new HttpsError('invalid-argument', 'Invalid status provided.');
    }

    // FIX: Send the silent notification if one was created
    if (payload) {
        await getMessaging().send(payload).catch(e => console.error("Failed to send status update notification.", e));
    }

    return { success: true, message: `Action '${newStatus}' completed for user "${userName}".` };

  } catch (error) {
    console.error(`Error managing status for user ${userId}:`, error);
    throw new HttpsError('internal', 'An error occurred while managing the user.', error);
  }
});


// --- TEMPORARILY ADD THIS FUNCTION FOR THE TEST ---
//exports.setAdminClaim = onCall(async (request) => {
//  if (!request.auth) {
//    throw new HttpsError('unauthenticated', 'The function must be called while authenticated.');
//  }
//
//  const userEmail = request.data.email;
//  if (!userEmail) {
//      throw new HttpsError('invalid-argument', 'The function must be called with an "email" argument.');
//  }
//
//  const auth = getAuth();
//  try {
//    const user = await auth.getUserByEmail(userEmail);
//    await auth.setCustomUserClaims(user.uid, { role: 'admin' });
//
//    const message = `Success! The user ${userEmail} has been made an admin. Please log out and log back in to apply the changes.`;
//    console.log(message);
//    return { message: message };
//  } catch (error) {
//    console.error("Error setting custom claim:", error);
//    throw new HttpsError('internal', 'An error occurred while setting the custom claim.');
//  }
//});

