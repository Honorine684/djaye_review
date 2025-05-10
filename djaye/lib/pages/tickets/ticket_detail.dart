import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:pdf/widgets.dart' as pw;


class TicketDetailScreen extends StatelessWidget {
  final String reservationId;
  
  const TicketDetailScreen({super.key, required this.reservationId});
  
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
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Détails du ticket'),
      ),
      body: FutureBuilder<DocumentSnapshot>(
        future: FirebaseFirestore.instance
            .collection('reservations')
            .doc(reservationId)
            .get(),
        builder: (context, reservationSnapshot) {
          if (!reservationSnapshot.hasData) {
            return Center(child: CircularProgressIndicator());
          }
          
          if (!reservationSnapshot.data!.exists) {
            return Center(child: Text('Ticket non trouvé'));
          }
          
          final reservationData = reservationSnapshot.data!.data() as Map<String, dynamic>;
          final eventId = reservationData['eventId'];
          
          return FutureBuilder<DocumentSnapshot>(
            future: FirebaseFirestore.instance
                .collection('evenements')
                .doc(eventId)
                .get(),
            builder: (context, eventSnapshot) {
              if (!eventSnapshot.hasData) {
                return Center(child: CircularProgressIndicator());
              }
              
              final eventData = eventSnapshot.data!.data() as Map<String, dynamic>?;
              if (eventData == null) {
                return Center(child: Text('Événement non trouvé'));
              }
              
              
              final dateEvent = (eventData['dateDebut'] as Timestamp).toDate();
              final dateReservation = reservationData['dateReservation'] != null
                  ? (reservationData['dateReservation'] as Timestamp).toDate()
                  : DateTime.now();
              
              final isUsed = reservationData['status'] == 'used';
              final bool isExpired = dateEvent.isBefore(DateTime.now().subtract(Duration(hours: 6)));
              
              return SingleChildScrollView(
                child: Column(
                  children: [
                    
                    Container(
                      height: 200,
                      decoration: BoxDecoration(
                        image: DecorationImage(
                          image: NetworkImage(eventData['photoCouverture'] ?? ''),
                          fit: BoxFit.cover,
                          colorFilter: isUsed || isExpired
                              ? ColorFilter.mode(
                                  Colors.grey.withOpacity(0.7),
                                  BlendMode.saturation,
                                )
                              : null,
                        ),
                      ),
                    ),
                    
                    
                    Container(
                      padding: EdgeInsets.all(16),
                      color: Theme.of(context).primaryColor,
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  eventData['nom'] ?? 'Événement',
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  DateFormat('EEEE d MMMM yyyy à HH:mm', 'fr_FR').format(dateEvent),
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.9),
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: isUsed 
                                  ? Colors.grey 
                                  : isExpired 
                                      ? Colors.red 
                                      : Colors.green,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              isUsed 
                                  ? 'Utilisé' 
                                  : isExpired 
                                      ? 'Expiré' 
                                      : 'Valide',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    
                    
                    Container(
                      padding: EdgeInsets.all(24),
                      child: Column(
                        children: [
                          Text(
                            'Scannez ce QR Code à l\'entrée',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: isUsed || isExpired ? Colors.grey : null,
                            ),
                          ),
                          SizedBox(height: 20),
                          
                          Container(
                            width: 250,
                            height: 250,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isUsed 
                                    ? Colors.grey 
                                    : isExpired 
                                        ? Colors.red 
                                        : Theme.of(context).primaryColor,
                                width: 2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.1),
                                  blurRadius: 10,
                                  offset: Offset(0, 5),
                                ),
                              ],
                            ),
                            padding: EdgeInsets.all(20),
                            child: QrImageView(
                              data: reservationData['qrCode'],
                              version: QrVersions.auto,
                              size: 200,
                              embeddedImage: AssetImage('assets/images/logo.png'),
                              embeddedImageStyle: QrEmbeddedImageStyle(
                                size: Size(40, 40),
                              ),
                              foregroundColor: isUsed || isExpired 
                                  ? Colors.grey 
                                  : Colors.black,
                            ),
                          ),
                          
                          SizedBox(height: 16),
                          
                          Text(
                            'Ticket ID: ${reservationData['ticketId'].substring(0, 8)}...',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: isUsed || isExpired ? Colors.grey : null,
                            ),
                          ),
                          Text(
                            'Réservation du ${DateFormat('dd/MM/yyyy').format(dateReservation)}',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                    
                    
                    Container(
                      padding: EdgeInsets.all(16),
                      margin: EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Type de ticket',
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                reservationData['ticketData']['nom'] ?? 'Standard',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          Divider(height: 24),
                          
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Prix',
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                reservationData['ticketData']['prix'] > 0
                                    ? '${reservationData['ticketData']['prix']} FCFA'
                                    : 'Gratuit',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: reservationData['ticketData']['prix'] > 0
                                      ? Colors.green
                                      : Colors.blue,
                                ),
                              ),
                            ],
                          ),
                          Divider(height: 24),
                          
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Lieu',
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 14,
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  eventData['lieuNom'] ?? 'Non précisé',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                  textAlign: TextAlign.right,
                                ),
                              ),
                            ],
                          ),
                          Divider(height: 24),
                          
                          Text(
                            'Réservé pour',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 14,
                            ),
                          ),
                          SizedBox(height: 8),
                          
                          Text(
                            '${reservationData['personneInfo']['prenom']} ${reservationData['personneInfo']['nom']}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          Text(
                            reservationData['personneInfo']['email'] ?? '',
                            style: TextStyle(
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                    
                    SizedBox(height: 24),
                    
                    
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          Expanded(
                            child:                       OutlinedButton.icon(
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
                          ),
                          SizedBox(width: 12),
                          /*Expanded(
                            child: ElevatedButton.icon(
                              onPressed: isUsed || isExpired ? null : () {
                                // Partager le ticket (par exemple via le PDF)
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Partage du ticket à implémenter')),
                                );
                              },
                              icon: Icon(Icons.share),
                              label: Text('Partager'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Theme.of(context).primaryColor,
                                foregroundColor: Colors.white,
                                disabledBackgroundColor: Colors.grey[300],
                              ),
                            ),
                          ),*/
                        ],
                      ),
                    ),
                    
                    SizedBox(height: 30),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}