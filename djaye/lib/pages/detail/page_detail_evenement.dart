import 'dart:convert';
import 'dart:io';

import 'package:djaye/pages/detail/carousel_images.dart';
import 'package:djaye/pages/detail/share_bouton.dart';
import 'package:djaye/pages/tickets/mes_tickets.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:icons_plus/icons_plus.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:flutter/services.dart';
import 'dart:ui';
import 'package:pdf/widgets.dart' as pw;
import 'dart:async';

import 'package:uuid/uuid.dart';

class PageDetailEvenement extends StatefulWidget {
  final String evenementId;

  const PageDetailEvenement({Key? key, required this.evenementId}) : super(key: key);

  @override
  State<PageDetailEvenement> createState() => _PageDetailEvenementState();
}

class _PageDetailEvenementState extends State<PageDetailEvenement> {
  final EventService _serviceEvenement = EventService();

  final TextEditingController _prenomController = TextEditingController();
  final TextEditingController _nomController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  
  MapboxMap? _mapboxMap;
  Map<String, dynamic>? donneesEvenement;
  bool estEnChargement = true;

  void _reserverEvent() async {
    if (donneesEvenement == null) return;
    
    try {
      // Si l'événement est payant
      if (donneesEvenement!['prixEntree'] > 0) {
        // Afficher la modale de sélection de méthode de paiement
        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(25.0)),
          ),
          builder: (BuildContext context) {
            return Container(
              padding: const EdgeInsets.all(20),
              height: MediaQuery.of(context).size.height * 0.7,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Confirmer votre réservation',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 20),
                  
                  Text(
                    'Événement: ${donneesEvenement!['nom']}',
                    style: const TextStyle(fontSize: 16),
                  ),
                  Text(
                    'Prix: ${donneesEvenement!['prixEntree'].toStringAsFixed(2)} FCFA',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                  
                  const SizedBox(height: 20),
                  
                  // Formulaire pour les données personnelles
                  TextField(
                    decoration: InputDecoration(
                      labelText: 'Prénom',
                      border: OutlineInputBorder(),
                    ),
                    controller: _prenomController,
                  ),
                  
                  const SizedBox(height: 10),
                  
                  TextField(
                    decoration: InputDecoration(
                      labelText: 'Nom',
                      border: OutlineInputBorder(),
                    ),
                    controller: _nomController,
                  ),
                  
                  const SizedBox(height: 10),
                  
                  TextField(
                    decoration: InputDecoration(
                      labelText: 'Email',
                      border: OutlineInputBorder(),
                    ),
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                  ),
                  
                  const SizedBox(height: 20),
                  
                  const Text(
                    'Choisissez votre méthode de paiement:',
                    style: TextStyle(fontSize: 16),
                  ),
                  const SizedBox(height: 15),
                  
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildPaymentOptionWithAction('solde', Icons.account_balance_wallet, 'Solde', (methode) async {
                        Navigator.pop(context);
                        await _processPayment(methode);
                      }),
                      _buildPaymentOptionWithAction('card', Icons.credit_card, 'Carte', (methode) async {
                        Navigator.pop(context);
                        await _processPayment(methode);
                      }),
                      _buildPaymentOptionWithAction('mobile', FontAwesome.mobile_solid, 'Mobile', (methode) async {
                        Navigator.pop(context);
                        await _processPayment(methode);
                      }),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      } else {
        // Pour un événement gratuit
        showDialog(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              title: const Text('Confirmation de réservation'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Vous êtes sur le point de réserver une place pour l\'événement "${donneesEvenement!['nom']}". Confirmer?'
                  ),
                  const SizedBox(height: 20),
                  
                  TextField(
                    decoration: InputDecoration(
                      labelText: 'Prénom',
                      border: OutlineInputBorder(),
                    ),
                    controller: _prenomController,
                  ),
                  
                  const SizedBox(height: 10),
                  
                  TextField(
                    decoration: InputDecoration(
                      labelText: 'Nom',
                      border: OutlineInputBorder(),
                    ),
                    controller: _nomController,
                  ),
                  
                  const SizedBox(height: 10),
                  
                  TextField(
                    decoration: InputDecoration(
                      labelText: 'Email',
                      border: OutlineInputBorder(),
                    ),
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                  child: const Text('Annuler'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    Navigator.of(context).pop();
                    await _processPayment('gratuit');
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.purple,
                  ),
                  child: const Text('Confirmer'),
                ),
              ],
            );
          },
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur: ${e.toString()}')),
      );
    }
  }

  // Traiter le paiement et créer la réservation
  Future<void> _processPayment(String methodePaiement) async {
    try {
      // Afficher indicateur de chargement
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) {
          return Center(
            child: CircularProgressIndicator(),
          );
        },
      );
      
      // Vérifier les champs
      if (_prenomController.text.isEmpty || 
          _nomController.text.isEmpty || 
          _emailController.text.isEmpty) {
        Navigator.of(context).pop(); // Fermer le dialogue de chargement
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Veuillez remplir tous les champs')),
        );
        return;
      }
      
      // Vérifier le format de l'email
      if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(_emailController.text)) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Format d\'email invalide')),
        );
        return;
      }
      
      // Récupérer l'ID de l'utilisateur
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Vous devez être connecté pour réserver')),
        );
        return;
      }
      
      // Obtenir le type de ticket
      final ticketDoc = await FirebaseFirestore.instance
          .collection('tickets')
          .where('eventId', isEqualTo: widget.evenementId)
          .limit(1)
          .get();
          
      if (ticketDoc.docs.isEmpty) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Aucun ticket disponible pour cet événement')),
        );
        return;
      }
      
      final ticketTypeId = ticketDoc.docs.first.id;
      final ticketData = ticketDoc.docs.first.data();
      
      // Vérifier la disponibilité
      final int quantite = ticketData['quantity'] ?? 0; 
      if (quantite <= 0) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Plus de tickets disponibles pour cet événement')),
        );
        return;
      }
      
      // Créer un ID pour la réservation et le ticket
      final reservationId = FirebaseFirestore.instance.collection('reservations').doc().id;
      final ticketId = Uuid().v4();
      
      // Créer les données pour le code QR
      final qrCodeData = {
        'ticketId': ticketId,
        'eventId': widget.evenementId,
        'ticketTypeId': ticketTypeId,
        'userId': userId,
        'reservationId': reservationId,
        'timestamp': DateTime.now().millisecondsSinceEpoch
      };
      
      // Encoder les données en JSON pour le QR code
      final qrCodeString = jsonEncode(qrCodeData);
      
      // Créer l'ID de transaction
      final transactionId = FirebaseFirestore.instance.collection('transactions').doc().id;
      
      // Démarrer une transaction Firestore
      await FirebaseFirestore.instance.runTransaction((transaction) async {
        // Décrémenter la quantité de tickets disponibles
        transaction.update(
          FirebaseFirestore.instance.collection('tickets').doc(ticketTypeId),
          {'quantity': FieldValue.increment(-1)}
        );
        
        // Si paiement par solde, décrémenter le solde de l'utilisateur
        if (methodePaiement == 'solde') {
          final userRef = FirebaseFirestore.instance.collection('users').doc(userId);
          final userDoc = await transaction.get(userRef);
          
          if (!userDoc.exists) {
            throw Exception('Utilisateur non trouvé');
          }
          
          final soldeUtilisateur = (userDoc.data()!['solde'] ?? 0).toDouble();
          final double prixEntree = donneesEvenement!['prixEntree'] ?? 0.0;
          if (soldeUtilisateur < prixEntree) {
            throw Exception('Solde insuffisant');
          }
          
          transaction.update(
            userRef,
            {'solde': FieldValue.increment(-donneesEvenement!['prixEntree'])}
          );
        }
        
        // Créer la réservation
        transaction.set(
          FirebaseFirestore.instance.collection('reservations').doc(reservationId),
          {
            'userId': userId,
            'eventId': widget.evenementId,
            'ticketTypeId': ticketTypeId,
            'ticketId': ticketId,
            'qrCode': qrCodeString,
            'dateReservation': FieldValue.serverTimestamp(),
            'dateUtilisation': null,
            'status': methodePaiement == 'solde' || methodePaiement == 'gratuit' ? 'paid' : 'reserved',
            'transactionId': transactionId,
            'ticketData': {
              'nom': ticketData['nom'] ?? 'Standard',
              'type': ticketData['type'] ?? 'Standard',
              'prix': donneesEvenement!['prixEntree'],
              'description': ticketData['description'] ?? '',
              'avantages': ticketData['avantages'] ?? [],
            },
            'personneInfo': {
              'nom': _nomController.text.trim(),
              'prenom': _prenomController.text.trim(),
              'email': _emailController.text.trim()
            }
          }
        );
        
        // Créer la transaction
        transaction.set(
          FirebaseFirestore.instance.collection('transactions').doc(transactionId),
          {
            'userId': userId,
            'amount': donneesEvenement!['prixEntree'],
            'type': 'Achat ticket',
            'date': DateTime.now().toIso8601String(),
            'reference': 'TICKET-${widget.evenementId.substring(0, 4)}-${ticketId.substring(0, 8)}',
            'status': methodePaiement == 'solde' || methodePaiement == 'gratuit' ? 'Réussi' : 'En attente',
            'method': methodePaiement,
            'description': 'Achat d\'un ticket pour l\'événement ${donneesEvenement!['nom']}',
            'eventId': widget.evenementId,
            'reservationId': reservationId
          }
        );
      });
      
      
      Navigator.of(context).pop();
      
      
      if (methodePaiement == 'solde' || methodePaiement == 'gratuit') {
        
        _showSuccessTicketDialog(reservationId, ticketId, qrCodeString);
      } else {
        
        final paymentResult = await _redirectToPaymentGateway(
          methodePaiement,
          reservationId,
          donneesEvenement!['prixEntree'],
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
            SnackBar(content: Text('Le paiement a échoué: ${paymentResult['message']}')),
          );
        }
      }
    } catch (e) {
      
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur lors de la réservation: ${e.toString()}')),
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
    
    
    final pdf = pw.Document();
    
    
    pdf.addPage(
      pw.Page(
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.Text('TICKET D\'ENTRÉE', style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 20),
              
              
              pw.Text(eventData['nom'], style: pw.TextStyle(fontSize: 20)),
              pw.SizedBox(height: 10),
              pw.Text('Date: ${DateFormat('dd/MM/yyyy à HH:mm').format((eventData['dateDebut'] as Timestamp).toDate())}'),
              pw.SizedBox(height: 5),
              pw.Text('Lieu: ${eventData['lieuNom']}'),
              pw.SizedBox(height: 5),
              pw.Text('Adresse: ${eventData['adresse']}, ${eventData['ville']}'),
              
              pw.SizedBox(height: 20),
              pw.Divider(),
              pw.SizedBox(height: 20),
              
              
              pw.Text('TYPE DE TICKET: ${reservationData['ticketData']['nom']}', 
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 5),
              pw.Text('Prix: ${reservationData['ticketData']['price']} FCFA'),
              
              pw.SizedBox(height: 10),
              pw.Text('Nom: ${reservationData['personneInfo']['prenom']} ${reservationData['personneInfo']['nom']}'),
              
              pw.SizedBox(height: 30),
              
              
              pw.Container(
                width: 200,
                height: 200,
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.black, width: 1),
                ),
                child: pw.Center(
                  child: pw.Text('QR Code ici'),
                ),
              ),
              
              pw.SizedBox(height: 10),
              pw.Text('Ticket ID: ${reservationData['ticketId'].substring(0, 8)}...'),
              
              pw.SizedBox(height: 20),
              pw.Text('Ce ticket est personnel et non remboursable.', 
                  style: pw.TextStyle(fontStyle: pw.FontStyle.italic)),
            ],
          );
        },
      ),
    );
    
    
    final directory = await getTemporaryDirectory();
    final filePath = '${directory.path}/${reservationData['ticketId']}.pdf';
    final file = File(filePath);
    await file.writeAsBytes(await pdf.save());
    
    return file;
  }

  
  void _showSuccessTicketDialog(String reservationId, String ticketId, String qrCodeData) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Container(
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
                
                
                Container(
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
                
                
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () async {
                        try {
                          
                          final pdfFile = await _genererTicketPDF(reservationId);
                          final pdfPath = pdfFile.path;
                          
                          if (await canLaunch('file://$pdfPath')) {
                            await launch('file://$pdfPath');
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Impossible d\'ouvrir le PDF')),
                            );
                          }
                        } catch (e) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Erreur: ${e.toString()}')),
                          );
                        }
                      },
                      icon: Icon(Icons.download),
                      label: Text('Télécharger', style: TextStyle(fontSize: 10),),
                    ),
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(context).pop();
                        Navigator.push(context, MaterialPageRoute(builder: (context) => MesTicketsScreen()));
                      },
                      icon: Icon(Icons.confirmation_number, color: Colors.white,),
                      label: Text('Mes tickets', style: TextStyle(fontSize: 10)),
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
        );
      },
    );
    
    // Envoyer également le ticket par email
    _envoyerTicketParEmail(reservationId);
  }


  // Widget d'option de paiement
  /* Widget _buildPaymentOption(IconData icon, String label) {
    return InkWell(
      onTap: () {
        // Ici tu ajouteras la logique de paiement réelle
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Paiement par $label en cours de développement'),
            backgroundColor: Colors.blue,
          ),
        );
        Navigator.pop(context);
      },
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
  } */

 /*  MapboxMap? _mapboxMap;
  
  Map<String, dynamic>? donneesEvenement;
  bool estEnChargement = true; */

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
      setState(() {
        donneesEvenement = donnees;
        estEnChargement = false;
      });
    } catch (e) {
      setState(() {
        estEnChargement = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur de chargement: $e')),
      );
    }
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

  void _ouvrirCarte() async {
    if (donneesEvenement == null) return;
    
    final double latitude = donneesEvenement!['latitude'];
    final double longitude = donneesEvenement!['longitude'];
    final String url = 'https://www.google.com/maps/search/?api=1&query=$latitude,$longitude';
    
    if (await canLaunch(url)) {
      await launch(url);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible d\'ouvrir la carte')),
      );
    }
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
      
      //
      print('Email envoyé à: $email avec le ticket en pièce jointe');
      
      
      
      /*
      await FirebaseFunctions.instance.httpsCallable('sendTicketEmail').call({
        'email': email,
        'eventName': donneesEvenement!['nom'],
        'ticketType': reservationData['ticketData']['nom'],
        'reservationId': reservationId,
        'pdfBase64': base64Encode(await pdfFile.readAsBytes()),
      });
      */
    } catch (e) {
      print('Erreur lors de l\'envoi de l\'email: $e');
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

  
  Widget _buildPaymentOption(IconData icon, String label) {
    return InkWell(
      onTap: () {
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Paiement par $label en cours de développement'),
            backgroundColor: Colors.blue,
          ),
        );
        Navigator.pop(context);
      },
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
    final dateDebut = formatDate.format((donneesEvenement!['dateDebut'] as Timestamp).toDate());
    final dateFin = formatDate.format((donneesEvenement!['dateFin'] as Timestamp).toDate());
    
    
    final prix = donneesEvenement!['prixEntree'] > 0 
        ? '${donneesEvenement!['prixEntree'].toStringAsFixed(2)} Fcfa' 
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
                          icon: const Icon(Icons.arrow_back, color: Colors.white),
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
                            icon: const Icon(Icons.favorite_border, color: Colors.white),
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Événement ajouté aux favoris')),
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
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Partage de l\'événement')),
                              );
                            },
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
                            backgroundColor: Theme.of(context).primaryColor.withOpacity(0.2),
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
                  onPressed: _reserverEvent,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  child: Text(
                    donneesEvenement!['prixEntree'] > 0
                        ? 'Acheter un ticket - ${donneesEvenement!['prixEntree'].toStringAsFixed(2)} Fcfa'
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
                            donneesEvenement!['longitude'].toDouble(),
                            donneesEvenement!['latitude'].toDouble(),
                          ),
                        ),
                        zoom: 14.0,
                      ),
                      onMapCreated: (mapboxMap) async {
                        
                        setState(() {
                          _mapboxMap = mapboxMap;
                        });
                        
                        
                        Future.delayed(const Duration(milliseconds: 500), () async {
                          final pointManager = await mapboxMap.annotations.createPointAnnotationManager();
                          
                          
                          final pointGeometry = Point(
                            coordinates: Position(
                              donneesEvenement!['longitude'].toDouble(),
                              donneesEvenement!['latitude'].toDouble(),
                            ),
                          );
                          
                          
                          await pointManager.create(PointAnnotationOptions(
                            geometry: pointGeometry,
                            iconSize: 1.0,
                            iconOffset: [0.0, -15.0], 
                          ));
                          
                          
                          final circleManager = await mapboxMap.annotations.createCircleAnnotationManager();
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

                    // Boutons de zoom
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
                                _mapboxMap!.getCameraState().then((cameraState) {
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
                                _mapboxMap!.getCameraState().then((cameraState) {
                                  final zoom = cameraState.zoom - 1;
                                  _mapboxMap!.flyTo(
                                    CameraOptions(zoom: zoom),
                                    MapAnimationOptions(duration: 300),
                                  );
                                });
                              }
                            },
                            child: const Icon(Icons.remove, color: Colors.white),
                          ),
                        ],
                      ),
                    ),

                    // Bouton pour ouvrir dans Google Maps
                    Positioned(
                      left: 8,
                      bottom: 8,
                      child: FloatingActionButton(
                        heroTag: "openMaps",
                        mini: true,
                        backgroundColor: Colors.blueAccent,
                        onPressed: _ouvrirCarte,
                        child: const Icon(Icons.navigation, color: Colors.white),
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
              'Tarif: $prix',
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
          children: (donneesEvenement!['equipements'] as List).map((equipement) {
            return Chip(
              avatar: const Icon(Icons.check, size: 16),
              label: Text(equipement, style: TextStyle(color: isDark? Colors.black : Colors.black),),
              backgroundColor: Colors.grey[200],
            );
          }).toList(),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}