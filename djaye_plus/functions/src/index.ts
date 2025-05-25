import {onSchedule} from "firebase-functions/v2/scheduler";
import {onRequest, onCall} from "firebase-functions/v2/https";
import {onDocumentCreated} from "firebase-functions/v2/firestore";
import * as admin from "firebase-admin";

admin.initializeApp();
const db = admin.firestore();

/**
 * Checks for places where free period is ending and sends notifications
 */
export const checkFreePeriodEnd = onSchedule({
  schedule: "every 24 hours",
  timeZone: "Africa/Porto-Novo",
  memory: "1GiB",
  timeoutSeconds: 540,
}, async () => {
  try {
    const now = admin.firestore.Timestamp.now();
    const fiveMonthsAgo = new Date(now.toDate());
    fiveMonthsAgo.setMonth(fiveMonthsAgo.getMonth() - 5);

    // 1. Get ending soon places
    const placesQuery = db.collection("lieux")
      .where("createdAt", "<=",
        admin.firestore.Timestamp.fromDate(fiveMonthsAgo))
      .where("periodeGratuiteFinie", "==", false);

    const places = await placesQuery.get();

    // 2. Process each place
    const batch = db.batch();
    const config = await db.collection("settings")
      .doc("notifications_config").get();
    const partnerAppId = config.data()?.partnerAppId;

    for (const placeDoc of places.docs) {
      const place = placeDoc.data();
      const activationDate = place.dateActivation.toDate();
      const endDate = new Date(activationDate);
      endDate.setMonth(endDate.getMonth() + 5);

      // 15 days before end
      const warningDate = new Date(endDate);
      warningDate.setDate(warningDate.getDate() - 15);

      // Today
      const today = new Date();

      if (today >= warningDate && today < endDate) {
        await sendPartnerNotification({
          partnerId: place.proprietaireId,
          title: "Fin de période gratuite",
          body: `Votre lieu "${place.nom}" nécessitera un paiement bientôt`,
          type: "payment_reminder",
          appId: partnerAppId,
        });
      }

      if (today >= endDate) {
        batch.update(placeDoc.ref, {
          periodeGratuiteFinie: true,
          prochaineEcheance: admin.firestore.Timestamp.fromDate(
            new Date(endDate.getTime() + 30 * 24 * 60 * 60 * 1000)
          ),
          derniereNotif: admin.firestore.FieldValue.serverTimestamp(),
        });
      }
    }

    await batch.commit();
    console.log(`Processed ${places.docs.length} places`);
  } catch (error) {
    console.error("Error in checkFreePeriodEnd:", error);
    throw error;
  }
});

/**
 * Sends notification to partner
 * @param {object} data - Notification data
 */
