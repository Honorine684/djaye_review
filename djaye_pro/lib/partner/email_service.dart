
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'partner_model.dart';
import 'package:djaye_pro/partner/email_template.dart';

class EmailService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  // Obtenir un modèle d'email par son nom
  Future<EmailTemplate?> getEmailTemplateByName(String templateName) async {
    final querySnapshot = await _firestore
      .collection('email_templates')
      .where('name', isEqualTo: templateName)
      .where('isActive', isEqualTo: true)
      .limit(1)
      .get();
    
    if (querySnapshot.docs.isEmpty) {
      return null;
    }
    
    final doc = querySnapshot.docs.first;
    return EmailTemplate.fromMap(doc.id, doc.data());
  }
  
  // Remplacer les placeholders dans le modèle
  String replacePlaceholders(String template, Map<String, String> variables) {
    variables.forEach((key, value) {
      template = template.replaceAll('{{$key}}', value);
    });
    return template;
  }
  
  // Enregistrer un log d'email
  Future<void> logEmail({
    required String partnerId,
    required String templateId,
    required String recipient,
    required String subject,
    required String status,
    String? errorMessage,
  }) async {
    await _firestore.collection('email_logs').add({
      'partnerId': partnerId,
      'templateId': templateId,
      'recipient': recipient,
      'subject': subject,
      'sentAt': FieldValue.serverTimestamp(),
      'status': status,
      'errorMessage': errorMessage,
    });
  }
  
  // Appeler la Cloud Function pour envoyer l'email
  Future<bool> sendEmail({
    required String recipient,
    required String subject,
    required String htmlContent,
    String? textContent,
  }) async {
    try {
      final functions = FirebaseFunctions.instance;
      final result = await functions.httpsCallable('sendEmail').call({
        'to': recipient,
        'subject': subject,
        'html': htmlContent,
        'text': textContent,
      });
      
      return result.data['success'] ?? false;
    } catch (e) {
      debugPrint('Erreur lors de l\'envoi de l\'email: $e');
      return false;
    }
  }
  
  // Méthode pour envoyer l'email de bienvenue aux partenaires
  Future<bool> sendWelcomeEmail(Partner partner, String password) async {
    try {
      // 1. Récupérer le modèle
      final template = await getEmailTemplateByName('welcome_email');
      if (template == null) {
        throw Exception('Modèle d\'email "welcome_email" non trouvé');
      }
      
      // 2. Remplacer les placeholders
      final variables = {
        'businessName': partner.businessName,
        'email': partner.email,
        'password': password,
        'appLink': 'https://votre-app.com/download',
        // Ajoutez d'autres variables selon vos besoins
      };
      
      final htmlContent = replacePlaceholders(template.htmlContent, variables);
      final textContent = replacePlaceholders(template.textContent, variables);
      final subject = replacePlaceholders(template.subject, variables);
      
      // 3. Envoyer l'email
      final success = await sendEmail(
        recipient: partner.email,
        subject: subject,
        htmlContent: htmlContent,
        textContent: textContent,
      );
      
      // 4. Enregistrer le log
      await logEmail(
        partnerId: partner.id ?? '',
        templateId: template.id,
        recipient: partner.email,
        subject: subject,
        status: success ? 'success' : 'failed',
      );
      
      return success;
    } catch (e) {
      debugPrint('Erreur dans sendWelcomeEmail: $e');
      return false;
    }
  }
}