import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class EventScannerScreen extends StatefulWidget {
  const EventScannerScreen({super.key});

  @override
  _EventScannerScreenState createState() => _EventScannerScreenState();
}

class _EventScannerScreenState extends State<EventScannerScreen> {
  bool isLoadingEvents = true;
  List<DocumentSnapshot> userEvents = [];
  String? eventsErrorMessage;
  
  String? selectedEventId;
  String? selectedEventName;
  final MobileScannerController scannerController = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  bool isVerifying = false;
  Map<String, dynamic>? ticketInfo;
  String? scanErrorMessage;
  bool flashOn = false;
  int totalScanned = 0;
  int validTickets = 0;
  int invalidTickets = 0;

  @override
  void initState() {
    super.initState();
    _loadUserEvents();
  }

  @override
  void dispose() {
    scannerController.dispose();
    super.dispose();
  }

  Future<void> _loadUserEvents() async {
    setState(() {
      isLoadingEvents = true;
      eventsErrorMessage = null;
    });

    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) {
        setState(() {
          eventsErrorMessage = "Vous devez être connecté pour accéder à cette fonctionnalité";
          isLoadingEvents = false;
        });
        return;
      }

      final eventsQuery = await FirebaseFirestore.instance
          .collection('evenements')
          .where('partenaireId', isEqualTo: userId)
          .orderBy('dateDebut', descending: true)
          .get();

