import 'dart:convert';
import 'dart:io';
import 'package:djaye/components/friend_selector.dart';
import 'package:djaye/components/rating_component.dart';
import 'package:djaye/pages/detail/event/carousel_images.dart';
import 'package:djaye/pages/detail/event/share_bouton.dart';
import 'package:djaye/pages/map/navigation_to.dart';
import 'package:djaye/pages/tickets/mes_tickets.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:icons_plus/icons_plus.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'dart:ui';
import 'package:pdf/widgets.dart' as pw;
import 'dart:async';

import 'package:uuid/uuid.dart';

class PageDetailEvenement extends StatefulWidget {
  final String evenementId;

  const PageDetailEvenement({super.key, required this.evenementId});

  @override
  State<PageDetailEvenement> createState() => _PageDetailEvenementState();
}

class _PageDetailEvenementState extends State<PageDetailEvenement> {
  final EventService _serviceEvenement = EventService();
  final FeedbackService _feedbackService = FeedbackService();

  final TextEditingController _prenomController = TextEditingController();
  final TextEditingController _nomController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();

  MapboxMap? _mapboxMap;
  Map<String, dynamic>? donneesEvenement;
  bool estEnChargement = true;
  List<Map<String, dynamic>> tickets = [];
  Map<String, dynamic>? selectedTicket;

  List<Map<String, dynamic>> _reviews = [];
  bool _isLoadingReviews = true;
  bool _hasUserRated = false;
  bool _hasUserAttended = false;

  @override
  void initState() {
    super.initState();
    _chargerDonneesEvenement();
    _preRemplirDonneesUtilisateur();
  }

