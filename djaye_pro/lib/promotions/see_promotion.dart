import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class PromotionDisplay extends StatelessWidget {
  final String? itemId;
  final String? itemType;
  final bool isDashboard;
  final bool showTitle;
  final double height;
  final int maxItems;
  final VoidCallback? onCreatePromotion;
  final Function(String promoId)? onEditPromotion;
  final Function(String promoId)? onSharePromotion;

  const PromotionDisplay({
    Key? key,
    this.itemId,
    this.itemType,
    this.isDashboard = false,
    this.showTitle = true,
    this.height = 180,
    this.maxItems = 5,
    this.onCreatePromotion,
    this.onEditPromotion,
    this.onSharePromotion,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Center(child: Text("Utilisateur non connecté"));
    }
    Query query = FirebaseFirestore.instance
        .collection('promotions')
        .where('created_by', isEqualTo: user.uid)
        .where('validJusquAu', isGreaterThan: Timestamp.fromDate(DateTime.now()));

    if (!isDashboard && itemId != null) {
      query = query.where('cible_id', isEqualTo: itemId);
    }

    query = query.orderBy('validJusquAu', descending: false);
    
    query = query.limit(maxItems);

    return StreamBuilder<QuerySnapshot>(
      stream: query.snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return isDashboard
              ? _buildEmptyDashboardState(context)
              : const SizedBox.shrink();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (showTitle)
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  isDashboard ? 'Vos promotions actives' : 'Offres et promotions',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            SizedBox(
              height: height,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: snapshot.data!.docs.length,
                itemBuilder: (context, index) {
                  final promo = snapshot.data!.docs[index];
                  final data = promo.data() as Map<String, dynamic>;
                  
                  return _buildPromotionCard(context, promo.id, data);
                },
              ),
            ),
            if (isDashboard) 
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onCreatePromotion,
                        icon: const Icon(Icons.add),
                        label: const Text('Nouvelle promotion'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          // Voir toutes les promotions
                        },
                        icon: const Icon(Icons.visibility),
                        label: const Text('Voir tout'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          backgroundColor: Theme.of(context).colorScheme.primary,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildPromotionCard(BuildContext context, String promoId, Map<String, dynamic> data) {
    String discountText = '';
    switch (data['discount_type']) {
      case 'percentage':
        discountText = '${data['discount_value']}% de réduction';
        break;
      case 'fixed':
        discountText = '${data['discount_value']}fcfa de réduction';
        break;
      case 'buy_x_get_y':
        final parts = (data['discount_value'] as String).split(',');
        if (parts.length == 2) {
          discountText = 'Achetez ${parts[0]}, obtenez ${parts[1]} offert';
        }
        break;
    }

    Color cardColor;
    IconData promoIcon;

    switch (data['discount_type']) {
      case 'percentage':
        cardColor = Colors.indigo.shade700;
        promoIcon = Icons.percent;
        break;
      case 'fixed':
        cardColor = Colors.teal.shade700;
        promoIcon = Icons.attach_money;
        break;
      case 'buy_x_get_y':
        cardColor = Colors.deepPurple.shade700;
        promoIcon = Icons.card_giftcard;
        break;
      default:
        cardColor = Theme.of(context).colorScheme.primary;
        promoIcon = Icons.local_offer;
    }

    return Container(
      width: 300,
      margin: const EdgeInsets.only(right: 16, bottom: 8),
      child: Card(
        elevation: 6,
        shadowColor: cardColor.withOpacity(0.4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        color: cardColor,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            children: [
              Positioned(
                right: -30,
                top: -30,
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Positioned(
                left: -20,
                bottom: -20,
                child: Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              
              Positioned(
                top: 16,
                right: 16,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    promoIcon,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
              
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data['titre'] ?? 'Promotion',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        discountText,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      data['description'] ?? '',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.9),
                        fontSize: 14,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const Spacer(),
                  Row(
                      children: [
                        Icon(
                          Icons.access_time,
                          color: Colors.white.withOpacity(0.8),
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Jusqu\'au ${DateFormat('dd/MM/yyyy').format((data['validJusquAu'] as Timestamp).toDate())}',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.8),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    
                    const SizedBox(height: 8),
                    
                    if (data['promo_code'] != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.confirmation_number_outlined, 
                              size: 14,
                              color: Colors.black54,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              data['promo_code'],
                              style: TextStyle(
                                color: cardColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      
                    if (isDashboard)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => onEditPromotion?.call(promoId),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  side: const BorderSide(color: Colors.white),
                                  padding: const EdgeInsets.symmetric(vertical: 8),
                                ),
                                child: const Text('Modifier'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () => onSharePromotion?.call(promoId),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: cardColor,
                                  elevation: 0,
                                  padding: const EdgeInsets.symmetric(vertical: 8),
                                ),
                                child: const Text('Partager'),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyDashboardState(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.local_offer_outlined,
            size: 48,
            color: Theme.of(context).colorScheme.primary.withOpacity(0.7),
          ),
          const SizedBox(height: 16),
          const Text(
            'Aucune promotion active',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Créez votre première promotion pour attirer de nouveaux clients',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.black54,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: onCreatePromotion,
            icon: const Icon(Icons.add),
            label: const Text('Créer une promotion'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }
}