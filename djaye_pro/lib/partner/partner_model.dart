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
    );
  }


  factory Partner.fromMap(Map<String, dynamic> map, String id) {
    return Partner(
      id: id,
      businessName: map['businessName'],
      businessType: map['businessType'],
      placeId: map['placeId'],
      niveauPartenariat: map['niveauPartenariat'],
      datePartenariatDebut: DateTime.parse(map['datePartenariatDebut']),
      datePartenariatFin: DateTime.parse(map['datePartenariatFin']),
      tauxCommission: map['tauxCommission'],
      status: map['status'],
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
    };
  }
}