import 'package:djaye_pro/promotions/edit_promotion.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class PromotionDisplay extends StatefulWidget {
  final String? itemId;
  final String? itemType;
  final bool isDashboard;
  final bool showTitle;
  final double cardHeight;
  final int maxItems;
  final VoidCallback? onCreatePromotion;
  final Function(String promoId)? onEditPromotion;
  final Function(String promoId)? onSharePromotion;

  const PromotionDisplay({
    super.key,
    this.itemId,
    this.itemType,
    this.isDashboard = false,
    this.showTitle = true,
    this.cardHeight = 180,
    this.maxItems = 5,
    this.onCreatePromotion,
    this.onEditPromotion,
    this.onSharePromotion,
  });

  @override
  State<PromotionDisplay> createState() => _PromotionDisplayState();
}

class _PromotionDisplayState extends State<PromotionDisplay> with SingleTickerProviderStateMixin {
  final PageController _pageController = PageController(viewportFraction: 0.85);
  int _currentPage = 0;
  
  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

@override
Widget build(BuildContext context) {
  final user = FirebaseAuth.instance.currentUser;

  if (user == null) {
    return const SizedBox(
      height: 100,
      child: Center(child: Text("Utilisateur non connecté")),
    );
  }

  Query query = FirebaseFirestore.instance
      .collection('promotions')
      .where('created_by', isEqualTo: user.uid)
      .where('validJusquAu', isGreaterThan: Timestamp.fromDate(DateTime.now()));

  if (!widget.isDashboard && widget.itemId != null) {
    query = query.where('cible_id', isEqualTo: widget.itemId);
  }

  query = query.orderBy('validJusquAu', descending: false);
  query = query.limit(widget.maxItems);

  return StreamBuilder<QuerySnapshot>(
    stream: query.snapshots(),
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return SizedBox(
          height: widget.cardHeight,
          child: const Center(child: CircularProgressIndicator()),
        );
      }

      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
           
            const SizedBox.shrink();
      }

      final promotions = snapshot.data!.docs;
      
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.showTitle)
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  Text(
                    widget.isDashboard ? 'Vos promotions actives' : 'Offres et promotions',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${_currentPage + 1}/${promotions.length}',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            
          // ListView horizontal avec hauteur dynamique
          SizedBox(
            height: widget.cardHeight,
            child: NotificationListener<ScrollNotification>(
              onNotification: (ScrollNotification scrollInfo) {
                if (scrollInfo is ScrollEndNotification) {
                  // Calculer la page actuelle en fonction du défilement
                  final currentPage = (scrollInfo.metrics.pixels / (MediaQuery.of(context).size.width * 0.85)).round();
                  if (currentPage >= 0 && currentPage < promotions.length && _currentPage != currentPage) {
                    setState(() {
                      _currentPage = currentPage;
                    });
                  }
                }
                return false;
              },
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: promotions.length,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                physics: const BouncingScrollPhysics(), // Pour un défilement plus fluide
                itemBuilder: (context, index) {
                  final promo = promotions[index];
                  final data = promo.data() as Map<String, dynamic>;
                  
                  // Initialisation de la première page
                  if (_currentPage != index && index == 0) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      setState(() {
                        _currentPage = index;
                      });
                    });
                  }
                  
                  return Container(
                    width: MediaQuery.of(context).size.width * 0.85,
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                    child: _buildPromotionCard(context, promo.id, data),
                  );
                },
              ),
            ),
          ),
          
          // Indicateurs de page
          if (promotions.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  promotions.length,
                  (index) => GestureDetector(
                    onTap: () {
                      // Calcul du défilement nécessaire pour atteindre cette page
                      final scrollTo = index * MediaQuery.of(context).size.width * 0.85;
                      // Animation du défilement jusqu'à cette position
                      Scrollable.ensureVisible(
                        context,
                        alignment: 0.5,
                        duration: const Duration(milliseconds: 300),
                      ).then((_) {
                        setState(() {
                          _currentPage = index;
                        });
                      });
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      height: 8,
                      width: _currentPage == index ? 24 : 8,
                      decoration: BoxDecoration(
                        color: _currentPage == index 
                            ? Theme.of(context).colorScheme.primary 
                            : Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ),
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
      discountText = '${data['discount_value']}%';
      break;
    case 'fixed':
      discountText = '${data['discount_value']}€';
      break;
    case 'buy_x_get_y':
      final parts = (data['discount_value'] as String).split(',');
      if (parts.length == 2) {
        discountText = '${parts[1]} OFFERT';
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

  return AnimatedSize(
    duration: const Duration(milliseconds: 300),
    alignment: Alignment.topCenter,
    child: Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Card(
        elevation: 8,
        shadowColor: cardColor.withOpacity(0.4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            children: [
              // Arrière-plan
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      cardColor,
                      Color.lerp(cardColor, Colors.black, 0.3)!,
                    ],
                  ),
                ),
              ),
              
              // Cercles décoratifs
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
              
              // Badge de remise
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                    )],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        promoIcon,
                        color: cardColor,
                        size: 18,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        discountText,
                        style: TextStyle(
                          color: cardColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              
              // Contenu principal - Modification ici pour résoudre le débordement
              Padding(
                padding: const EdgeInsets.all(20.0),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final showCodeInline = constraints.maxWidth > 200;
                    
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min, // Ajouté pour éviter le débordement
                      children: [
                        const SizedBox(height: 8),
                        Text(
                          data['titre'] ?? 'Promotion',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          data['description'] ?? '',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.9),
                            fontSize: 16,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 12), // Remplacer le Spacer par un SizedBox
                        
                        Row(
                          children: [
                            Icon(
                              Icons.access_time,
                              color: Colors.white.withOpacity(0.8),
                              size: 16,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                'Jusqu\'au ${DateFormat('dd/MM/yyyy').format((data['validJusquAu'] as Timestamp).toDate())}',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.8),
                                  fontSize: 13,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        
                        // Code promo
                        if (data['promo_code'] != null)
                          Padding(
                            padding: EdgeInsets.only(top: showCodeInline ? 0 : 8),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.white.withOpacity(0.3)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.confirmation_number_outlined, 
                                    size: 12,
                                    color: Colors.white,
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      data['promo_code'],
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        
                        if (widget.isDashboard)
                          Padding(
                            padding: const EdgeInsets.only(top: 16),
                            child: Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: () async {
                                      final result = await Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) => EditPromotionPage(promoId: promoId),
                                        ),
                                      );
                                      
                                      if (result == true && widget.onEditPromotion != null) {
                                        widget.onEditPromotion!(promoId);
                                      }
                                    },
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.white,
                                      side: const BorderSide(color: Colors.white),
                                      padding: const EdgeInsets.symmetric(vertical: 8),
                                    ),
                                    child: const Text('Modifier'),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}}