import 'package:djaye_pro/chats/discussions_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter_feather_icons/flutter_feather_icons.dart';
import 'package:url_launcher/url_launcher.dart';

class HelpCenterScreen extends StatelessWidget {
  const HelpCenterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Centre d\'Aide', style: TextStyle(fontWeight: FontWeight.bold)),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Comment pouvons-nous vous aider?', 
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
            SizedBox(height: 20),
            
            // Section Contact Direct
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(FeatherIcons.mail, color: Colors.blue),
                      title: Text('Contact par Email'),
                      subtitle: Text('djayeheva@gmail.com'),
                      onTap: () => _launchEmail(),
                    ),
                    Divider(),
                    ListTile(
                      leading: Icon(FeatherIcons.phone, color: Colors.green),
                      title: Text('Appeler le Support'),
                      subtitle: Text('+229 01 43 50 57 91'),
                      onTap: () => _launchPhoneCall(),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 25),
            
            Text('FAQ', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            SizedBox(height: 10),
            ..._buildFaqItems(context),
            SizedBox(height: 25),
            
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: Icon(FeatherIcons.messageSquare,color: Colors.white,),
                
                label: Text('Ouvrir le Chat avec l\'Admin', style: TextStyle(fontSize: 16)),
                style: ElevatedButton.styleFrom(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () => _openChat(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildFaqItems(BuildContext context) {
    final faqs = [
      {
        'question': 'Comment ajouter un nouvel événement?',
        'answer': 'Cliquez sur le menu flottant puis sur "Ajouter un évenement".Remplissez les détails et soumettez pour approbation.'
      },
      {
        'question': 'Comment modifier les horaires de mon lieu?',
        'answer': 'Dans la page de votre lieu, cliquez sur "Modifier" puis ajustez les horaires dans la section dédiée.'
      },
      {
        'question': 'Quand serai-je payé pour les réservations?',
        'answer': 'Les paiements sont automatiques. Vous receverez votre argent immédiatement après réservation d\'un de vos tickets'
      },
    ];

    return faqs.map((faq) => Padding(
      padding: EdgeInsets.only(bottom: 10),
      child: ExpansionTile(
        title: Text(faq['question']!, style: TextStyle(fontWeight: FontWeight.w500)),
        children: [Padding(
          padding: EdgeInsets.all(16),
          child: Text(faq['answer']!),
        )],
      ),
    )).toList();
  }

Future<void> _launchEmail() async {
  final Uri emailLaunchUri = Uri(
    scheme: 'mailto',
    path: 'djayeheva@gmail.com',
    queryParameters: {
      'subject': "Demande d'assistance - Prestataire djaye_pro",
      'body': "Bonjour,Je vous contacte concernant...",
    },
  );

  String emailUrl = emailLaunchUri.toString();
  
  if (await canLaunch(emailUrl)) {
    await launch(emailUrl);
  } else {
    throw 'Impossible d\'ouvrir l\'application email';
  }
}

Future<void> _launchPhoneCall() async {
  const phoneNumber = 'tel:+229 0143505791'; 
  if (await canLaunch(phoneNumber)) {
    await launch(phoneNumber);
  } else {
    throw 'Impossible d\'ouvrir l\'application téléphone';
  }
}

  void _openChat(BuildContext context) {
    Navigator.push(context, MaterialPageRoute(builder: (context) => PartnerAdminChatScreen()));
  }
}