async function sendPartnerNotification(data: {
  partnerId: string;
  title: string;
  body: string;
  type: string;
  appId?: string;
}) {
  try {
    // 1. Save to Firestore (compatible avec votre structure)
    const notifRef = await db.collection("notifications").add({
      userId: data.partnerId,
      title: data.title,
      body: data.body,
      type: data.type,
      read: false,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    // 2. Get user (partner) from users collection
    const userDoc = await db.collection("users").doc(data.partnerId).get();

    if (!userDoc.exists) {
      console.warn(`User ${data.partnerId} not found`);
      await db.collection("pendingNotifications").add({
        userId: data.partnerId,
        title: data.title,
        body: data.body,
        payload: {type: data.type, notificationId: notifRef.id},
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
        sent: false,
      });
      return;
    }

    const userData = userDoc.data();

    if (userData?.role !== "partenaire") {
      console.warn(`User ${data.partnerId} is not a partner ` +
        `(role: ${userData?.role})`);
      return;
    }

    const fcmToken = userData?.fcmToken;

    if (!fcmToken) {
      console.log(`No FCM token found for partner ${data.partnerId}`);
      await db.collection("pendingNotifications").add({
        userId: data.partnerId,
        title: data.title,
        body: data.body,
        payload: {type: data.type, notificationId: notifRef.id},
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
        sent: false,
      });
      return;
    }

    const result = await admin.messaging().send({
      token: fcmToken,
      notification: {
        title: data.title,
        body: data.body,
      },
      data: {
        type: data.type,
        notificationId: notifRef.id,
        click_action: "FLUTTER_NOTIFICATION_CLICK",
      },
      android: {
        priority: "high",
        notification: {
          channelId: "high_importance_channel",
          icon: "@mipmap/logo",
        },
      },
      apns: {
        headers: {
          "apns-priority": "10",
        },
        payload: {
          aps: {
            sound: "default",
          },
        },
      },
    });

    const userName = userData?.nom || userData?.email || data.partnerId;
    console.log(`Notification sent successfully to partner ${userName}`);
    console.log(`Message ID: ${result}`);
  } catch (error) {
    console.error("Error in sendPartnerNotification:", error);

    // En cas d'erreur, stocker comme notification en attente
    try {
      await db.collection("pendingNotifications").add({
        userId: data.partnerId,
        title: data.title,
        body: data.body,
        payload: {type: data.type},
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
        sent: false,
      });
      console.log("Notification stored as pending due to error");
    } catch (storageError) {
      console.error("Failed to store pending notification:", storageError);
    }

    throw error;
  }
}

/**
 * Test endpoint for HTTP requests
 */
export const testEndpoint = onRequest({
  cors: true,
  memory: "512MiB",
}, async (req, res) => {
  try {
    res.json({
      message: "Hello from Firebase Functions v2!",
      timestamp: new Date().toISOString(),
    });
  } catch (error) {
    console.error("Error in testEndpoint:", error);
    res.status(500).json({error: "Internal server error"});
  }
});

/**
 * Triggered when a new place is created
 */
export const onNewPlace = onDocumentCreated({
  document: "lieux/{placeId}",
  memory: "512MiB",
}, async (event) => {
  try {
    const placeData = event.data?.data();
    const placeId = event.params.placeId;

    console.log(`New place created: ${placeId}`, placeData);
  } catch (error) {
    console.error("Error in onNewPlace:", error);
    throw error;
  }
});

/**
 * Gets statistics for partner places
 */
export const getPlaceStats = onCall({
  memory: "512MiB",
}, async (request) => {
  try {
    // Vérification d'authentification
    if (!request.auth) {
      throw new Error("Unauthenticated");
    }

    const userId = request.auth.uid;

    // Vérifier que l'utilisateur est un partenaire
    const userDoc = await db.collection("users").doc(userId).get();
    if (!userDoc.exists || userDoc.data()?.role !== "partenaire") {
      throw new Error("Unauthorized: User is not a partner");
    }

    const placesSnapshot = await db.collection("lieux")
      .where("partenaireId", "==", userId)
      .get();

    return {
      totalPlaces: placesSnapshot.size,
      places: placesSnapshot.docs.map((doc) => ({
        id: doc.id,
        ...doc.data(),
      })),
    };
  } catch (error) {
    console.error("Error in getPlaceStats:", error);
    throw error;
  }
});

/**
 * Cleans up old pending notifications
 */
export const cleanupPendingNotifications = onSchedule({
  schedule: "every 7 days",
  timeZone: "Africa/Porto-Novo",
}, async () => {
  try {
    const oneWeekAgo = new Date();
    oneWeekAgo.setDate(oneWeekAgo.getDate() - 7);

    const oldNotifications = await db.collection("pendingNotifications")
      .where("createdAt", "<=",
        admin.firestore.Timestamp.fromDate(oneWeekAgo))
      .get();

    const batch = db.batch();
    oldNotifications.docs.forEach((doc) => {
      batch.delete(doc.ref);
    });

    await batch.commit();
    console.log(`Cleaned up ${oldNotifications.size} old pending ` +
      "notifications");
  } catch (error) {
    console.error("Error in cleanupPendingNotifications:", error);
    throw error;
  }
});
