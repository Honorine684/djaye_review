import * as functions from "firebase-functions";
import * as admin from "firebase-admin";
import nodemailer from "nodemailer";

admin.initializeApp();

interface EmailConfig {
  host: string;
  port: number;
  secure: boolean;
  auth: {
    user: string;
    pass: string;
  };
}

interface SendTicketEmailData {
  email: string;
  eventName: string;
  ticketType?: string;
  customerName?: string;
  eventDate: string;
  eventLocation?: string;
  reservationId: string;
  ticketId: string;
  pdfUrl: string;
}

let transporterConfig: EmailConfig;

if (functions.config().email && functions.config().email.host) {
  transporterConfig = {
    host: functions.config().email.host,
    port: functions.config().email?.port ?
      parseInt(functions.config().email.port) :
      587,
    secure: String(functions.config().email.secure) === "true",
    auth: {
      user: functions.config().email.user,
      pass: functions.config().email.password,
    },
  };
} else {
  transporterConfig = {
    host: "smtp.gmail.com",
    port: 587,
    secure: false,
    auth: {
      user: process.env.EMAIL_USER || "your-test-email@gmail.com",
      pass: process.env.EMAIL_PASS || "your-test-password",
    },
  };
}

const transporter = nodemailer.createTransport(transporterConfig);
process.env.APP_EMAIL =
  functions.config().email?.sender || "Votre App <noreply@votreapp.com>";

export const sendTicketEmail = functions.https.onCall(
  async (request: functions.https.CallableRequest<SendTicketEmailData>) => {
    const data = request.data;
    try {
      if (!request.auth) {
        throw new functions.https.HttpsError(
          "unauthenticated",
          "Vous devez être connecté pour envoyer un email."
        );
      }

      const {
        email,
        eventName,
        ticketType = "Standard",
        customerName = "Client",
        eventDate,
        eventLocation = "Lieu non spécifié",
        reservationId,
        ticketId,
        pdfUrl,
      } = data;

      if (
        !email ||
        !eventName ||
        !pdfUrl ||
        !eventDate ||
        !reservationId ||
        !ticketId
      ) {
        throw new functions.https.HttpsError(
          "invalid-argument",
          "Données manquantes pour l'envoi de l'email."
        );
      }

      const eventDateTime = new Date(eventDate);
      const formattedDate = eventDateTime.toLocaleString("fr-FR", {
        day: "2-digit",
        month: "2-digit",
        year: "numeric",
        hour: "2-digit",
        minute: "2-digit",
      });

      const mailOptions = {
        from:
          process.env.APP_EMAIL ||
          "\"Votre Application \" <contact@votreapp.com>",
        to: email,
        subject: `Votre billet pour ${eventName}`,
        html: `
          <div style="font-family: Arial, sans-serif; max-width: 600px; 
          margin: 0 auto; padding: 20px; border: 1px solid #e0e0e0; 
          border-radius: 5px;">
            <h1 style="color: #4a4a4a; text-align: center;">
              Votre billet est prêt !
            </h1>
            <p>Bonjour ${customerName},</p>
            <p>
              Votre réservation pour l'événement <strong>${eventName}</strong> 
              a été confirmée.
            </p>
            <div style="background-color: #f8f8f8; padding: 15px; 
            border-radius: 5px; margin: 15px 0;">
              <p><strong>Détails de votre billet :</strong></p>
              <p>Événement : ${eventName}</p>
              <p>Type de billet : ${ticketType}</p>
              <p>Date et heure : ${formattedDate}</p>
              <p>Lieu : ${eventLocation}</p>
              <p>ID du billet : ${ticketId}</p>
            </div>
            <p>
              Vous trouverez votre billet en pièce jointe de cet email. 
              Veuillez le présenter (imprimé ou sur votre téléphone) 
              à l'entrée de l'événement.
            </p>
            <p style="margin-top: 30px; text-align: center; color: #888;">
              Merci d'utiliser notre service !
            </p>
          </div>
        `,
        attachments: [
          {
            filename: `Billet-${ticketId}.pdf`,
            path: pdfUrl,
            contentType: "application/pdf",
          },
        ],
      };

      const info = await transporter.sendMail(mailOptions);

      await admin.firestore().collection("emails").add({
        reservationId: reservationId,
        email: email,
        sent: true,
        sentAt: admin.firestore.FieldValue.serverTimestamp(),
        messageId: info.messageId,
      });

      return {
        success: true,
        messageId: info.messageId,
        message: `Email envoyé avec succès à ${email}`,
      };
    } catch (error) {
      console.error("Erreur lors de l'envoi de l'email:", error);
      throw new functions.https.HttpsError(
        "internal",
        error instanceof Error ?
          error.message :
          "Une erreur inconnue est survenue"
      );
    }
  }
);
