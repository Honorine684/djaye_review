import 'package:djaye_plus/notification/notifications_push.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminNotificationScreen extends StatefulWidget {
  const AdminNotificationScreen({super.key});

  @override
  _AdminNotificationScreenState createState() => _AdminNotificationScreenState();
}

class _AdminNotificationScreenState extends State<AdminNotificationScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _bodyController = TextEditingController();
  bool _isSending = false;
  int _selectedPartnerCount = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Envoyer une notification'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Titre de la notification',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Veuillez entrer un titre';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _bodyController,
                decoration: const InputDecoration(
                  labelText: 'Message',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Veuillez entrer un message';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),
              const Text(
                'Destinataires :',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 8),
              const Text('Tous les partenaires', style: TextStyle(color: Colors.grey)),
              const Divider(),
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('users')
                      .where('role', isEqualTo: 'partenaire')
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final partners = snapshot.data!.docs;

                    return ListView.builder(
                      itemCount: partners.length,
                      itemBuilder: (context, index) {
                        final partner = partners[index];
                        final data = partner.data() as Map<String, dynamic>;

                        return CheckboxListTile(
                          title: Text(data['email'] ?? 'Pas d\'email'),
                          subtitle: Text(data['nom'] ?? 'Anonyme'),
                          value: data['selected'] ?? false,
                          onChanged: (bool? value) {
                            setState(() {
                              _selectedPartnerCount += value! ? 1 : -1;
                            });
                          },
                        );
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _isSending ? null : _sendNotifications,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _isSending
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text('Envoyer ($_selectedPartnerCount partenaires)'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _sendNotifications() async {
  if (!_formKey.currentState!.validate()) return;

  setState(() => _isSending = true);

  try {
    final notificationService = await PushNotification.initialize(); 
    
    final partners = await FirebaseFirestore.instance
        .collection('users')
        .where('role', isEqualTo: 'partenaire')
        .where('selected', isEqualTo: true)
        .get();

    for (final partner in partners.docs) {
      await notificationService.sendNotificationWithPayload(
        receiverId: partner.id,
        title: _titleController.text,
        body: _bodyController.text,
        payload: {
          'type': 'admin_notification',
          'timestamp': DateTime.now().toIso8601String(),
        },
      );
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Notifications envoyées avec succès!')),
    );
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Erreur: ${e.toString()}')),
    );
  } finally {
    setState(() => _isSending = false);
  }
}

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }
}