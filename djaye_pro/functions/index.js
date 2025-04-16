
// Create and deploy your first functions
// https://firebase.google.com/docs/functions/get-started

// exports.helloWorld = onRequest((request, response) => {
//   logger.info("Hello logs!", {structuredData: true});
//   response.send("Hello from Firebase!");
// });


// functions/index.js
const functions = require('firebase-functions');
const nodemailer = require('nodemailer');
const admin = require('firebase-admin');

admin.initializeApp();

// Configuration du transporteur email
const transporter = nodemailer.createTransport({
  service: 'gmail', // ou utiliser un SMTP personnalisé
  auth: {
    user: functions.config().email.user,
    pass: functions.config().email.password
  }
});

// Cloud Function pour envoyer des emails
exports.sendEmail = functions.https.onCall(async (data, context) => {
  // Vérifier si l'utilisateur est authentifié
  if (!context.auth) {
    throw new functions.https.HttpsError(
      'unauthenticated',
      'L\'utilisateur doit être authentifié pour envoyer des emails.'
    );
  }
  
  // Vérifier les permissions (optionnel, selon votre logique d'autorisation)
  // ...
  
  const { to, subject, html, text } = data;
  
  // Valider les données d'entrée
  if (!to || !subject || !html) {
    throw new functions.https.HttpsError(
      'invalid-argument',
      'Les champs to, subject et html sont requis.'
    );
  }
  
  // Configurer l'email
  const mailOptions = {
    from: `Équipe Partenaires <${functions.config().email.user}>`,
    to,
    subject,
    html,
    text: text || ''
  };
  
  try {
    // Envoyer l'email
    const info = await transporter.sendMail(mailOptions);
    console.log('Email envoyé:', info.messageId);
    return { success: true, messageId: info.messageId };
  } catch (error) {
    console.error('Erreur d\'envoi d\'email:', error);
    throw new functions.https.HttpsError('internal', error.message);
  }
});