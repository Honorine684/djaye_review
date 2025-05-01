import * as admin from 'firebase-admin';
import { onSchedule } from 'firebase-functions/v2/scheduler';
import { setGlobalOptions } from 'firebase-functions/v2';

admin.initializeApp();

setGlobalOptions({ 
  region: 'europe-west1',
  maxInstances: 10
});

interface NotificationData {
  title: string;
  body: string;
  data?: Record<string, string>;
  type: string;
  targetSegment?: 'recent_visitors' | 'interested_in_category' | 'inactive_users';
  category?: string;
  scheduledTime: admin.firestore.Timestamp;
  sent?: boolean;
}

interface UserData {
  tokens?: string[];
  notificationPreferences?: Record<string, boolean>;
  lastVisitDate?: admin.firestore.Timestamp;
  interests?: string[];
  role: string;
}

export const scheduleNotifications = onSchedule(
  'every 1 hours',
  async (event) => {
    const db = admin.firestore();
    const now = new Date();
    const hour = now.getHours();
    const dayOfWeek = now.getDay(); // 0-6 (Dimanche-Samedi)

    const shouldSendNotifications = checkOptimalSendingTime(now, hour, dayOfWeek);

    if (!shouldSendNotifications) {
      console.log('Envoi de notifications désactivé à cette heure');
      return;
    }

    const scheduledNotifications = await db.collection('scheduledNotifications')
      .where('scheduledTime', '<=', admin.firestore.Timestamp.now())
      .where('sent', '==', false)
      .limit(100)
      .get();

    if (scheduledNotifications.empty) {
      console.log('Aucune notification à envoyer');
      return;
    }

    const batch = db.batch();
    const notificationPromises: Promise<void>[] = [];

    for (const notificationDoc of scheduledNotifications.docs) {
      const notificationData = notificationDoc.data() as NotificationData;
      
      notificationPromises.push(
        processNotification(notificationDoc, notificationData, db, batch, now)
      );
    }

    await Promise.all(notificationPromises);
    await batch.commit();
  });

function checkOptimalSendingTime(now: Date, hour: number, dayOfWeek: number): boolean {
  // Ne pas envoyer la nuit (22h-7h)
  if (hour < 7 || hour > 22) return false;

  // Dimanche: horaires réduits (10h-18h)
  if (dayOfWeek === 0 && (hour < 10 || hour > 18)) return false;

  // Vérifier les pics d'activité (ex: pause déjeuner 12h-14h)
  const isPeakTime = hour === 12 || hour === 19;
  return isPeakTime || Math.random() > 0.7; // 30% de chance en dehors des pics
}

// Traite une notification individuelle
async function processNotification(
  notificationDoc: admin.firestore.QueryDocumentSnapshot,
  notificationData: NotificationData,
  db: admin.firestore.Firestore,
  batch: admin.firestore.WriteBatch,
  now: Date
): Promise<void> {
  try {
    // 1. Récupération des utilisateurs ciblés
    const userQuery = buildUserQuery(db, notificationData, now);
    const targetUsers = await userQuery.get();

    if (targetUsers.empty) {
      console.log(`Aucun utilisateur cible pour la notification ${notificationDoc.id}`);
      return;
    }

    // 2. Filtrage des tokens selon les préférences
    const validTokens = filterUserTokens(targetUsers, notificationData.type);

    if (validTokens.length === 0) {
      console.log(`Aucun token valide pour la notification ${notificationDoc.id}`);
      return;
    }

    // 3. Envoi par lots de 500 (limite FCM)
    await sendNotificationsInBatches(validTokens, notificationData);

    // 4. Marquer comme envoyée
    batch.update(notificationDoc.ref, {
      sent: true,
      sentAt: admin.firestore.Timestamp.now(),
      recipientsCount: validTokens.length
    });

  } catch (error) {
    console.error(`Erreur sur la notification ${notificationDoc.id}:`, error);
    // Marquer comme erreur pour investigation
    batch.update(notificationDoc.ref, {
      error: true,
      errorMessage: error instanceof Error ? error.message : String(error)
    });
  }
}

// Construit la requête utilisateur selon le segment
function buildUserQuery(
  db: admin.firestore.Firestore,
  notificationData: NotificationData,
  now: Date
): admin.firestore.Query {
  let query = db.collection('users')
    .where('role', '==', 'client')

  if (notificationData.targetSegment) {
    switch (notificationData.targetSegment) {
      case 'recent_visitors':
        query = query.where('lastVisitDate', '>=', 
          admin.firestore.Timestamp.fromDate(new Date(now.getTime() - 7 * 24 * 60 * 60 * 1000)));
        break;

      case 'interested_in_category':
        if (notificationData.category) {
          query = query.where('interests', 'array-contains', notificationData.category);
        }
        break;

      case 'inactive_users':
        query = query.where('lastVisitDate', '<', 
          admin.firestore.Timestamp.fromDate(new Date(now.getTime() - 30 * 24 * 60 * 60 * 1000)));
        break;
    }
  }

  return query.limit(1000); // Limite pour éviter les timeouts
}

// Filtre les tokens selon les préférences
function filterUserTokens(
  users: admin.firestore.QuerySnapshot,
  notificationType: string
): string[] {
  const validTokens: string[] = [];

  users.forEach(user => {
    const userData = user.data() as UserData;
    
    if (userData.tokens && userData.tokens.length > 0) {
      // Vérifier les préférences utilisateur
      const userPrefs = userData.notificationPreferences || {};
      
      // Envoyer seulement si :
      // 1. Les notifications globales sont activées ET
      // 2. Le type de notification n'est pas désactivé explicitement
      if (userPrefs.enabled !== false && userPrefs[notificationType] !== false) {
        validTokens.push(...userData.tokens);
      }
    }
  });

  return validTokens;
}

// Envoie les notifications par lots
async function sendNotificationsInBatches(
  tokens: string[],
  notificationData: NotificationData
): Promise<void> {
  const batchSize = 500; // Limite FCM
  const messaging = admin.messaging();

  for (let i = 0; i < tokens.length; i += batchSize) {
    const batchTokens = tokens.slice(i, i + batchSize);
    
    const message: admin.messaging.MulticastMessage = {
      notification: {
        title: notificationData.title,
        body: notificationData.body,
      },
      data: {
        ...notificationData.data,
        sentAt: admin.firestore.Timestamp.now().toMillis().toString(),
        type: notificationData.type
      },
      tokens: batchTokens,
      apns: {
        headers: {
          'apns-priority': '5' // Priorité basse pour les notifications non urgentes
        }
      },
      android: {
        priority: 'normal'
      }
    };

    try {
      const response = await messaging.sendMulticast(message);
      console.log(`Lot ${i/batchSize + 1} envoyé : ${response.successCount} succès, ${response.failureCount} échecs`);
      
      if (response.failureCount > 0) {
        response.responses.forEach((resp, idx) => {
          if (!resp.success) {
            console.error(`Erreur pour le token ${batchTokens[idx]}:`, resp.error);
          }
        });
      }
    } catch (error) {
      console.error('Erreur lors de l\'envoi du lot:', error);
    }
  }
  
}