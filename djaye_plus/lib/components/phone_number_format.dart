import 'package:flutter/services.dart';

class PhoneNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    // Supprimer tous les tirets existants
    String newText = newValue.text.replaceAll('-', '');
    
    // Construire le texte formaté avec des tirets
    String formattedText = '';
    
    // Format pour un numéro béninois: 229-XX-XX-XX-XX
    for (int i = 0; i < newText.length; i++) {
      // Ajouter un tiret après l'indicatif pays (229)
      if (i == 3) {
        formattedText += '-';
      }
      // Ajouter un tiret tous les 2 chiffres après l'indicatif
      else if (i > 3 && (i - 3) % 2 == 0) {
        formattedText += '-';
      }
      formattedText += newText[i];
    }
    
    // Calcul de la nouvelle position du curseur
    int cursorPosition = newValue.selection.end + (formattedText.length - newValue.text.length);
    if (cursorPosition < 0) {
      cursorPosition = 0;
    } else if (cursorPosition > formattedText.length) {
      cursorPosition = formattedText.length;
    }
    
    return TextEditingValue(
      text: formattedText,
      selection: TextSelection.collapsed(offset: cursorPosition),
    );
  }
}
String getCleanPhoneNumber(String formattedPhoneNumber) {
  // Enlever tous les tirets pour stocker uniquement les chiffres
  return formattedPhoneNumber.replaceAll('-', '');
}