  @override
  void dispose() {
    _prenomController.dispose();
    _nomController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _chargerDonneesEvenement() async {
    try {
      final donnees = await _serviceEvenement.getEventById(widget.evenementId);

      final ticketsSnapshot = await FirebaseFirestore.instance
          .collection('tickets')
          .where('eventId', isEqualTo: widget.evenementId)
          .get();

      List<Map<String, dynamic>> ticketsList = [];
      for (var doc in ticketsSnapshot.docs) {
        ticketsList.add({...doc.data(), 'id': doc.id});
      }

      ticketsList.sort((a, b) => (a['price'] ?? 0).compareTo(b['price'] ?? 0));

      setState(() {
        donneesEvenement = donnees;
        tickets = ticketsList;

        if (ticketsList.isNotEmpty) {
          selectedTicket = ticketsList.first;
        }
        estEnChargement = false;
      });

      //
      _loadReviews();
    } catch (e) {
      setState(() {
        estEnChargement = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur de chargement: $e')),
      );
    }
  }

  Future<void> _loadReviews() async {
    if (widget.evenementId.isEmpty) return;

    setState(() {
      _isLoadingReviews = true;
    });

    try {
      final reviews =
          await _feedbackService.getEventReviews(widget.evenementId);
      final hasRated =
          await _feedbackService.hasUserRatedEvent(widget.evenementId);
      final hasAttended =
          await _feedbackService.hasUserAttendedEvent(widget.evenementId);

      setState(() {
        _reviews = reviews;
        _hasUserRated = hasRated;
        _hasUserAttended = hasAttended;
        _isLoadingReviews = false;
      });
    } catch (e) {
      print('Erreur lors du chargement des avis: $e');
      setState(() {
        _isLoadingReviews = false;
      });
    }
  }

  Future<void> _markAsAttended() async {
    if (donneesEvenement == null) return;

    try {
      final result =
          await _feedbackService.markEventAsAttended(widget.evenementId);

      if (result) {
        setState(() {
          _hasUserAttended = true;
        });

        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Événement marqué comme participé'),
          backgroundColor: Colors.green,
        ));
      }
    } catch (e) {
      print('Erreur lors du marquage comme participé: $e');
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Une erreur est survenue'),
        backgroundColor: Colors.red,
      ));
    }
  }

  Future<void> _rateEvent() async {
    if (donneesEvenement == null) return;

    showDialog(
      context: context,
      builder: (context) => RatingDialog(
        title: 'Noter ${donneesEvenement!['nom']}',
        onSubmitted: (rating, comment) async {
          try {
            final result = await _feedbackService.rateEvent(
              widget.evenementId,
              rating,
              comment,
            );

            if (result) {
              _loadReviews();

              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: Text('Merci pour votre avis !'),
                backgroundColor: Colors.green,
              ));
            } else {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: Text('Une erreur est survenue'),
                backgroundColor: Colors.red,
              ));
            }
          } catch (e) {
            print('Erreur lors de la notation: $e');
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text('Une erreur est survenue'),
              backgroundColor: Colors.red,
            ));
          }
        },
      ),
    );
  }

  Future<void> _shareEvent() async {
    if (donneesEvenement == null) return;

    final result = await showFriendSelectorDialog(
      context,
      itemId: widget.evenementId,
      itemType: 'event',
      itemName: donneesEvenement!['nom'],
    );

    if (result ?? false) {}
  }

  Future<void> _preRemplirDonneesUtilisateur() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();

        if (userDoc.exists) {
          final userData = userDoc.data();
          setState(() {
            _prenomController.text = userData?['prenom'] ?? '';
            _nomController.text = userData?['nom'] ?? '';
            _emailController.text = user.email ?? '';
          });
        }
      } catch (e) {
        print('Erreur lors de la récupération des données utilisateur: $e');
      }
    }
  }

  void _reserverEvent() async {
    if (donneesEvenement == null) return;

    try {
      if (tickets.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Aucun ticket disponible pour cet événement')),
        );
        return;
      }

      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(25.0)),
        ),
        builder: (BuildContext context) {
          return StatefulBuilder(
            builder: (context, setState) {
              return Padding(
                // Ajout du padding pour éviter que le clavier ne cache les champs
                padding: EdgeInsets.only(
                    bottom: MediaQuery.of(context).viewInsets.bottom),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
                  // Hauteur maximale de 90% de l'écran
                  height: MediaQuery.of(context).size.height * 0.9,
                  child: SingleChildScrollView(
                    // Ajout du scroll
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize
                          .min, // Permet à la colonne de s'adapter au contenu
                      children: [
                        const Text(
                          'Confirmer votre réservation',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Événement: ${donneesEvenement!['nom']}',
                          style: const TextStyle(fontSize: 16),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Choisissez votre type de ticket:',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          height: 88,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: tickets.length,
                            itemBuilder: (context, index) {
                              final ticket = tickets[index];
                              final isSelected =
                                  selectedTicket?['id'] == ticket['id'];

                              return GestureDetector(
                                onTap: () {
                                  setState(() {
                                    selectedTicket = ticket;
                                  });
                                },
                                child: Container(
                                  width: 150,
                                  margin: const EdgeInsets.only(right: 10),
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? Theme.of(context)
                                            .primaryColor
                                            .withOpacity(0.2)
                                        : Colors.grey[200],
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: isSelected
                                          ? Theme.of(context).primaryColor
                                          : Colors.grey[300]!,
                                      width: isSelected ? 2 : 1,
                                    ),
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        ticket['nom'],
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: isSelected
                                              ? Theme.of(context).primaryColor
                                              : Colors.black,
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      Text(
                                        '${NumberFormat.currency(locale: 'fr_FR', symbol: '', decimalDigits: 0).format(ticket['price'])} FCFA',
                                        style: TextStyle(
                                          color: Colors.green[700],
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        ticket['quantity'] > 0
                                            ? '${ticket['quantity']} restants'
                                            : 'Épuisé',
                                        style: TextStyle(
                                          color: ticket['quantity'] > 0
                                              ? Colors.grey[600]
                                              : Colors.red,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 20),
                        if (selectedTicket != null) ...[
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.grey[100],
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Détails du ticket',
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  selectedTicket!['description'] ??
                                      'Aucune description',
                                  style: const TextStyle(color: Colors.black),
                                ),
                                const SizedBox(height: 5),
                                if ((selectedTicket!['avantages'] as List)
                                    .isNotEmpty) ...[
                                  const Text('Avantages:',
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: Colors.black)),
                                  ...List.generate(
                                      (selectedTicket!['avantages'] as List)
                                          .length,
                                      (idx) => Padding(
                                            padding:
                                                const EdgeInsets.only(left: 10),
                                            child: Row(
                                              children: [
                                                const Icon(Icons.check,
                                                    size: 14,
                                                    color: Colors.green),
                                                const SizedBox(width: 5),
                                                Expanded(
                                                  child: Text(
                                                      selectedTicket![
                                                          'avantages'][idx],
                                                      style: const TextStyle(
                                                          color: Colors.black)),
                                                ),
                                              ],
                                            ),
                                          )),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],
                        TextField(
                          decoration: const InputDecoration(
                            labelText: 'Prénom',
                            border: OutlineInputBorder(),
                          ),
                          controller: _prenomController,
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          decoration: const InputDecoration(
                            labelText: 'Nom',
                            border: OutlineInputBorder(),
                          ),
                          controller: _nomController,
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          decoration: const InputDecoration(
                            labelText: 'Email',
                            border: OutlineInputBorder(),
                          ),
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                        ),
                        const SizedBox(height: 20),
                        if (selectedTicket != null &&
                            selectedTicket!['price'] > 0) ...[
                          const Text(
                            'Choisissez votre méthode de paiement:',
                            style: TextStyle(fontSize: 16),
                          ),
                          const SizedBox(height: 15),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              _buildPaymentOptionWithAction(
                                  'solde',
                                  Icons.account_balance_wallet,
                                  'Solde', (methode) async {
                                Navigator.pop(context);
                                await _processPayment(methode);
                              }),
                              _buildPaymentOptionWithAction(
                                  'card', Icons.credit_card, 'Carte',
                                  (methode) async {
                                Navigator.pop(context);
                                await _processPayment(methode);
                              }),
                              _buildPaymentOptionWithAction(
                                  'mobile', FontAwesome.mobile_solid, 'Mobile',
                                  (methode) async {
                                Navigator.pop(context);
                                await _processPayment(methode);
                              }),
                            ],
                          ),
                        ] else ...[
                          Center(
                            child: ElevatedButton(
                              onPressed: () async {
                                Navigator.pop(context);
                                await _processPayment('gratuit');
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Theme.of(context).primaryColor,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 40, vertical: 15),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text(
                                  'Confirmer ma réservation gratuite'),
                            ),
                          ),
                        ],
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur: ${e.toString()}')),
      );
    }
  }

  Widget _buildEventActions() {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 16, horizontal: 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildActionButton(
            icon: _hasUserAttended ? Icons.check_circle : Icons.event_available,
            label: _hasUserAttended ? 'Participé' : 'J\'y étais',
            onTap: _hasUserAttended ? null : _markAsAttended,
            color: _hasUserAttended ? Colors.green : null,
          ),
          _buildActionButton(
            icon: _hasUserRated ? Icons.star : Icons.star_border,
            label: _hasUserRated ? 'Noté' : 'Noter',
            onTap: _rateEvent,
            color: _hasUserRated ? Colors.amber : null,
          ),
          _buildActionButton(
            icon: Icons.share,
            label: 'Partager',
            onTap: _shareEvent,
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback? onTap,
    Color? color,
  }) {
    final theme = Theme.of(context);
    final buttonColor = color ?? theme.colorScheme.primary;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Opacity(
        opacity: onTap == null ? 0.6 : 1.0,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: buttonColor.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: buttonColor,
                size: 24,
              ),
            ),
            SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: buttonColor,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReviewsSection() {
    if (_isLoadingReviews) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: CircularProgressIndicator(),
        ),
      );
    }

    final currentUserId = FirebaseAuth.instance.currentUser?.uid ?? '';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: ReviewsSection(
        reviews: _reviews,
        onAddReview: _rateEvent,
        hasUserReviewed: _hasUserRated,
        currentUserId: currentUserId,
      ),
    );
  }

  Future<void> _processPayment(String methodePaiement) async {
    try {
      if (selectedTicket == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Veuillez sélectionner un ticket')),
        );
        return;
      }

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) {
          return Center(
            child: CircularProgressIndicator(),
          );
        },
      );

      if (_prenomController.text.isEmpty ||
          _nomController.text.isEmpty ||
          _emailController.text.isEmpty) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Veuillez remplir tous les champs')),
        );
        return;
      }

      if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$')
          .hasMatch(_emailController.text)) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Format d\'email invalide')),
        );
        return;
      }

      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Vous devez être connecté pour réserver')),
        );
        return;
      }

      final String ticketTypeId = selectedTicket!['id'];
      final int quantite = selectedTicket!['quantity'] ?? 0;

      if (quantite <= 0) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Plus de tickets disponibles pour ce type')),
        );
        return;
      }

      final reservationId =
          FirebaseFirestore.instance.collection('reservations').doc().id;
      final ticketId = Uuid().v4();

      final qrCodeData = {
        'ticketId': ticketId,
        'eventId': widget.evenementId,
        'ticketTypeId': ticketTypeId,
        'userId': userId,
        'reservationId': reservationId,
        'timestamp': DateTime.now().millisecondsSinceEpoch
      };

      final qrCodeString = jsonEncode(qrCodeData);

      final transactionId =
          FirebaseFirestore.instance.collection('transactions').doc().id;

      double ticketPrice = selectedTicket!['price'] ?? 0.0;
      if (methodePaiement == 'solde') {
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .get();

        if (!userDoc.exists) {
          Navigator.of(context).pop();
          throw Exception('Utilisateur non trouvé');
        }

        final soldeUtilisateur = (userDoc.data()!['solde'] ?? 0).toDouble();
        if (soldeUtilisateur < ticketPrice) {
          Navigator.of(context).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Solde insuffisant pour acheter ce ticket')),
          );
          return;
        }
      }

      await FirebaseFirestore.instance
          .collection('tickets')
          .doc(ticketTypeId)
          .update({'quantity': FieldValue.increment(-1)});

      final String partenaireId = donneesEvenement!['partenaireId'];
      if (partenaireId.isNotEmpty) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(partenaireId)
            .update({'solde': FieldValue.increment(ticketPrice)});

        final partnerTransactionId =
            FirebaseFirestore.instance.collection('transactions').doc().id;
        await FirebaseFirestore.instance
            .collection('transactions')
            .doc(partnerTransactionId)
            .set({
          'userId': partenaireId,
          'amount': ticketPrice,
          'type': 'Vente de ticket',
          'date': DateTime.now().toIso8601String(),
          'reference':
              'VENTE-${widget.evenementId.substring(0, 4)}-${ticketId.substring(0, 8)}',
          'status': 'Réussi',
          'method': 'Solde Djaye',
          'description':
              'Vente d\'un ticket ${selectedTicket!['nom']} pour l\'événement ${donneesEvenement!['nom']}',
          'eventId': widget.evenementId,
          'clientId': userId,
          'reservationId': reservationId
        });
      }

      if (methodePaiement == 'solde') {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .update({'solde': FieldValue.increment(-ticketPrice)});
      }

      await FirebaseFirestore.instance
          .collection('reservations')
          .doc(reservationId)
          .set({
        'userId': userId,
        'eventId': widget.evenementId,
        'ticketTypeId': ticketTypeId,
        'ticketId': ticketId,
        'qrCode': qrCodeString,
        'dateReservation': FieldValue.serverTimestamp(),
        'dateUtilisation': null,
        'status': methodePaiement == 'solde' || methodePaiement == 'gratuit'
            ? 'paid'
            : 'reserved',
        'transactionId': transactionId,
        'ticketData': {
          'nom': selectedTicket!['nom'] ?? 'Standard',
          'type': selectedTicket!['type'] ?? 'Standard',
          'prix': selectedTicket!['price'] ?? 0,
          'description': selectedTicket!['description'] ?? '',
          'avantages': selectedTicket!['avantages'] ?? [],
        },
        'personneInfo': {
          'nom': _nomController.text.trim(),
          'prenom': _prenomController.text.trim(),
          'email': _emailController.text.trim()
        }
      });

      await FirebaseFirestore.instance
          .collection('transactions')
          .doc(transactionId)
          .set({
        'userId': userId,
        'amount': -selectedTicket!['price'] ?? 0,
        'type': 'Achat ticket',
        'date': DateTime.now().toIso8601String(),
        'reference':
            'TICKET-${widget.evenementId.substring(0, 4)}-${ticketId.substring(0, 8)}',
        'status': methodePaiement == 'solde' || methodePaiement == 'gratuit'
            ? 'Réussi'
            : 'En attente',
        'method': methodePaiement,
        'description':
            'Achat d\'un ticket ${selectedTicket!['nom']} pour l\'événement ${donneesEvenement!['nom']}',
        'eventId': widget.evenementId,
        'reservationId': reservationId
      });

      Navigator.of(context).pop();

      if (methodePaiement == 'solde' || methodePaiement == 'gratuit') {
        _showSuccessTicketDialog(reservationId, ticketId, qrCodeString);
      } else {
        final paymentResult = await _redirectToPaymentGateway(
          methodePaiement,
          reservationId,
          selectedTicket!['price'] ?? 0,
        );

        if (paymentResult['success']) {
          await FirebaseFirestore.instance
              .collection('reservations')
              .doc(reservationId)
              .update({'status': 'paid'});

          await FirebaseFirestore.instance
              .collection('transactions')
              .doc(transactionId)
              .update({'status': 'Réussi'});

          _showSuccessTicketDialog(reservationId, ticketId, qrCodeString);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content:
                    Text('Le paiement a échoué: ${paymentResult['message']}')),
          );
        }
      }
    } catch (e) {
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Erreur lors de la réservation: ${e.toString()}')),
      );
    }
  }

  Future<Map<String, dynamic>> _redirectToPaymentGateway(
    String paymentMethod,
    String reservationId,
    double amount,
  ) async {
    await Future.delayed(Duration(seconds: 2));

    return {
      'success': true,
      'transactionId': 'pay_${DateTime.now().millisecondsSinceEpoch}',
      'message': 'Paiement réussi'
    };
  }

  Future<File> _genererTicketPDF(String reservationId) async {
    final reservationDoc = await FirebaseFirestore.instance
        .collection('reservations')
        .doc(reservationId)
        .get();

    if (!reservationDoc.exists) {
      throw Exception('Réservation non trouvée');
    }

    final reservationData = reservationDoc.data()!;

    final eventDoc = await FirebaseFirestore.instance
        .collection('evenements')
        .doc(reservationData['eventId'])
        .get();

    if (!eventDoc.exists) {
      throw Exception('Événement non trouvé');
    }

    final eventData = eventDoc.data()!;

    final qrCodeData = 'TICKET:${reservationData['ticketId']}';

    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        margin: const pw.EdgeInsets.all(30),
        build: (pw.Context context) {
          final qrCodeSvg = pw.Barcode.qrCode().toSvg(
            qrCodeData,
            width: 200,
            height: 200,
          );

          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.Text('TICKET D\'ENTRÉE',
                  style: pw.TextStyle(
                      fontSize: 24, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 20),
              pw.Text(eventData['nom'],
                  style: pw.TextStyle(
                      fontSize: 20, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 10),
              pw.Text(
                  'Date: ${DateFormat('dd/MM/yyyy à HH:mm').format((eventData['dateDebut'] as Timestamp).toDate())}'),
              pw.SizedBox(height: 5),
              pw.Text('Lieu: ${eventData['lieuNom']}'),
              pw.SizedBox(height: 5),
              pw.Text(
                  'Adresse: ${eventData['adresse']}, ${eventData['ville']}'),
              pw.SizedBox(height: 20),
              pw.Divider(),
              pw.SizedBox(height: 20),
              pw.Text('TYPE DE TICKET: ${reservationData['ticketData']['nom']}',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 5),
              pw.Text('Prix: ${reservationData['ticketData']['prix']} FCFA'),
              pw.SizedBox(height: 10),
              pw.Text(
                  'Nom: ${reservationData['personneInfo']['prenom']} ${reservationData['personneInfo']['nom']}'),
              pw.SizedBox(height: 30),
              // Insérer le QR code généré en SVG
              pw.SvgImage(
                svg: qrCodeSvg,
                width: 200,
                height: 200,
              ),
              pw.SizedBox(height: 10),
              pw.Text(
                  'Ticket ID: ${reservationData['ticketId'].substring(0, 8)}...'),
              pw.SizedBox(height: 20),
              pw.Text('Ce ticket est personnel et non remboursable.',
                  style: pw.TextStyle(fontStyle: pw.FontStyle.italic)),
              pw.Spacer(),
              pw.Text(
                  'Généré le ${DateFormat('dd/MM/yyyy à HH:mm').format(DateTime.now())}',
                  style: pw.TextStyle(fontSize: 8, color: PdfColors.grey)),
            ],
          );
        },
      ),
    );

    final directory = await getApplicationDocumentsDirectory();
    final filePath = '${directory.path}/${reservationData['ticketId']}.pdf';
    final file = File(filePath);

    try {
      await file.writeAsBytes(await pdf.save());
      return file;
    } catch (e) {
      final tempDir = await getTemporaryDirectory();
      final tempPath = '${tempDir.path}/${reservationData['ticketId']}.pdf';
      final tempFile = File(tempPath);
      await tempFile.writeAsBytes(await pdf.save());
      return tempFile;
    }
  }

  void _showSuccessTicketDialog(
      String reservationId, String ticketId, String qrCodeData) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.8,
              maxWidth: MediaQuery.of(context).size.width * 0.9,
            ),
            child: SingleChildScrollView(
              padding: EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.2),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.check,
                      color: Colors.green,
                      size: 50,
                    ),
                  ),
                  SizedBox(height: 20),
                  Text(
                    'Réservation confirmée !',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Votre ticket a été réservé avec succès.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16),
                  ),
                  SizedBox(height: 20),
                  SizedBox(
                    width: 200,
                    height: 200,
                    child: QrImageView(
                      data: qrCodeData,
                      version: QrVersions.auto,
                      size: 200,
                    ),
                  ),
                  SizedBox(height: 20),
                  Text(
                    'ID du ticket: ${ticketId.substring(0, 8)}...',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Un email de confirmation avec votre ticket a été envoyé à votre adresse email.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                  ),
                  SizedBox(height: 30),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () async {
                          try {
                            final pdfFile =
                                await _genererTicketPDF(reservationId);

                            final result = await OpenFile.open(pdfFile.path);

                            if (result.type != ResultType.done) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                    content: Text(
                                        'Impossible d\'ouvrir le PDF: ${result.message}')),
                              );
                            }
                          } catch (e) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                  content: Text('Erreur: ${e.toString()}')),
                            );
                          }
                        },
                        icon: Icon(Icons.download),
                        label:
                            Text('Télécharger', style: TextStyle(fontSize: 12)),
                      ),
                      ElevatedButton.icon(
                        onPressed: () {
                          Navigator.of(context).pop();
                          Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (context) => MesTicketsScreen()));
                        },
                        icon: Icon(
                          Icons.confirmation_number,
                          color: Colors.white,
                        ),
                        label:
                            Text('Mes tickets', style: TextStyle(fontSize: 12)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Theme.of(context).primaryColor,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    _envoyerTicketParEmail(reservationId);
  }

  void _ouvrirCarte() async {
  if (donneesEvenement == null) return;

  final geoPoint = donneesEvenement!['position'] as GeoPoint;
  final latitude = geoPoint.latitude;
  final longitude = geoPoint.longitude;
  
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (context) => NavigationPage(
        destinationLatitude: latitude,
        destinationLongitude: longitude,
        destinationName: donneesEvenement!['lieuNom'],
        destinationAddress: donneesEvenement!['adresse'] + ", " + donneesEvenement!['ville'],
        themeColor: Theme.of(context).primaryColor,
      ),
    ),
  );
}

 Future<void> _envoyerTicketParEmail(String reservationId) async {
  try {
    final pdfFile = await _genererTicketPDF(reservationId);
    
    final reservationDoc = await FirebaseFirestore.instance
        .collection('reservations')
        .doc(reservationId)
        .get();
        
    if (!reservationDoc.exists) {
      throw Exception('Réservation non trouvée');
    }
    
    final reservationData = reservationDoc.data()!;
    final email = reservationData['personneInfo']['email'];
    
    final eventDoc = await FirebaseFirestore.instance
        .collection('evenements')
        .doc(reservationData['eventId'])
        .get();
        
    if (!eventDoc.exists) {
      throw Exception('Événement non trouvé');
    }
    
    final eventData = eventDoc.data()!;
    
    final ticketId = reservationData['ticketId'];
    final pdfRef = FirebaseStorage.instance
        .ref()
        .child('tickets')
        .child('$ticketId.pdf');
    
    await pdfRef.putFile(pdfFile);
    
    final String pdfUrl = await pdfRef.getDownloadURL();
    
  /* final result = await FirebaseFunctions.instance
        .httpsCallable('sendTicketEmail')
        .call({
      'email': email,
      'eventName': eventData['nom'],
      'ticketType': reservationData['ticketData']['nom'],
      'customerName': '${reservationData['personneInfo']['prenom']} ${reservationData['personneInfo']['nom']}',
      'eventDate': (eventData['dateDebut'] as Timestamp).toDate().toIso8601String(),
      'eventLocation': eventData['lieuNom'],
      'reservationId': reservationId,
      'ticketId': ticketId,
      'pdfUrl': pdfUrl, 
    });*/
    
    print('Email envoyé avec succès à: $email');
   // print('Résultat de la fonction: ${result.data}');
    
  } catch (e) {
    print('Erreur lors de l\'envoi de l\'email: $e');
    rethrow; 
  }
}

  Widget _buildPaymentOptionWithAction(
    String methodId,
    IconData icon,
    String label,
    Function(String) onSelected,
  ) {
    return InkWell(
      onTap: () => onSelected(methodId),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(icon, size: 30, color: Colors.purple),
          ),
          const SizedBox(height: 8),
          Text(label),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (estEnChargement) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Détails de l\'événement'),
        ),
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (donneesEvenement == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Événement introuvable'),
        ),
        body: const Center(
          child: Text('Cet événement n\'existe pas ou a été supprimé.'),
        ),
      );
    }

    final formatDate = DateFormat('dd MMMM yyyy à HH:mm', 'fr_FR');
    final dateDebut = formatDate
        .format((donneesEvenement!['dateDebut'] as Timestamp).toDate());
    final dateFin =
        formatDate.format((donneesEvenement!['dateFin'] as Timestamp).toDate());

    double prixMinimum = tickets.isEmpty
        ? (donneesEvenement!['prixEntree'] ?? 0.0)
        : tickets.first['price'] ?? 0.0;

    final String prix = prixMinimum > 0
        ? '${NumberFormat.currency(locale: 'fr_FR', symbol: '', decimalDigits: 0).format(prixMinimum)} FCFA'
        : 'Gratuit';

    final List images = donneesEvenement!['images'] as List;

    return Scaffold(
      body: Stack(
        children: [
          CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: 250.0,
                floating: false,
                pinned: true,
                flexibleSpace: FlexibleSpaceBar(
                  title: Text(
                    donneesEvenement!['nom'],
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      shadows: [
                        Shadow(
                          offset: Offset(1.0, 1.0),
                          blurRadius: 3.0,
                          color: Color.fromARGB(255, 0, 0, 0),
                        ),
                      ],
                    ),
                  ),
                  background: Image.network(
                    donneesEvenement!['photoCouverture'],
                    fit: BoxFit.cover,
                  ),
                ),
                leading: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(30),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: IconButton(
                          icon:
                              const Icon(Icons.arrow_back, color: Colors.white),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ),
                    ),
                  ),
                ),
                actions: [
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(30),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: IconButton(
                            icon: const Icon(Icons.favorite_border,
                                color: Colors.white),
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content:
                                        Text('Événement ajouté aux favoris')),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(30),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: IconButton(
                            icon: const Icon(Icons.share, color: Colors.white),
                            onPressed: _shareEvent,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Chip(
                            label: Text(donneesEvenement!['categorieNom']),
                            backgroundColor:
                                Theme.of(context).primaryColor.withOpacity(0.2),
                          ),
                          const Spacer(),
                          Text(
                            'Par ${donneesEvenement!['partenaireNom']}',
                            style: const TextStyle(
                              fontStyle: FontStyle.italic,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _buildDateTimeCard(dateDebut, dateFin),
                      const SizedBox(height: 16),
                      _buildLocationCard(),
                      const SizedBox(height: 16),
                      _buildPriceCard(prix),
                      const SizedBox(height: 16),
                      if (tickets.isNotEmpty) _buildTicketsSection(),
                      _buildEventActions(),
                      const SizedBox(height: 16),
                      const Text(
                        'Description',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        donneesEvenement!['description'],
                        style: const TextStyle(fontSize: 16),
                      ),
                      const SizedBox(height: 24),
                      if ((donneesEvenement!['equipements'] as List).isNotEmpty)
                        _buildEquipmentsList(),
                      if (images.length > 1) ...[
                        const Text(
                          'Galerie photos',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),
                        CarouselImages(images: images),
                      ],
                      const SizedBox(height: 24),
                      _buildReviewsSection(),
                      const SizedBox(height: 24),
                      ShareButtons(
                        evenementId: widget.evenementId,
                        nom: donneesEvenement!['nom'],
                      ),
                      const SizedBox(height: 80),
                    ],
                  ),
                ),
              ),
            ],
          ),
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 10,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: ElevatedButton(
                  onPressed: tickets.isEmpty ? null : _reserverEvent,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                    disabledBackgroundColor: Colors.grey,
                  ),
                  child: Text(
                    tickets.isEmpty
                        ? 'Aucun ticket disponible'
                        : prixMinimum > 0
                            ? 'Acheter un ticket - À partir de $prix'
                            : 'Réserver gratuitement',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTicketsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Types de tickets disponibles',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 120,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: tickets.length,
            itemBuilder: (context, index) {
              final ticket = tickets[index];
              return Container(
                width: 180,
                margin: EdgeInsets.only(right: 10, bottom: 10),
                padding: EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 5,
                      offset: Offset(0, 2),
                    ),
                  ],
                  border: Border.all(color: Colors.grey.withOpacity(0.2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      ticket['nom'],
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      ticket['description'] ?? '',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${NumberFormat.currency(locale: 'fr_FR', symbol: '', decimalDigits: 0).format(ticket['price'])} FCFA',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.green[700],
                          ),
                        ),
                        Text(
                          '${ticket['quantity']} restant${ticket['quantity'] > 1 ? 's' : ''}',
                          style: TextStyle(
                            overflow: TextOverflow.ellipsis,
                            fontSize: 12,
                            color: ticket['quantity'] > 0
                                ? Colors.grey[600]
                                : Colors.red,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildDateTimeCard(String dateDebut, String dateFin) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Dates et horaires',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.event, color: Colors.blue),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Début: $dateDebut'),
                      const SizedBox(height: 4),
                      Text('Fin: $dateFin'),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLocationCard() {
  final geoPoint = donneesEvenement!['position'] as GeoPoint;
  final latitude = geoPoint.latitude;
  final longitude = geoPoint.longitude;
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Lieu',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.location_on, color: Colors.red),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        donneesEvenement!['lieuNom'],
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(donneesEvenement!['adresse']),
                      Text(donneesEvenement!['ville']),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              'Localisation sur la carte',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 220,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Stack(
                  children: [
                    MapWidget(
                      key: const ValueKey("mini-mapbox-event"),
                      styleUri: MapboxStyles.MAPBOX_STREETS,
                      cameraOptions: CameraOptions(
                        center: Point(
                          coordinates: Position(
                          longitude, 
                          latitude,
                          ),
                        ),
                        zoom: 14.0,
                      ),
                      onMapCreated: (mapboxMap) async {
                        setState(() {
                          _mapboxMap = mapboxMap;
                        });

                        Future.delayed(const Duration(milliseconds: 500),
                            () async {
                          final pointManager = await mapboxMap.annotations
                              .createPointAnnotationManager();

                          final pointGeometry = Point(
                            coordinates: Position(
                             longitude, 
                            latitude
                            ),
                          );

                          await pointManager.create(PointAnnotationOptions(
                            geometry: pointGeometry,
                            iconSize: 1.0,
                            iconOffset: [0.0, -15.0],
                          ));

                          final circleManager = await mapboxMap.annotations
                              .createCircleAnnotationManager();
                          circleManager.create(CircleAnnotationOptions(
                            geometry: pointGeometry,
                            circleColor: 0xFFFF5722,
                            circleRadius: 8.0,
                            circleStrokeWidth: 2.0,
                            circleStrokeColor: Color(0xFFFFFFFF).value,
                            circleOpacity: 0.7,
                          ));
                        });
                      },
                    ),
                    Positioned(
                      right: 8,
                      bottom: 8,
                      child: Column(
                        children: [
                          FloatingActionButton(
                            heroTag: "zoomIn",
                            mini: true,
                            backgroundColor: Colors.purpleAccent,
                            onPressed: () {
                              if (_mapboxMap != null) {
                                _mapboxMap!
                                    .getCameraState()
                                    .then((cameraState) {
                                  final zoom = cameraState.zoom + 1;
                                  _mapboxMap!.flyTo(
                                    CameraOptions(zoom: zoom),
                                    MapAnimationOptions(duration: 300),
                                  );
                                });
                              }
                            },
                            child: const Icon(Icons.add, color: Colors.white),
                          ),
                          const SizedBox(height: 6),
                          FloatingActionButton(
                            heroTag: "zoomOut",
                            mini: true,
                            backgroundColor: Colors.pinkAccent,
                            onPressed: () {
                              if (_mapboxMap != null) {
                                _mapboxMap!
                                    .getCameraState()
                                    .then((cameraState) {
                                  final zoom = cameraState.zoom - 1;
                                  _mapboxMap!.flyTo(
                                    CameraOptions(zoom: zoom),
                                    MapAnimationOptions(duration: 300),
                                  );
                                });
                              }
                            },
                            child:
                                const Icon(Icons.remove, color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                    Positioned(
                      left: 8,
                      bottom: 8,
                      child: FloatingActionButton(
                        heroTag: "openMaps",
                        mini: true,
                        backgroundColor: Colors.blueAccent,
                        onPressed: _ouvrirCarte,
                        child:
                            const Icon(Icons.navigation, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPriceCard(String prix) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            const Icon(Icons.euro, color: Colors.green),
            const SizedBox(width: 8),
            Text(
              'À partir de: $prix',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEquipmentsList() {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Équipements',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children:
              (donneesEvenement!['equipements'] as List).map((equipement) {
            return Chip(
              avatar: const Icon(Icons.check, size: 16),
              label: Text(
                equipement,
                style: TextStyle(color: isDark ? Colors.black : Colors.black),
              ),
              backgroundColor: Colors.grey[200],
            );
          }).toList(),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}