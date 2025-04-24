import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';


class CreateTicketScreen extends StatefulWidget {
  final String eventId;

    final String? ticketId;
  final Map<String, dynamic>? initialData;

  const CreateTicketScreen({
    super.key,
    required this.eventId,
    this.ticketId,
    this.initialData,
  });
  

  @override
  _CreateTicketScreenState createState() => _CreateTicketScreenState();
}

class _CreateTicketScreenState extends State<CreateTicketScreen> {
  final _formKey = GlobalKey<FormState>();
  final _perkController = TextEditingController();
  final _firestore = FirebaseFirestore.instance;

  String _name = '';
  String _type = 'standard';
  double _price = 0;
  String _description = '';
  int _quantity = 100;
  DateTime _salesStart = DateTime.now();
  DateTime _salesEnd = DateTime.now().add(Duration(days: 30));
  List<String> _perks = [];
    @override
  void initState() {
    super.initState();
    if (widget.initialData != null) {
      _loadInitialData();
    }
  }

  void _loadInitialData() {
    final data = widget.initialData!;
    setState(() {
      _name = data['nom'] ?? '';
      _type = data['type'] ?? 'standard';
      _price = data['price']?.toDouble() ?? 0;
      _description = data['description'] ?? '';
      _quantity = data['quantity'] ?? 100;
      _salesStart = (data['dateDebutVente'] as Timestamp).toDate();
      _salesEnd = (data['dateFinVente'] as Timestamp).toDate();
      _perks = List<String>.from(data['avantages'] ?? []);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Nouveau Ticket'),
        actions: [
          IconButton(
            icon: Icon(Icons.save),
            onPressed: _saveTicket,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildBasicInfoSection(),
              SizedBox(height: 24),
              _buildSalesInfoSection(),
              SizedBox(height: 24),
              _buildPerksSection(),
              SizedBox(height: 24),
              TextButton(
                onPressed:() {
                  _showPreview();
                }, 
                child: Text("Prévisualiser"))


            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBasicInfoSection() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Informations de base',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            SizedBox(height: 16),
            TextFormField(
              decoration: InputDecoration(
                labelText: 'Nom du ticket',
                border: OutlineInputBorder(),
              ),
              validator: (value) => value?.isEmpty ?? true ? 'Champ requis' : null,
              onSaved: (value) => _name = value ?? '',
            ),
            SizedBox(height: 16),
            DropdownButtonFormField<String>(
              decoration: InputDecoration(
                labelText: 'Type de ticket',
                border: OutlineInputBorder(),
              ),
              value: _type,
              items: [
                DropdownMenuItem(value: 'standard', child: Text('Standard')),
                DropdownMenuItem(value: 'vip', child: Text('VIP')),
                DropdownMenuItem(value: 'early_bird', child: Text('Early Bird')),
                DropdownMenuItem(value: 'group', child: Text('Groupe')),
              ],
              onChanged: (value) => setState(() => _type = value ?? 'standard'),
            ),
            SizedBox(height: 16),
            TextFormField(
              decoration: InputDecoration(
                labelText: 'Prix',
                prefixText: 'fcfa',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.numberWithOptions(decimal: true),
              validator: (value) {
                if (value?.isEmpty ?? true) return 'Champ requis';
                if (double.tryParse(value!) == null) return 'Nombre invalide';
                return null;
              },
              onSaved: (value) => _price = double.parse(value ?? '0'),
            ),
            SizedBox(height: 16),
            TextFormField(
              decoration: InputDecoration(
                labelText: 'Description',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
              validator: (value) => value?.isEmpty ?? true ? 'Champ requis' : null,
              onSaved: (value) => _description = value ?? '',
            ),
            
          ],
        ),
      ),
      
    );
  }

  Widget _buildSalesInfoSection() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ventes',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            SizedBox(height: 16),
            TextFormField(
              decoration: InputDecoration(
                labelText: 'Quantité disponible',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
              initialValue: _quantity.toString(),
              validator: (value) {
                if (value?.isEmpty ?? true) return 'Champ requis';
                if (int.tryParse(value!) == null) return 'Nombre invalide';
                return null;
              },
              onSaved: (value) => _quantity = int.parse(value ?? '0'),
            ),
            SizedBox(height: 16),
           _buildDatePicker(
            label: 'Début des ventes',
            initialDate: _salesStart,
            onDateSelected: (date) => setState(() => _salesStart = date),
            validator: (date) => date.isBefore(DateTime.now())
                ? 'Doit être dans le futur'
                : null,
          ),
          SizedBox(height: 16),
          _buildDatePicker(
            label: 'Fin des ventes',
            initialDate: _salesEnd,
            onDateSelected: (date) => setState(() => _salesEnd = date),
            validator: (date) => date.isBefore(_salesStart)
                ? 'Doit être après le début'
                : null,
          ),
        ]),
      ),
    );
  }

  Widget _buildDatePicker({
    required String label,
    required DateTime initialDate,
    required Function(DateTime) onDateSelected, required String? Function(dynamic date) validator,
  }) {
    return InkWell(
      onTap: () async {
        final date = await showDatePicker(
          context: context,
          initialDate: initialDate,
          firstDate: DateTime.now(),
          lastDate: DateTime(2100),
        );
        if (date != null) {
          onDateSelected(date);
        }
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
           Text(DateFormat('dd/MM/yyyy').format(initialDate)),
            Icon(Icons.calendar_today),
          ],
        ),
      ),
    );
  }

  Widget _buildPerksSection() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Avantages',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            SizedBox(height: 8),
            Text(
              'Listez les avantages inclus avec ce ticket',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _perkController,
                    decoration: InputDecoration(
                      labelText: 'Ajouter un avantage',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.add),
                  onPressed: () {
                    if (_perkController.text.isNotEmpty) {
                      setState(() {
                        _perks.add(_perkController.text);
                        _perkController.clear();
                      });
                    }
                  },
                ),
              ],
            ),
            SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _perks.map((perk) => Chip(
                label: Text(perk),
                deleteIcon: Icon(Icons.close, size: 18),
                onDeleted: () => setState(() => _perks.remove(perk)),
              )).toList(),
            ),
          ],
        ),
      ),
    );
  }


