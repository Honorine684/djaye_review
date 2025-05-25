import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';

class CommissionSettingsPage extends StatefulWidget {
  const CommissionSettingsPage({super.key});

  @override
  _CommissionSettingsPageState createState() => _CommissionSettingsPageState();
}

class _CommissionSettingsPageState extends State<CommissionSettingsPage> {
  final CommissionService _commissionService = CommissionService();
  final _formKey = GlobalKey<FormState>();

  late double _eventCommission;
  late double _placeCommission;
  late double _minEventCommission;
  late double _minPlaceCommission;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCommissionSettings();
  }

  Future<void> _loadCommissionSettings() async {
    try {
      final settings = await _commissionService.getCommissionSettings();
      setState(() {
        _eventCommission = settings['eventCommission'].toDouble();
        _placeCommission = settings['placeCommission'].toDouble();
        _minEventCommission = settings['minEventCommission'].toDouble();
        _minPlaceCommission = settings['minPlaceCommission'].toDouble();
        _isLoading = false;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur: ${e.toString()}')),
      );
    }
  }

  Future<void> _saveSettings() async {
    if (_formKey.currentState!.validate()) {
      try {
        await _commissionService.updateCommissions(
          eventCommission: _eventCommission,
          placeCommission: _placeCommission,
          minEventCommission: _minEventCommission,
          minPlaceCommission: _minPlaceCommission,
        );
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Paramètres sauvegardés avec succès!')),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: ${e.toString()}')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestion des Commissions'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildCommissionCard(
                title: 'Commission Événements',
                icon: Icons.event,
                color: Colors.blue,
                commission: _eventCommission,
                minCommission: _minEventCommission,
                onCommissionChanged: (value) => _eventCommission = value,
                onMinCommissionChanged: (value) => _minEventCommission = value,
              ),
              const SizedBox(height: 20),
              _buildCommissionCard(
                title: 'Commission Lieux',
                icon: Icons.place,
                color: Colors.green,
                commission: _placeCommission,
                minCommission: _minPlaceCommission,
                onCommissionChanged: (value) => _placeCommission = value,
                onMinCommissionChanged: (value) => _minPlaceCommission = value,
              ),
              const SizedBox(height: 30),
              Center(
                child: ElevatedButton(
                  onPressed: _saveSettings,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                  ),
                  child: const Text('Enregistrer les modifications'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCommissionCard({
    required String title,
    required IconData icon,
    required Color color,
    required double commission,
    required double minCommission,
    required ValueChanged<double> onCommissionChanged,
    required ValueChanged<double> onMinCommissionChanged,
  }) {
    final formatter = NumberFormat('#,##0.00', 'fr_FR');

    return Card(
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color),
                const SizedBox(width: 10),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            TextFormField(
              initialValue: commission.toString(),
              decoration: InputDecoration(
                labelText: 'Commission (%)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.percent),
                suffixText: '%',
              ),
              keyboardType: TextInputType.numberWithOptions(decimal: true),
              validator: (value) {
                if (value == null || value.isEmpty) return 'Veuillez entrer un pourcentage';
                final val = double.tryParse(value);
                if (val == null || val < 0) return 'Valeur invalide';
                return null;
              },
              onChanged: (value) {
                final val = double.tryParse(value);
                if (val != null) onCommissionChanged(val);
              },
            ),
            const SizedBox(height: 15),
            TextFormField(
              initialValue: formatter.format(minCommission),
              decoration: InputDecoration(
                labelText: 'Commission minimale',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.money),
                suffixText: 'FCFA',
              ),
              keyboardType: TextInputType.numberWithOptions(decimal: true),
              validator: (value) {
                if (value == null || value.isEmpty) return 'Veuillez entrer un montant';
                final val = double.tryParse(value.replaceAll(' ', ''));
                if (val == null || val < 0) return 'Montant invalide';
                return null;
              },
              onChanged: (value) {
                final val = double.tryParse(value.replaceAll(' ', ''));
                if (val != null) onMinCommissionChanged(val);
              },
            ),
            const SizedBox(height: 10),
            Text(
              'Exemple: Pour une réservation de 10,000 FCFA, la commission sera '
              '${formatter.format(10_000 * commission / 100)} FCFA '
              '(ou $minCommission FCFA si le calcul est inférieur)',
              style: TextStyle(color: Colors.grey[600], fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}