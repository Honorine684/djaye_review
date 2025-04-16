class Partner {
  final String? id;
  final String businessName;
  final String businessType;
  final String placeId;
  final String niveauPartenariat;
  final DateTime datePartenariatDebut;
  final DateTime datePartenariatFin;
  final double tauxCommission;
  final String status;
  final String email;
  final String phone;
  final bool accountActivated;
  final String? temporaryPassword; // Ne sera pas stocké en base

  Partner({
    this.id,
    required this.businessName,
    required this.businessType,
    required this.placeId,
    required this.niveauPartenariat,
    required this.datePartenariatDebut,
    required this.datePartenariatFin,
    required this.tauxCommission,
    required this.status,
    required this.email,
    required this.phone,
    required this.accountActivated,
    this.temporaryPassword, // Optionnel car seulement utilisé à la création
  });

  Partner copyWith({
    String? id,
    String? businessName,
    String? businessType,
    String? placeId,
    String? niveauPartenariat,
    DateTime? datePartenariatDebut,
    DateTime? datePartenariatFin,
    double? tauxCommission,
    String? status,
    String? email,
    String? phone,
    bool? accountActivated,
    String? temporaryPassword,
  }) {
    return Partner(
      id: id ?? this.id,
      businessName: businessName ?? this.businessName,
      businessType: businessType ?? this.businessType,
      placeId: placeId ?? this.placeId,
      niveauPartenariat: niveauPartenariat ?? this.niveauPartenariat,
      datePartenariatDebut: datePartenariatDebut ?? this.datePartenariatDebut,
      datePartenariatFin: datePartenariatFin ?? this.datePartenariatFin,
      tauxCommission: tauxCommission ?? this.tauxCommission,
      status: status ?? this.status,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      accountActivated: accountActivated ?? this.accountActivated,
      temporaryPassword: temporaryPassword ?? this.temporaryPassword,
    );
  }

  factory Partner.fromMap(Map<String, dynamic> map, String id) {
    return Partner(
      id: id,
      businessName: map['businessName'] ?? '',
      businessType: map['businessType'] ?? '',
      placeId: map['placeId'] ?? '',
      niveauPartenariat: map['niveauPartenariat'] ?? 'Standard',
      datePartenariatDebut: DateTime.parse(map['datePartenariatDebut']),
      datePartenariatFin: DateTime.parse(map['datePartenariatFin']),
      tauxCommission: (map['tauxCommission'] ?? 0.0).toDouble(),
      status: map['status'] ?? 'En attente',
      email: map['email'] ?? '',
      phone: map['phone'] ?? '',
      accountActivated: map['accountActivated'] ?? false,
      // On ne stocke pas le mot de passe temporaire dans Firestore
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'businessName': businessName,
      'businessType': businessType,
      'placeId': placeId,
      'niveauPartenariat': niveauPartenariat,
      'datePartenariatDebut': datePartenariatDebut.toIso8601String(),
      'datePartenariatFin': datePartenariatFin.toIso8601String(),
      'tauxCommission': tauxCommission,
      'status': status,
      'email': email,
      'phone': phone,
      'accountActivated': accountActivated,
      // Ne pas inclure temporaryPassword dans le map !
    };
  }

  // Méthode pour la création initiale avec génération de mot de passe
  factory Partner.createNew({
    required String businessName,
    required String businessType,
    required String email,
    required String phone,
    required String niveauPartenariat,
    required DateTime datePartenariatDebut,
    required DateTime datePartenariatFin,
    required double tauxCommission,
    String? placeId,
    String password = '',
  }) {
    return Partner(
      businessName: businessName,
      businessType: businessType,
      placeId: placeId ?? 'PLACE-${DateTime.now().millisecondsSinceEpoch}',
      niveauPartenariat: niveauPartenariat,
      datePartenariatDebut: datePartenariatDebut,
      datePartenariatFin: datePartenariatFin,
      tauxCommission: tauxCommission,
      status: 'En attente',
      email: email,
      phone: phone,
      accountActivated: false,
      temporaryPassword: password.isNotEmpty ? password : null,
    );
  }
}