Future<void> _saveTicket() async {
  if (_formKey.currentState?.validate() ?? false) {
    _formKey.currentState?.save();

    final ticket = Ticket(
      eventId: widget.eventId,
      nom: _name,
      type: _type,
      prix: _price,
      description: _description,
      quantite: _quantity,
      dateDebutVente: _salesStart,
      dateFinVente: _salesEnd,
      avantages: _perks,
    );

    try {
      final batch = _firestore.batch();

      final ticketRef = widget.ticketId != null
          ? _firestore.collection('tickets').doc(widget.ticketId)
          : _firestore.collection('tickets').doc();

      widget.ticketId != null
          ? batch.update(ticketRef, ticket.toMap())
          : batch.set(ticketRef, ticket.toMap());

      final eventRef = _firestore.collection('evenements').doc(widget.eventId);
      batch.update(eventRef, {
        'disponibiliteTicket': 'disponible',
        'lastUpdate': FieldValue.serverTimestamp(),
      });

      await batch.commit();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.ticketId != null 
              ? '🎫 Ticket mis à jour avec succès' 
              : '🎫 Ticket créé avec succès'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Erreur: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}

void _showPreview() {
  if (_formKey.currentState?.validate() ?? false) {
    _formKey.currentState?.save();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Aperçu du ticket'),
        content: SingleChildScrollView(
          child: Column(
            children: [
              _buildTicketPreview(),
              SizedBox(height: 20),
              Text(
                'Ceci est un aperçu de ce que verront les participants',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            child: Text('Fermer'),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}

Widget _buildTicketPreview() {
  return Container(
    width: double.infinity,
    padding: EdgeInsets.all(16),
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.indigo.shade400,
          Colors.tealAccent.shade400,
        ],
      ),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _name.toUpperCase(),
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: 8),
        Text(
          '${_price.toStringAsFixed(2)} €',
          style: TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: 16),
        Text(
          _description,
          style: TextStyle(
            color: Colors.white.withOpacity(0.9),
          ),
        ),
        SizedBox(height: 16),
        if (_perks.isNotEmpty) ...[
          Divider(color: Colors.white.withOpacity(0.3)),
          Text(
            'AVANTAGES INCLUS:',
            style: TextStyle(
              color: Colors.white,
              fontSize: 12,
            ),
          ),
          SizedBox(height: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: _perks
                .map((perk) => Text(
                      '• $perk',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.9),
                      ),
                    ))
                .toList(),
          ),
        ],
      ],
    ),
  );
}

}