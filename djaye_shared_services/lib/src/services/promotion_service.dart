import 'package:cloud_firestore/cloud_firestore.dart';

class PromotionService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Vérifier si une promotion est applicable
  Future<Map<String, dynamic>?> checkPromoCode(
    String promoCode,
    String itemType,
    String itemId,
  ) async {
    try {
      // Rechercher par code promo
      final QuerySnapshot promoSnapshot = await _firestore
          .collection('promotions')
          .where('promo_code', isEqualTo: promoCode)
          .where('valid_from', isLessThanOrEqualTo: Timestamp.now())
          .where('valid_until', isGreaterThanOrEqualTo: Timestamp.now())
          .get();

      if (promoSnapshot.docs.isEmpty) {
        return null; // Code promo non trouvé ou expiré
      }

      // Vérifier si le code promo s'applique à l'élément actuel
      for (var doc in promoSnapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final targetType = data['target_type'];
        final targetId = data['target_id'];

        // Vérifier si la promotion s'applique directement à cet élément ou s'applique au parent
        if (targetType == itemType && targetId == itemId) {
          return {...data, 'id': doc.id};
        }

        // Si l'élément est un article de menu, vérifier si la promotion s'applique au restaurant
        if (itemType == 'menu_item') {
          final menuItem = await _firestore
              .collection('venues')
              .doc(targetId)
              .collection('menu_items')
              .doc(itemId)
              .get();
          
          if (menuItem.exists && targetType == 'venue') {
            return {...data, 'id': doc.id};
          }
        }

        // Si l'élément est un ticket, vérifier si la promotion s'applique à l'événement
        if (itemType == 'ticket') {
          final ticket = await _firestore
              .collection('events')
              .doc(targetId)
              .collection('tickets')
              .doc(itemId)
              .get();
          
          if (ticket.exists && targetType == 'event') {
            return {...data, 'id': doc.id};
          }
        }
      }

      return null; // Promotion trouvée mais ne s'applique pas à cet élément
    } catch (e) {
      print('Erreur lors de la vérification du code promo: $e');
      return null;
    }
  }

  // Calculer le prix après application de la promotion
  double calculateDiscountedPrice(
    double originalPrice,
    Map<String, dynamic> promotion,
  ) {
    final discountType = promotion['discount_type'];
    final discountValue = promotion['discount_value'];

    switch (discountType) {
      case 'percentage':
        final percentage = double.tryParse(discountValue.toString()) ?? 0;
        return originalPrice * (1 - percentage / 100);
      
      case 'fixed':
        final amount = double.tryParse(discountValue.toString()) ?? 0;
        return originalPrice > amount ? originalPrice - amount : 0;
      
      case 'buy_x_get_y':
        // Pour ce type de promotion, il faudrait avoir la quantité de l'article
        // Cette logique sera généralement implémentée dans le panier plutôt qu'ici
        return originalPrice;
      
      default:
        return originalPrice;
    }
  }

  // Récupérer toutes les promotions actives pour un élément
  Future<List<Map<String, dynamic>>> getActivePromotions(
    String itemType,
    String itemId,
  ) async {
    try {
      final now = Timestamp.now();
      final List<Map<String, dynamic>> activePromotions = [];

      // Rechercher les promotions directes
      final QuerySnapshot directPromotions = await _firestore
          .collection('promotions')
          .where('target_type', isEqualTo: itemType)
          .where('target_id', isEqualTo: itemId)
          .where('valid_from', isLessThanOrEqualTo: now)
          .where('valid_until', isGreaterThanOrEqualTo: now)
          .get();

      for (var doc in directPromotions.docs) {
        activePromotions.add({...doc.data() as Map<String, dynamic>, 'id': doc.id});
      }

      // Si c'est un article de menu, rechercher également les promotions sur le restaurant
      if (itemType == 'menu_item') {
        final menuItemDoc = await _firestore
            .collection('menu_items')
            .doc(itemId)
            .get();
        
        if (menuItemDoc.exists) {
          final venueId = menuItemDoc.data()?['venue_id'];
          if (venueId != null) {
            final venuePromotions = await _firestore
                .collection('promotions')
                .where('target_type', isEqualTo: 'venue')
                .where('target_id', isEqualTo: venueId)
                .where('valid_from', isLessThanOrEqualTo: now)
                .where('valid_until', isGreaterThanOrEqualTo: now)
                .get();
            
            for (var doc in venuePromotions.docs) {
              activePromotions.add({...doc.data(), 'id': doc.id});
            }
          }
        }
      }

      // Si c'est un ticket, rechercher également les promotions sur l'événement
      else if (itemType == 'ticket') {
        final ticketDoc = await _firestore
            .collection('tickets')
            .doc(itemId)
            .get();
        
        if (ticketDoc.exists) {
          final eventId = ticketDoc.data()?['event_id'];
          if (eventId != null) {
            final eventPromotions = await _firestore
                .collection('promotions')
                .where('target_type', isEqualTo: 'event')
                .where('target_id', isEqualTo: eventId)
                .where('valid_from', isLessThanOrEqualTo: now)
                .where('valid_until', isGreaterThanOrEqualTo: now)
                .get();
            
            for (var doc in eventPromotions.docs) {
              activePromotions.add({...doc.data(), 'id': doc.id});
            }
          }
        }
      }

      return activePromotions;
    } catch (e) {
      print('Erreur lors de la récupération des promotions: $e');
      return [];
    }
  }
  
  // Appliquer une promotion au panier
  Future<Map<String, dynamic>> applyPromotionToCart(
    List<Map<String, dynamic>> cartItems,
    String promoCode,
  ) async {
    double totalDiscount = 0;
    final List<Map<String, dynamic>> updatedItems = [];
    Map<String, dynamic>? appliedPromotion;
    
    // Parcourir chaque élément du panier
    for (var item in cartItems) {
      final itemType = item['type']; // 'menu_item', 'ticket', etc.
      final itemId = item['id'];
      final originalPrice = item['price'];
      final quantity = item['quantity'] ?? 1;
      
      // Vérifier si le code promo s'applique à cet élément
      final promotion = await checkPromoCode(promoCode, itemType, itemId);
      
      if (promotion != null) {
        appliedPromotion = promotion;
        double discountedPrice = originalPrice;
        
        // Appliquer la remise en fonction du type de promotion
        if (promotion['discount_type'] == 'buy_x_get_y') {
          // Logique pour les promotions "achetez X, obtenez Y"
          final values = (promotion['discount_value'] as String).split(',');
          if (values.length == 2) {
            int buyX = int.tryParse(values[0]) ?? 0;
            int getY = int.tryParse(values[1]) ?? 0;
            
            if (buyX > 0 && getY > 0 && quantity >= buyX) {
              // Calculer combien de fois la promotion s'applique
              int sets = quantity ~/ (buyX + getY);
              int remainder = quantity % (buyX + getY);
              
              // Prix total = prix normal pour (sets * buyX + remainder) articles
              int paidItems = (sets * buyX) + remainder;
              discountedPrice = (paidItems / quantity) * originalPrice;
              
              // Calculer la remise totale pour cet élément
              double itemDiscount = originalPrice * quantity - discountedPrice * quantity;
              totalDiscount += itemDiscount;
            }
          }
        } else {
          // Pour les remises en pourcentage ou montant fixe
          discountedPrice = calculateDiscountedPrice(originalPrice, promotion);
          double itemDiscount = (originalPrice - discountedPrice) * quantity;
          totalDiscount += itemDiscount;
        }
        
        updatedItems.add({
          ...item,
          'discounted_price': discountedPrice,
          'applied_promotion': promotion['id'],
        });
      } else {
        // Pas de promotion applicable pour cet élément
        updatedItems.add(item);
      }
    }
    
    return {
      'cart_items': updatedItems,
      'total_discount': totalDiscount,
      'applied_promotion': appliedPromotion,
    };
  }
  
  // Vérifier les meilleurs promotions disponibles pour un panier
  Future<Map<String, dynamic>> findBestPromotionForCart(
    List<Map<String, dynamic>> cartItems,
  ) async {
    // Récupérer toutes les promotions actives sans code promo requis
    final QuerySnapshot promoSnapshot = await _firestore
        .collection('promotions')
        .where('valid_from', isLessThanOrEqualTo: Timestamp.now())
        .where('valid_until', isGreaterThanOrEqualTo: Timestamp.now())
        .get();
    
    if (promoSnapshot.docs.isEmpty) {
      return {'cart_items': cartItems, 'total_discount': 0, 'applied_promotion': null};
    }
    
    // Tester chaque promotion pour trouver celle qui offre la meilleure remise
    double bestTotalDiscount = 0;
    Map<String, dynamic>? bestPromotion;
    List<Map<String, dynamic>> bestUpdatedItems = [];
    
    for (var promoDoc in promoSnapshot.docs) {
      final promotion = {...promoDoc.data() as Map<String, dynamic>, 'id': promoDoc.id};
      final String? promoCode = promotion['promo_code'];
      
      // Si un code promo est requis, ignorer cette promotion dans la recherche automatique
      if (promoCode != null && promoCode.isNotEmpty) {
        continue;
      }
      
      // Appliquer la promotion au panier (version simplifiée pour tester)
      double totalDiscount = 0;
      final List<Map<String, dynamic>> updatedItems = [];
      
      for (var item in cartItems) {
        final itemType = item['type'];
        final itemId = item['id'];
        final originalPrice = item['price'];
        final quantity = item['quantity'] ?? 1;
        
        // Vérifier si cette promotion s'applique à cet élément
        bool applies = false;
        
        // Vérifier l'application directe
        if (promotion['target_type'] == itemType && promotion['target_id'] == itemId) {
          applies = true;
        }
        // Pour les articles de menu, vérifier également les promotions du restaurant
        else if (itemType == 'menu_item' && promotion['target_type'] == 'venue' && 
                item['venue_id'] == promotion['target_id']) {
          applies = true;
        }
        // Pour les tickets, vérifier également les promotions de l'événement
        else if (itemType == 'ticket' && promotion['target_type'] == 'event' && 
                item['event_id'] == promotion['target_id']) {
          applies = true;
        }
        
        if (applies) {
          double discountedPrice = originalPrice;
          
          if (promotion['discount_type'] == 'buy_x_get_y') {
            // Logique similaire à celle de applyPromotionToCart
            final values = (promotion['discount_value'] as String).split(',');
            if (values.length == 2) {
              int buyX = int.tryParse(values[0]) ?? 0;
              int getY = int.tryParse(values[1]) ?? 0;
              
              if (buyX > 0 && getY > 0 && quantity >= buyX) {
                int sets = quantity ~/ (buyX + getY);
                int remainder = quantity % (buyX + getY);
                int paidItems = (sets * buyX) + remainder;
                discountedPrice = (paidItems / quantity) * originalPrice;
              }
            }
          } else {
            discountedPrice = calculateDiscountedPrice(originalPrice, promotion);
          }
          
          double itemDiscount = (originalPrice - discountedPrice) * quantity;
          totalDiscount += itemDiscount;
          
          updatedItems.add({
            ...item,
            'discounted_price': discountedPrice,
            'applied_promotion': promotion['id'],
          });
        } else {
          updatedItems.add(item);
        }
      }
      
      // Vérifier si cette promotion offre une meilleure remise
      if (totalDiscount > bestTotalDiscount) {
        bestTotalDiscount = totalDiscount;
        bestPromotion = promotion;
        bestUpdatedItems = updatedItems;
      }
    }
    
    // Retourner le résultat avec la meilleure promotion
    if (bestTotalDiscount > 0) {
      return {
        'cart_items': bestUpdatedItems,
        'total_discount': bestTotalDiscount,
        'applied_promotion': bestPromotion,
      };
    } else {
      return {
        'cart_items': cartItems,
        'total_discount': 0,
        'applied_promotion': null,
      };
    }
  }
}