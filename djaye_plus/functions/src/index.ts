import {onSchedule} from "firebase-functions/v2/scheduler";
import {onRequest, onCall} from "firebase-functions/v2/https";
import {onDocumentCreated} from "firebase-functions/v2/firestore";
import * as admin from "firebase-admin";

admin.initializeApp();
const db = admin.firestore();

/**
 * Vérifie les périodes gratuites et envoie des notifications progressives
 * Exécuté tous les jours à 9h (heure locale)
 */
export const checkFreePeriodEnd = onSchedule({
  schedule: "0 9 * * *",
  timeZone: "Africa/Porto-Novo",
  memory: "1GiB",
  timeoutSeconds: 540,
}, async () => {
  try {
    const now = admin.firestore.Timestamp.now();
    const today = new Date(now.toDate());

    // Calcul de la date d'il y a cinq mois (non utilisée dans le code actuel)
    // const fiveMonthsAgo = new Date(today);
    // fiveMonthsAgo.setMonth(fiveMonthsAgo.getMonth() - 5);

    const placesQuery = db.collection("lieux")
      .where("periodeGratuiteFinie", "==", false);

    const places = await placesQuery.get();
    const batch = db.batch();

    const config = await db.collection("settings")
      .doc("notifications_config").get();
    const partnerAppId = config.data()?.partnerAppId;

    let processedCount = 0;
    let notificationsSent = 0;
    let batchOperations = 0;

    for (const placeDoc of places.docs) {
      const place = placeDoc.data();
      const placeId = placeDoc.id;

      const activationDate = place.dateActivation?.toDate() ||
                           place.createdAt?.toDate();
      if (!activationDate) continue;

      const endDate = new Date(activationDate);
      endDate.setMonth(endDate.getMonth() + 5);

      const daysUntilEnd = Math.ceil((endDate.getTime() - today.getTime()) /
                                  (1000 * 60 * 60 * 24));

      const lastNotifDate = place.derniereNotif?.toDate();
      const canSendNotif = !lastNotifDate ||
        (today.getTime() - lastNotifDate.getTime()) > (23 * 60 * 60 * 1000);

      console.log(`Lieu ${place.nom}: ${daysUntilEnd} jours restants`);

      if (daysUntilEnd > 0 && canSendNotif) {
        let shouldNotify = false;
        let notifType = "";
        let title = "";
        let body = "";

        if (daysUntilEnd === 30) {
          shouldNotify = true;
          notifType = "trial_reminder_30d";
          title = "🎯 Un mois gratuit restant !";
          body = `Votre lieu "${place.nom}" performe bien ! ` +
                 "Plus que 30 jours d'essai gratuit.";
        } else if (daysUntilEnd === 15) {
          shouldNotify = true;
          notifType = "trial_reminder_15d";
          title = "⏰ Plus que 15 jours gratuits";
          body = `Votre lieu "${place.nom}" arrive bientôt en fin de ` +
                 "période d'essai. Préparez votre abonnement !";
        } else if (daysUntilEnd === 7) {
          shouldNotify = true;
          notifType = "trial_reminder_7d";
          title = "🚨 Dernière semaine gratuite";
          body = `Plus que 7 jours gratuits pour "${place.nom}". ` +
                 "Continuez à profiter de nos services !";
        } else if (daysUntilEnd === 3) {
          shouldNotify = true;
          notifType = "trial_urgent_3d";
          title = "⚡ 3 jours restants !";
          body = `Période d'essai de "${place.nom}" expire dans 3 jours. ` +
                 "Souscrivez maintenant !";
        } else if (daysUntilEnd === 1) {
          shouldNotify = true;
          notifType = "trial_urgent_1d";
          title = "🔥 Dernier jour gratuit !";
          body = `Dernière chance pour "${place.nom}" ! ` +
                 "Période gratuite expire demain.";
        }

        if (shouldNotify) {
          await sendPartnerNotification({
            partnerId: place.proprietaireId,
            placeId: placeId,
            placeName: place.nom,
            title: title,
            body: body,
            type: notifType,
            daysRemaining: daysUntilEnd,
            appId: partnerAppId,
          });

          batch.update(placeDoc.ref, {
            derniereNotif: admin.firestore.FieldValue.serverTimestamp(),
            statut: `trial_${daysUntilEnd}d_notified`,
          });

          batchOperations++;
          notificationsSent++;
        }
      } else if (daysUntilEnd <= 0 && !place.periodeGratuiteFinie) {
        const nextDueDate = new Date(endDate);
        nextDueDate.setDate(nextDueDate.getDate() + 30);

        batch.update(placeDoc.ref, {
          periodeGratuiteFinie: true,
          dateFinPeriodeGratuite: admin.firestore.Timestamp.fromDate(endDate),
          prochaineEcheance: admin.firestore.Timestamp.fromDate(nextDueDate),
          statut: "trial_expired",
          derniereNotif: admin.firestore.FieldValue.serverTimestamp(),
        });

        batchOperations++;

        await sendPartnerNotification({
          partnerId: place.proprietaireId,
          placeId: placeId,
          placeName: place.nom,
          title: "💳 Période gratuite terminée",
          body: `Votre lieu "${place.nom}" nécessite maintenant un ` +
                "abonnement pour rester actif.",
          type: "trial_expired",
          daysRemaining: 0,
          appId: partnerAppId,
        });

        notificationsSent++;
      } else if (place.periodeGratuiteFinie && place.prochaineEcheance) {
        const gracePeriodEnd = place.prochaineEcheance.toDate();
        const daysUntilSuspension = Math.ceil((gracePeriodEnd.getTime() -
                                            today.getTime()) /
                                            (1000 * 60 * 60 * 24));

        if (canSendNotif && daysUntilSuspension > 0) {
          let shouldNotifyGrace = false;
          let graceTitle = "";
          let graceBody = "";
          let graceType = "";

          if (daysUntilSuspension === 15) {
            shouldNotifyGrace = true;
            graceType = "grace_reminder_15d";
            graceTitle = "⚠️ Suspension dans 15 jours";
            graceBody = `Votre lieu "${place.nom}" sera suspendu ` +
                   "dans 15 jours sans abonnement.";
          } else if (daysUntilSuspension === 7) {
            shouldNotifyGrace = true;
            graceType = "grace_urgent_7d";
            graceTitle = "🚨 Suspension dans 1 semaine";
            graceBody = `Urgent ! Votre lieu "${place.nom}" sera ` +
                   "suspendu dans 7 jours.";
          } else if (daysUntilSuspension === 3) {
            shouldNotifyGrace = true;
            graceType = "grace_critical_3d";
            graceTitle = "🔴 Suspension imminente !";
            graceBody = `Critique ! "${place.nom}" sera suspendu ` +
                   "dans 3 jours. Agissez maintenant !";
          }

          if (shouldNotifyGrace) {
            await sendPartnerNotification({
              partnerId: place.proprietaireId,
              placeId: placeId,
              placeName: place.nom,
              title: graceTitle,
              body: graceBody,
              type: graceType,
              daysRemaining: daysUntilSuspension,
              appId: partnerAppId,
            });

            batch.update(placeDoc.ref, {
              derniereNotif: admin.firestore.FieldValue.serverTimestamp(),
              statut: `grace_${daysUntilSuspension}d_notified`,
            });

            batchOperations++;
            notificationsSent++;
          }
        } else if (daysUntilSuspension <= 0 && place.statut !== "suspended") {
          batch.update(placeDoc.ref, {
            statut: "suspended",
            dateSuspension: admin.firestore.FieldValue.serverTimestamp(),
            visibilite: false,
          });

          batchOperations++;

          await sendPartnerNotification({
            partnerId: place.proprietaireId,
            placeId: placeId,
            placeName: place.nom,
            title: "⛔ Lieu suspendu",
            body: `Votre lieu "${place.nom}" a été suspendu. ` +
                  "Souscrivez un abonnement pour le réactiver.",
            type: "place_suspended",
            daysRemaining: 0,
            appId: partnerAppId,
          });

          notificationsSent++;
        }
      }

      processedCount++;
    }

    if (batchOperations > 0) {
      await batch.commit();
    }

    console.log("✅ Traitement terminé:");
    console.log(`   - ${processedCount} lieux analysés`);
    console.log(`   - ${notificationsSent} notifications envoyées`);
    console.log(`   - ${batchOperations} opérations batch exécutées`);

    await db.collection("system_logs").add({
      type: "free_period_check",
      processedPlaces: processedCount,
      notificationsSent: notificationsSent,
      batchOperations: batchOperations,
      executedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  } catch (error) {
    console.error("❌ Erreur dans checkFreePeriodEnd:", error);

    await db.collection("system_logs").add({
      type: "free_period_check_error",
      error: error instanceof Error ? error.message : String(error),
      stack: error instanceof Error ? error.stack : undefined,
      executedAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    throw error;
  }
});

/**
 * Interface pour les données de notification à envoyer
 */
interface PartnerNotificationData {
  partnerId: string;
  placeId: string;
  placeName: string;
  title: string;
  body: string;
  type: string;
  daysRemaining: number;
  appId?: string;
}

/**
 * Fonction améliorée pour envoyer les notifications aux partenaires
 * @param {PartnerNotificationData} data - Les données de la notification.
 * @return {Promise<void>} - Une promesse qui se résout lorsque la notification est envoyée.
 */
async function sendPartnerNotification(data: PartnerNotificationData) {
  try {
    const notifRef = await db.collection("notifications").add({
      userId: data.partnerId,
      placeId: data.placeId,
      placeName: data.placeName,
      title: data.title,
      body: data.body,
      type: data.type,
      daysRemaining: data.daysRemaining,
      read: false,
      priority: data.daysRemaining <= 3 ? "high" : "normal",
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    const userDoc = await db.collection("users").doc(data.partnerId).get();

    if (!userDoc.exists) {
      console.warn(`⚠️ Partenaire ${data.partnerId} introuvable`);
      await savePendingNotification(data, notifRef.id);
      return;
    }

    const userData = userDoc.data();

    if (userData?.role !== "partenaire") {
      console.warn(`⚠️ Utilisateur ${data.partnerId} n'est pas un partenaire ` +
                   `(rôle: ${userData?.role})`);
      return;
    }

    const fcmToken = userData?.fcmToken;

    if (!fcmToken) {
      console.log(`📱 Pas de token FCM pour ${data.partnerId}`);
      await savePendingNotification(data, notifRef.id);
      return;
    }

    const customData = getCustomNotificationData(data.type, data.daysRemaining);

    const result = await admin.messaging().send({
      token: fcmToken,
      notification: {
        title: data.title,
        body: data.body,
      },
      data: {
        type: data.type,
        placeId: data.placeId,
        placeName: data.placeName,
        daysRemaining: data.daysRemaining.toString(),
        notificationId: notifRef.id,
        click_action: "FLUTTER_NOTIFICATION_CLICK",
        route: "/partner/places",
        ...customData,
      },
      android: {
        priority: "high",
        notification: {
          channelId: data.daysRemaining <= 3 ? "urgent_channel" :
            "default_channel",
          icon: "@mipmap/logo",
          color: data.daysRemaining <= 3 ? "#FF5722" : "#2196F3",
          sound: data.daysRemaining <= 3 ? "urgent_sound" : "default",
        },
      },
      apns: {
        headers: {
          "apns-priority": "10",
        },
        payload: {
          aps: {
            sound: data.daysRemaining <= 3 ? "urgent.wav" : "default",
            badge: 1,
          },
        },
      },
    });

    await notifRef.update({
      sent: true,
      sentAt: admin.firestore.FieldValue.serverTimestamp(),
      fcmMessageId: result,
    });

    const userName = userData?.nom || userData?.email || data.partnerId;
    console.log(`✅ Notification envoyée à ${userName} pour ` +
                `"${data.placeName}"`);

    console.log(`   Message ID: ${result}`);
  } catch (error) {
    console.error("❌ Erreur sendPartnerNotification:", error);

    try {
      await savePendingNotification(data, "");
      console.log("📝 Notification stockée comme en attente");
    } catch (storageError) {
      console.error("❌ Impossible de stocker la notification en attente: " +
        String(storageError));
    }

    throw error;
  }
}

/**
 * Sauvegarde une notification en attente
 * @param {PartnerNotificationData} data - Les données de la notification.
 * @param {string} notificationId - L'ID de la notification.
 * @return {Promise<void>} - Une promesse qui se résout lorsque la notification est sauvegardée.
 */
async function savePendingNotification(
  data: PartnerNotificationData,
  notificationId: string,
) {
  await db.collection("pendingNotifications").add({
    userId: data.partnerId,
    placeId: data.placeId,
    placeName: data.placeName,
    title: data.title,
    body: data.body,
    type: data.type,
    daysRemaining: data.daysRemaining,
    notificationId: notificationId,
    payload: {
      type: data.type,
      placeId: data.placeId,
      route: "/partner/places",
    },
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
    sent: false,
  });
}

/**
 * Données personnalisées selon le type de notification
 * @param {string} type - Le type de notification.
 * @param {number} daysRemaining - Le nombre de jours restants.
 * @return {Record<string, string>} - Un objet de données personnalisées.
 */
function getCustomNotificationData(
  type: string,
  daysRemaining: number,
): Record<string, string> {
  const baseData = {
    action: "open_places",
    urgency: daysRemaining <= 3 ? "high" : daysRemaining <= 7 ? "medium" : "low",
  };

  switch (type) {
  case "trial_reminder_30d":
  case "trial_reminder_15d":
  case "trial_reminder_7d":
    return {...baseData, action: "view_subscription_plans"};

  case "trial_urgent_3d":
  case "trial_urgent_1d":
    return {...baseData, action: "subscribe_now", urgency: "critical"};

  case "trial_expired":
    return {...baseData, action: "subscribe_required", urgency: "critical"};

  case "grace_reminder_15d":
  case "grace_urgent_7d":
  case "grace_critical_3d":
    return {...baseData, action: "prevent_suspension", urgency: "critical"};

  case "place_suspended":
    return {...baseData, action: "reactivate_place", urgency: "critical"};

  default:
    return baseData;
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
    if (!request.auth) {
      throw new Error("Unauthenticated");
    }

    const userId = request.auth.uid;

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
    // Corrected line 273 (previously 273:1 error This line has a length of 92. Maximum allowed is 80 max-len)
    console.log("Cleaned up " + oldNotifications.size +
      " old pending notifications");
  } catch (error) {
    // Corrected line 544 (previously 544:1 error This line has a length of 110. Maximum allowed is 80 max-len)
    console.error("❌ Erreur dans cleanupPendingNotifications:", error);
    throw error;
  }
});
