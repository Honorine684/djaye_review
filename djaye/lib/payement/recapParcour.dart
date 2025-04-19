// screens/payment_summary_screen.dart
import 'package:djaye/payement/bgrounAnime.dart';
import 'package:djaye/payement/composantUI.dart';
import 'package:djaye/payement/modelDeDonne.dart';
import 'package:djaye/payement/paiementFormulaire.dart';
import 'package:flutter/material.dart';


class PaymentSummaryScreen extends StatelessWidget {
  const PaymentSummaryScreen({Key? key}) : super(key: key);
  
  @override
  Widget build(BuildContext context) {
    // Données de parcours d'exemple
    final List<ItineraryPlace> places = [
      const ItineraryPlace(
        name: 'Plage Fidjrossè',
        type: 'Plage',
        icon: Icons.beach_access,
        price: 0,
        time: '14:00 - 16:00',
      ),
      const ItineraryPlace(
        name: 'Canal Olympia',
        type: 'Cinéma',
        icon: Icons.movie,
        price: 3000,
        time: '17:00 - 19:00',
      ),
      const ItineraryPlace(
        name: 'Le Palais Royal',
        type: 'Restaurant',
        icon: Icons.restaurant,
        price: 15000,
        time: '19:30 - 21:30',
      ),
      const ItineraryPlace(
        name: 'La Villa',
        type: 'Bar',
        icon: Icons.local_bar,
        price: 10000,
        time: '22:00 - 00:00',
      ),
    ];
    
    // Calcul du prix total
    final double totalPrice = places.fold(0, (sum, place) => sum + place.price);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ton parcours DJAYE'),
      ),
      body: DjayeBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Message d'entête
                const Text(
                  'Voici le parcours généré pour toi',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                
                const SizedBox(height: 24),
                
                // Conteneur du parcours avec effet verre
                Expanded(
                  child: GlassContainer(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Titre de section
                        const Text(
                          'Étapes du parcours',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        
                        const SizedBox(height: 20),
                        
                        // Liste des lieux du parcours
                        Expanded(
                          child: ListView.separated(
                            padding: EdgeInsets.zero,
                            itemCount: places.length,
                            separatorBuilder: (context, index) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Divider(
                                color: Colors.white.withOpacity(0.2),
                                height: 1,
                              ),
                            ),
                            itemBuilder: (context, index) {
                              return ItineraryItem(
                                place: places[index],
                                isLast: index == places.length - 1,
                              );
                            },
                          ),
                        ),
                        
                        const SizedBox(height: 20),
                        
                        // Section prix total
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Prix total estimé',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              '${totalPrice.toStringAsFixed(0)} FCFA',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                
                const SizedBox(height: 24),
                
                // Bouton de paiement néon
                NeonButton(
                  text: 'Payer ce parcours',
                  onPressed: () {
                    // Navigation vers la page de formulaire de paiement
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => PaymentFormScreen(totalAmount: totalPrice),
                      ),
                    );
                  },
                ),
                
                const SizedBox(height: 16),
                
                // Note de sécurité
                Center(
                  child: Text(
                    'Paiement 100% sécurisé',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.7),
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}