      setState(() {
        userEvents = eventsQuery.docs;
        isLoadingEvents = false;
      });
    } catch (e) {
      setState(() {
        eventsErrorMessage = "Erreur lors du chargement des événements: ${e.toString()}";
        isLoadingEvents = false;
      });
    }
  }

  void _selectEvent(String eventId, String eventName) {
    setState(() {
      selectedEventId = eventId;
      selectedEventName = eventName;
      ticketInfo = null;
      scanErrorMessage = null;
    });
    scannerController.start();
  }

  void _unselectEvent() {
    setState(() {
      selectedEventId = null;
      selectedEventName = null;
      ticketInfo = null;
      scanErrorMessage = null;
    });
    scannerController.stop();
  }

  void _toggleFlash() async {
    try {
      flashOn = !flashOn;
      await scannerController.toggleTorch();
      setState(() {});
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Impossible de contrôler le flash')),
      );
    }
  }

  void _showScanStats() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Statistiques de scan'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildStatRow('Total scanné', totalScanned, Colors.blue),
            SizedBox(height: 12),
            _buildStatRow('Tickets valides', validTickets, Colors.green),
            SizedBox(height: 8),
            _buildStatRow('Tickets invalides', invalidTickets, Colors.red),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Fermer'),
          ),
        ],
      ),
    );
  }

  Widget _buildStatRow(String label, int value, Color color) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: color.withOpacity(0.2),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            '$value',
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _verifierTicket(String? qrData) async {
    if (qrData == null) {
      setState(() {
        isVerifying = false;
        scanErrorMessage = 'QR code invalide';
        invalidTickets++;
        totalScanned++;
      });
      return;
    }

    try {
      final Map<String, dynamic> qrInfo = jsonDecode(qrData);

      if (qrInfo['eventId'] != selectedEventId) {
        setState(() {
          isVerifying = false;
          scanErrorMessage = 'Ce ticket est pour un autre événement';
          invalidTickets++;
          totalScanned++;
        });
        return;
      }

      final reservationDoc = await FirebaseFirestore.instance
          .collection('reservations')
          .doc(qrInfo['reservationId'])
          .get();

      if (!reservationDoc.exists) {
        setState(() {
          isVerifying = false;
          scanErrorMessage = 'Ticket non trouvé dans la base de données';
          invalidTickets++;
          totalScanned++;
        });
        return;
      }

      final reservationData = reservationDoc.data()!;

      if (reservationData['dateUtilisation'] != null) {
        final dateUtilisation = (reservationData['dateUtilisation'] as Timestamp).toDate();

        setState(() {
          isVerifying = false;
          scanErrorMessage = 'Ce ticket a déjà été utilisé le ${DateFormat('dd/MM/yyyy à HH:mm').format(dateUtilisation)}';
          invalidTickets++;
          totalScanned++;
        });
        return;
      }

      if (reservationData['status'] != 'paid') {
        setState(() {
          isVerifying = false;
          scanErrorMessage = 'Ce ticket n\'a pas été payé';
          invalidTickets++;
          totalScanned++;
        });
        return;
      }

      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(reservationData['userId'])
          .get();

      await FirebaseFirestore.instance
          .collection('reservations')
          .doc(qrInfo['reservationId'])
          .update({
        'dateUtilisation': FieldValue.serverTimestamp(),
        'status': 'used'
      });

      setState(() {
        isVerifying = false;
        ticketInfo = {
          ...reservationData,
          'userData': userDoc.exists ? userDoc.data() : null,
          'validated': true,
          'validationTime': DateTime.now(),
        };
        validTickets++;
        totalScanned++;
      });

      SystemSound.play(SystemSoundType.click);
      HapticFeedback.mediumImpact();

    } catch (e) {
      setState(() {
        isVerifying = false;
        scanErrorMessage = 'Erreur: ${e.toString()}';
        invalidTickets++;
        totalScanned++;
      });
    }
  }

  void _onDetect(BarcodeCapture capture) {
    final code = capture.barcodes.firstOrNull?.rawValue;
    if (code == null || isVerifying) return;

    setState(() {
      isVerifying = true;
      ticketInfo = null;
      scanErrorMessage = null;
    });

    HapticFeedback.mediumImpact();
    scannerController.stop();
    _verifierTicket(code);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: selectedEventId == null 
            ? Text('Mes événements')
            : Text('Scanner: ${selectedEventName ?? "Événement"}'),
        actions: [
          if (selectedEventId != null) ...[
            IconButton(
              icon: Icon(Icons.analytics_outlined),
              onPressed: _showScanStats,
            ),
            IconButton(
              icon: Icon(flashOn ? Icons.flash_on : Icons.flash_off),
              onPressed: _toggleFlash,
            ),
          ],
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: _loadUserEvents,
          ),
        ],
      ),
      body: selectedEventId == null 
          ? _buildEventSelectionView() 
          : _buildScannerView(),
    );
  }

  Widget _buildEventSelectionView() {
    return isLoadingEvents
        ? Center(child: CircularProgressIndicator())
        : eventsErrorMessage != null
            ? _buildEventsErrorView()
            : userEvents.isEmpty
                ? _buildEmptyEventsView()
                : _buildEventsList();
  }

  Widget _buildEventsErrorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 60, color: Colors.red),
            SizedBox(height: 16),
            Text(
              eventsErrorMessage!,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16),
            ),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: _loadUserEvents,
              child: Text('Réessayer'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyEventsView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.event_busy, size: 60, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'Vous n\'avez pas encore créé d\'événements',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEventsList() {
    return ListView.builder(
      padding: EdgeInsets.all(12),
      itemCount: userEvents.length,
      itemBuilder: (context, index) {
        final eventData = userEvents[index].data() as Map<String, dynamic>;
        final eventId = userEvents[index].id;
        final DateTime dateDebut = (eventData['dateDebut'] as Timestamp).toDate();
        final bool isActive = dateDebut.isAfter(DateTime.now().subtract(Duration(days: 7)));

        return Card(
          margin: EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: isActive ? Colors.blue.shade300 : Colors.grey.shade300,
              width: 1,
            ),
          ),
          child: InkWell(
            onTap: isActive
                ? () => _selectEvent(eventId, eventData['nom'] ?? 'Événement')
                : null,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    eventData['nom'] ?? 'Sans titre',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.calendar_today, size: 16, color: Colors.grey[600]),
                      SizedBox(width: 6),
                      Text(
                        DateFormat('dd/MM/yyyy').format(dateDebut),
                        style: TextStyle(color: Colors.grey[700]),
                      ),
                    ],
                  ),
                  SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.location_on, size: 16, color: Colors.grey[600]),
                      SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          eventData['lieuNom'] ?? 'Lieu non spécifié',
                          style: TextStyle(color: Colors.grey[700]),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: EdgeInsets.symmetric(vertical: 6, horizontal: 10),
                          decoration: BoxDecoration(
                            color: isActive ? Colors.green.withOpacity(0.1) : Colors.grey.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            isActive ? 'Actif' : 'Passé',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: isActive ? Colors.green : Colors.grey,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 12),
                      if (isActive)
                        ElevatedButton.icon(
                          icon: Icon(Icons.qr_code_scanner, size: 18,color: Colors.white,),
                          label: Text('Scanner'),
                          onPressed: () => _selectEvent(eventId, eventData['nom'] ?? 'Événement'),
                          style: ElevatedButton.styleFrom(
                            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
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
  }

  Widget _buildScannerView() {
    return SafeArea(
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.all(16),
            color: Theme.of(context).primaryColor,
            width: double.infinity,
            child: Row(
              children: [
                IconButton(
                  icon: Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: _unselectEvent,
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        selectedEventName ?? 'Événement',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'Scanner les tickets pour valider l\'entrée',
                        style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 14),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          Expanded(
            flex: 4,
            child: ClipRRect(
              child: Stack(
                children: [
                  MobileScanner(
                    controller: scannerController,
                    onDetect: _onDetect,
                  ),
                  Center(
                    child: Container(
                      width: 250,
                      height: 250,
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: Colors.white,
                          width: 2.0,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Opacity(
                        opacity: 0.2,
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (isVerifying)
                    Center(
                      child: Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.5),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Center(
                          child: CircularProgressIndicator(
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          
          Expanded(
            flex: 2,
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.2),
                    spreadRadius: 1,
                    blurRadius: 5,
                    offset: Offset(0, -2),
                  ),
                ],
              ),
              child: AnimatedSwitcher(
                duration: Duration(milliseconds: 300),
                child: isVerifying
                    ? _buildVerifyingInfo()
                    : ticketInfo != null
                        ? _buildTicketInfoCard()
                        : scanErrorMessage != null
                            ? _buildErrorCard()
                            : _buildDefaultInfo(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVerifyingInfo() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 40,
            height: 40,
            child: CircularProgressIndicator(),
          ),
          SizedBox(height: 16),
          Text(
            'Vérification en cours...',
            style: TextStyle(fontSize: 16),
          ),
        ],
      ),
    );
  }

  Widget _buildDefaultInfo() {
    return Center(
      child: SingleChildScrollView(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.qr_code_scanner, size: 50, color: Colors.grey[400]),
            SizedBox(height: 16),
            Text(
              'Scannez le QR code d\'un ticket',
              style: TextStyle(fontSize: 16, color: Colors.grey[700]),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 8),
            Text(
              'Positionnez le QR code dans le cadre',
              style: TextStyle(fontSize: 14, color: Colors.grey[500]),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTicketInfoCard() {
    final personneInfo = ticketInfo!['personneInfo'] ?? {'prenom': 'Non spécifié', 'nom': 'Non spécifié'};
    final ticketData = ticketInfo!['ticketData'] ?? {'nom': 'Ticket standard', 'prix': 0};

    return SingleChildScrollView(
      child: Card(
        margin: EdgeInsets.zero,
        color: Colors.green.withOpacity(0.2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.green, width: 2),
        ),
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  CircleAvatar(backgroundColor: Colors.green, child: Icon(Icons.check, color: Colors.white, size: 20)),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Ticket Valide!',
                      style: TextStyle(color: Colors.green, fontSize: 18, fontWeight: FontWeight.bold),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 16),
              Row(
                children: [
                  Icon(Icons.person, size: 16, color: Colors.grey[700]),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${personneInfo['prenom']} ${personneInfo['nom']}',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 4),
              Row(
                children: [
                  Icon(Icons.confirmation_number, size: 16, color: Colors.grey[700]),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      ticketData['nom'],
                      style: TextStyle(fontWeight: FontWeight.w500),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 4),
              Row(
                children: [
                  Icon(Icons.monetization_on, size: 16, color: Colors.grey[700]),
                  SizedBox(width: 8),
                  Text(
                    ticketData['prix'] > 0 ? '${ticketData['prix']} FCFA' : 'Gratuit',
                    style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green),
                  ),
                ],
              ),
              SizedBox(height: 16),
              Center(
                child: ElevatedButton.icon(
                  icon: Icon(Icons.qr_code_scanner),
                  label: Text('Scanner un autre ticket'),
                  onPressed: () {
                    setState(() {
                      ticketInfo = null;
                    });
                    scannerController.start();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorCard() {
    return SingleChildScrollView(
      child: Card(
        margin: EdgeInsets.zero,
        color: Colors.red.withOpacity(0.2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.red, width: 2),
        ),
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  CircleAvatar(backgroundColor: Colors.red, child: Icon(Icons.close, color: Colors.white, size: 20)),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Ticket non valide',
                      style: TextStyle(color: Colors.red, fontSize: 18, fontWeight: FontWeight.bold),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 16),
              Text(
                scanErrorMessage!,
                style: TextStyle(fontSize: 16),
              ),
              SizedBox(height: 16),
              Center(
                child: ElevatedButton.icon(
                  icon: Icon(Icons.refresh),
                  label: Text('Scanner un autre ticket'),
                  onPressed: () {
                    setState(() {
                      scanErrorMessage = null;
                    });
                    scannerController.start();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}