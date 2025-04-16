class EmailTemplate {
  final String id;
  final String name;
  final String subject;
  final String htmlContent;
  final String textContent;
  final bool isActive;
  
  EmailTemplate({
    required this.id,
    required this.name,
    required this.subject,
    required this.htmlContent,
    required this.textContent,
    this.isActive = true,
  });
  
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'subject': subject,
      'htmlContent': htmlContent,
      'textContent': textContent,
      'isActive': isActive,
    };
  }
  
  static EmailTemplate fromMap(String id, Map<String, dynamic> map) {
    return EmailTemplate(
      id: id,
      name: map['name'] ?? '',
      subject: map['subject'] ?? '',
      htmlContent: map['htmlContent'] ?? '',
      textContent: map['textContent'] ?? '',
      isActive: map['isActive'] ?? true,
    );
  }
}