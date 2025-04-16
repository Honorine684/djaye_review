import 'dart:async';
import 'package:flutter/material.dart';
import 'partner_model.dart';

// Service pour gérer les opérations CRUD des partenaires
class PartnerService with ChangeNotifier {
  // Liste des partenaires (simule une base de données)
  List<Partner> _partners = [];
  
  // Contrôleur de flux pour émettre des événements lors de modifications
  final _partnersController = StreamController<List<Partner>>.broadcast();
  
  PartnerService() {
    _loadSampleData();
  }

  // Obtenir le stream des partenaires pour les écouteurs
  Stream<List<Partner>> get partnersStream => _partnersController.stream;
  
  // Obtenir la liste actuelle des partenaires
  List<Partner> get partners => _partners;
  
  // Filtrer les partenaires par statut
  List<Partner> getPartnersByStatus(String status) {
    return _partners.where((partner) => partner.status == status).toList();
  }
  
  // Ajouter un nouveau partenaire
  Future<void> addPartner(Partner partner) async {
    // Générer un ID simple
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final newPartner = Partner(
      id: id,
      businessName: partner.businessName,
      businessType: partner.businessType,
      placeId: partner.placeId,
      niveauPartenariat: partner.niveauPartenariat,
      datePartenariatDebut: partner.datePartenariatDebut,
      datePartenariatFin: partner.datePartenariatFin,
      tauxCommission: partner.tauxCommission,
      status: partner.status,
      email: partner.email,
      phone: partner.phone,
      accountActivated: partner.accountActivated,
    );

    _partners.add(newPartner);
    _notifyListeners();
  }
  
  // Mettre à jour un partenaire existant
  Future<void> updatePartner(Partner partner) async {
    final index = _partners.indexWhere((p) => p.id == partner.id);
    if (index != -1) {
      _partners[index] = partner;
      _notifyListeners();
    }
  }
  
  // Supprimer un partenaire
  Future<void> deletePartner(String id) async {
    _partners.removeWhere((partner) => partner.id == id);
    _notifyListeners();
  }
  
  // Changer le statut d'un partenaire
  Future<void> changePartnerStatus(String id, String newStatus) async {
    final index = _partners.indexWhere((p) => p.id == id);
    if (index != -1) {
      final partner = _partners[index];
      _partners[index] = partner.copyWith(status: newStatus);
      _notifyListeners();
    }
  }

  // Notifier les écouteurs des changements
  void _notifyListeners() {
    _partnersController.add(_partners);
    notifyListeners();
  }

  // Charger des données d'exemple
  void _loadSampleData() {
    final now = DateTime.now();

    _partners = List.generate(8, (index) {
      final id = (index + 1).toString();

      String status;
      if (index % 3 == 0) {
        status = 'Actif';
      } else if (index % 3 == 1) {
        status = 'En attente';
      } else {
        status = 'Expiré';
      }

      return Partner(
        id: id,
        businessName: 'Partenaire #$id',
        businessType: index % 3 == 0 
            ? 'Restaurant' 
            : (index % 3 == 1 ? 'Bar' : 'Café'),
        placeId: 'PLACE-$id',
        niveauPartenariat: index % 2 == 0 ? 'Premium' : 'Standard',
        datePartenariatDebut: DateTime(now.year, 1, 1),
        datePartenariatFin: DateTime(now.year, 12, 31),
        tauxCommission: (index + 1) * 2.5,
        status: status,
        email: 'partner$id@example.com',
        phone: '+123456789$id',
        accountActivated: true,
      );
    });

    _notifyListeners();
  }

  @override
  void dispose() {
    _partnersController.close();
    super.dispose();
  }
}
