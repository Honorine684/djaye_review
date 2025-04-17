/*import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye_pro/components/scan_effect.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:qr_code_scanner/qr_code_scanner.dart';

class EventScannerScreen extends StatefulWidget {
  final String mode; // 'event', 'reservation' ou 'demo'

  const EventScannerScreen({required this.mode, Key? key}) : super(key: key);

  @override
  _EventScannerScreenState createState() => _EventScannerScreenState();
}

class _EventScannerScreenState extends State<EventScannerScreen> {
  final GlobalKey qrKey = GlobalKey();
  QRViewController? controller;
  bool _isProcessing = false;
  bool _isDemoMode = false;

  @override
  void initState() {
    super.initState();
    _isDemoMode = widget.mode == 'demo';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_getAppBarTitle()),
        actions: _isDemoMode ? [_buildDemoHelpButton()] : null,
      ),
      body: Column(
        children: [
          Expanded(
            flex: 5,
            child: QRView(
              key: qrKey,
              onQRViewCreated: _onQRViewCreated,
              overlay: QrScannerOverlayShape(
                borderColor: Theme.of(context).primaryColor,
                cutOutSize: MediaQuery.of(context).size.width * 0.7,
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: _isProcessing
                  ? CircularProgressIndicator()
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _getScanInstructions(),
                          style: TextStyle(fontSize: 16),
                        ),
                        SizedBox(height: 8),
                        Icon(
                          _getScanIcon(),
                          size: 30,
                        ),
                        if (_isDemoMode) ...[
                          SizedBox(height: 20),
                          _buildDemoButtons(),
                        ]
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  // Helper methods for UI
  String _getAppBarTitle() {
    return _isDemoMode 
      ? "Mode Démo - Scanner" 
      : widget.mode == 'event' 
        ? "Scanner ticket événement" 
        : "Scanner réservation";
  }

  String _getScanInstructions() {
    return _isDemoMode
      ? "Scannez ou utilisez les boutons de test"
      : widget.mode == 'event'
        ? "Scannez un ticket d'événement"
        : "Scannez un QR code de réservation";
  }

  IconData _getScanIcon() {
    return _isDemoMode
      ? Icons.bug_report
      : widget.mode == 'event'
        ? Icons.confirmation_number
        : Icons.table_restaurant;
  }

  Widget _buildDemoHelpButton() {
    return IconButton(
      icon: Icon(Icons.help_outline),
      onPressed: _showDemoInstructions,
    );
  }

  Widget _buildDemoButtons() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        ElevatedButton(
          onPressed: () => _processScan("TEST_SUCCESS"),
          child: Text('Simuler Succès'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.green,
            foregroundColor: Colors.white,
          ),
        ),
        SizedBox(width: 10),
        ElevatedButton(
          onPressed: () => _processScan("TEST_ERROR"),
          child: Text('Simuler Erreur'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.red,
            foregroundColor: Colors.white,
          ),
        ),
      ],
    );
  }

  void _showDemoInstructions() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text("Mode Démo - Instructions"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("1. Scannez un vrai QR code ou"),
            Text("2. Utilisez les boutons de test :"),
            SizedBox(height: 10),
            Row(
              children: [
                Icon(Icons.check_circle, color: Colors.green),
                SizedBox(width: 5),
                Text("Simule un scan réussi"),
              ],
            ),
            Row(
              children: [
                Icon(Icons.error, color: Colors.red),
                SizedBox(width: 5),
                Text("Simule un scan échoué"),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('OK'),
          ),
        ],
      ),
    );
  }

  // Scanner logic
  void _onQRViewCreated(QRViewController controller) {
    this.controller = controller;
    controller.scannedDataStream.listen((scanData) {
      if (_isProcessing) return;
      _processScan(scanData.code);
    });
  }

  Future<void> _processScan(String? qrData) async {
    try {
      if (qrData == null) {
        await _triggerErrorFeedback();
        throw "QR code invalide";
      }

      // Mode démo - simulation
      if (_isDemoMode) {
        if (qrData == "TEST_SUCCESS") {
          await _simulateSuccess();
          return;
        }
        if (qrData == "TEST_ERROR") {
          await _simulateError();
          return;
        }
      }

      // Validation réelle
      setState(() => _isProcessing = true);
      
      if (widget.mode == 'event') {
        final ticketData = await _validateEventTicket(qrData);
        await _showEventValidation(ticketData);
      } else {
        // Ajouter la logique pour les réservations ici
        throw "Fonctionnalité réservation à implémenter";
      }
    } catch (e) {
      await _triggerErrorFeedback(message: e.toString());
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
        controller?.resumeCamera();
      }
    }
  }

  // Firestore operations
  Future<Map<String, dynamic>> _validateEventTicket(String qrData) async {
    final doc = await FirebaseFirestore.instance
        .collection('tickets')
        .doc(qrData)
        .get();

    if (!doc.exists) throw "Ticket non trouvé";
    if (doc.data()?['isUsed'] == true) throw "Ticket déjà utilisé";

    await doc.reference.update({
      'isUsed': true,
      'usedAt': FieldValue.serverTimestamp(),
      'scannedBy': FirebaseAuth.instance.currentUser?.uid,
    });

    return doc.data()!;
  }

  // Feedback methods
  Future<void> _showEventValidation(Map<String, dynamic> ticket) async {
    await _triggerSuccessFeedback();
    
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text("Ticket Validé"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Événement: ${ticket['eventName']}"),
            SizedBox(height: 8),
            Text("Type: ${ticket['type']?.toUpperCase() ?? 'STANDARD'}"),
            if (ticket['type'] == 'vip') 
              Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text("✅ Accès VIP", style: TextStyle(color: Colors.amber)),
              ),
          ],
        ),
        actions: [
          TextButton(
            child: Text("OK"),
            onPressed: () => Navigator.pop(ctx),
          ),
        ],
      ),
    );
  }

  Future<void> _triggerSuccessFeedback() async {
    await Future.wait([
      ScanEffects.vibrate(Duration(milliseconds: 200)),
    ]);
    
    if (!_isDemoMode) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => Dialog(
          backgroundColor: Colors.transparent,
          child: ScanEffects.successAnimation(),
        ),
      );
      await Future.delayed(Duration(seconds: 2));
      Navigator.of(context).pop();
    }
    
    ScanEffects.showChicSnackbar(context, "Ticket validé avec succès !");
  }

  Future<void> _triggerErrorFeedback({String? message}) async {
    await Future.wait([
      ScanEffects.vibrate(Duration(milliseconds: 500)),
    ]);
    
    if (!_isDemoMode) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          content: ScanEffects.errorAnimation(),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('OK'),
            ),
          ],
        ),
      );
    }
    
    ScanEffects.showChicSnackbar(
      context, 
      message ?? "Erreur lors de la validation", 
      isError: true
    );
  }

  // Demo methods
  Future<void> _simulateSuccess() async {
    setState(() => _isProcessing = true);
    await _triggerSuccessFeedback();
    setState(() => _isProcessing = false);
  }

  Future<void> _simulateError() async {
    setState(() => _isProcessing = true);
    await _triggerErrorFeedback(message: "Ticket de démo invalide");
    setState(() => _isProcessing = false);
  }

  @override
  void dispose() {
    controller?.dispose();
    super.dispose();
  }
}*/