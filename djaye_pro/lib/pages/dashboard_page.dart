import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye_pro/pages/commandes_historique_page.dart';
import 'package:djaye_pro/pages/ma_fiche_page.dart';
import 'package:djaye_pro/pages/notifications_page.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter_speed_dial/flutter_speed_dial.dart'; 
import 'package:djaye_shared_services/djaye_shared_services.dart';


class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> with SingleTickerProviderStateMixin {
  final int _totalViews = 1420;
  final int _totalOrders = 86;
  final double _averageRating = 4.7;
  
  late TabController _tabController;
  final List<String> _tabTitles = ['Dashboard', 'Statistiques', 'Revenus'];
  
  final List<Map<String, dynamic>> _currentOrders = [
    {
      'id': '#12345',
      'client': 'Kokou Sabi',
      'date': DateTime.now().subtract(const Duration(hours: 3)),
      'amount': 45000,
      'status': 'En préparation',
    },
    {
      'id': '#12346',
      'client': 'Ayélé Adjavon',
      'date': DateTime.now().subtract(const Duration(hours: 5)),
      'amount': 75000,
      'status': 'En livraison',
    },
    {
      'id': '#12347',
      'client': 'Afiavi Tognon',
      'date': DateTime.now().subtract(const Duration(hours: 8)),
      'amount': 25000,
      'status': 'En préparation',
    },
    {
      'id': '#12348',
      'client': 'Koffi Agossou',
      'date': DateTime.now().subtract(const Duration(hours: 10)),
      'amount': 50000,
      'status': 'Prêt à expédier',
    },
    {
      'id': '#12349',
      'client': 'Abiba Zinsou',
      'date': DateTime.now().subtract(const Duration(hours: 24)),
      'amount': 92000,
      'status': 'En livraison',
    },
  ];

  String nom = '';
  String prenom = '';
  String email = '';
  String photoUrl = '';
  String phone = ''; 
  String website = ''; 
  String location = '';

  Future<void> _loadUserData() async {
    await getUserData();
    if (mounted) setState(() {});
  }

  Future<void> getUserData() async {
    try {
      final User? currentUser = Auth().currentUser;
      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser!.uid)
          .get();

      if (userDoc.exists) {
        setState(() {
          nom = userDoc.get('nom') ?? '';
          prenom = userDoc.get('prenom') ?? '';
          email = currentUser.email ?? '';
          photoUrl = userDoc.get('photo') ?? '';
          phone = userDoc.get('phone') ?? 'Non renseigné';
          website = userDoc.get('website') ?? 'Non renseigné';
          location = userDoc.get('location') ?? 'Non renseigné';
        });
      }
    } catch (e) {
      print("Erreur lors de la récupération de l'user: $e");
    }
  }
  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabTitles.length, vsync: this);
    _loadUserData();

  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }


  void _showAddPromoDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ajouter une promotion'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const TextField(
                decoration: InputDecoration(
                  labelText: 'Titre de la promotion',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              const TextField(
                decoration: InputDecoration(
                  labelText: 'Description',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Expanded(
                    child: TextField(
                      decoration: InputDecoration(
                        labelText: 'Réduction (%)',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      decoration: const InputDecoration(
                        labelText: 'Type',
                        border: OutlineInputBorder(),
                      ),
                      value: 'Pourcentage',
                      items: const [
                        DropdownMenuItem(
                          value: 'Pourcentage',
                          child: Text('Pourcentage'),
                        ),
                        DropdownMenuItem(
                          value: 'Montant fixe',
                          child: Text('Montant fixe'),
                        ),
                      ],
                      onChanged: (value) {},
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      decoration: const InputDecoration(
                        labelText: 'Date de début',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.calendar_today),
                      ),
                      readOnly: true,
                      initialValue: DateFormat('dd/MM/yyyy').format(DateTime.now()),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      decoration: const InputDecoration(
                        labelText: 'Date de fin',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.calendar_today),
                      ),
                      readOnly: true,
                      initialValue: DateFormat('dd/MM/yyyy').format(
                        DateTime.now().add(const Duration(days: 7)),
                    ),
                  ),
               ) ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Créer'),
          ),
        ],
      ),
    );
  }

  void _showAddLocationDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ajouter un lieu'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const TextField(
                decoration: InputDecoration(
                  labelText: 'Nom du lieu',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              const TextField(
                decoration: InputDecoration(
                  labelText: 'Adresse',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 16),
              const TextField(
                decoration: InputDecoration(
                  labelText: 'Description',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      decoration: const InputDecoration(
                        labelText: 'Latitude',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      decoration: const InputDecoration(
                        labelText: 'Longitude',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Ajouter'),
          ),
        ],
      ),
    );
  }

 /* void _showAddEventDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ajouter un événement'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const TextField(
                decoration: InputDecoration(
                  labelText: 'Titre de l\'événement',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              const TextField(
                decoration: InputDecoration(
                  labelText: 'Description',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      decoration: const InputDecoration(
                        labelText: 'Date',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.calendar_today),
                      ),
                      readOnly: true,
                      initialValue: DateFormat('dd/MM/yyyy').format(DateTime.now()),
                    )),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      decoration: const InputDecoration(
                        labelText: 'Heure',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.access_time),
                      ),
                      readOnly: true,
                      initialValue: DateFormat('HH:mm').format(DateTime.now()),
                    ),
                  ),
              ])],
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(
                  labelText: 'Lieu',
                  border: OutlineInputBorder(),
                ),
                value: 'Choisir un lieu',
                items: [
                  'Choisir un lieu',
                  'Restaurant Le Délice',
                  'Salle des fêtes',
                  'Plage de Lomé'
                ].map((String value) {
                  return DropdownMenuItem<String>(
                    value: value,
                    child: Text(value),
                  );
                }).toList(),
                onChanged: (value) {},
              ),
        
          ),
        ),
    actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Créer'),
          ),
        ],
      );
    
  }*/

  @override
  Widget build(BuildContext context) {
    final hour = DateTime.now().hour;
    String greeting;
    
    if (hour < 12) {
      greeting = 'Bonjour';
    } else if (hour < 18) {
      greeting = 'Bon après-midi';
    } else {
      greeting = 'Bonsoir';
    }

    final screenSize = MediaQuery.of(context).size;
    final isSmallScreen = screenSize.width < 600;
    final isMediumScreen = screenSize.width >= 600 && screenSize.width < 900;
    
    return DefaultTabController(
      length: _tabTitles.length,
      child: Scaffold(
        
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: const Text('Djaye Pro'),
          actions: [
            IconButton(
              icon: const Icon(Icons.notifications),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const NotificationsPage()),
                );
              },
              tooltip: 'Notifications',
            ),
        
          ],
          bottom: TabBar(
            controller: _tabController,
            tabs: _tabTitles.map((title) => Tab(text: title)).toList(),
            indicatorColor: Theme.of(context).primaryColor,
            labelColor: Theme.of(context).primaryColor,
            unselectedLabelColor: Colors.grey,
          ),
        ),
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildDashboardTab(isSmallScreen, isMediumScreen, greeting),
            
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.bar_chart,
                    size: 100,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Statistiques détaillées',
                    style: TextStyle(
                      fontSize: 20,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: () {},
                    child: const Text('Générer un rapport'),
                  ),
                ],
              ),
            ),
            
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.monetization_on,
                    size: 100,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Aperçu des revenus',
                    style: TextStyle(
                      fontSize: 20,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: () {},
                    child: const Text('Voir le détail'),
                  ),
                ],
              ),
            ),
          ],
        ),
        floatingActionButton: SpeedDial(
          animatedIcon: AnimatedIcons.menu_close,
          animatedIconTheme: const IconThemeData(size: 22.0),
          backgroundColor: Theme.of(context).primaryColor,
          foregroundColor: Colors.white,
          visible: true,
          curve: Curves.bounceIn,
          overlayColor: Colors.black,
          overlayOpacity: 0.5,
          tooltip: 'Actions rapides',
          elevation: 8.0,
          shape: const CircleBorder(),
          children: [
            SpeedDialChild(
              child: const Icon(Icons.add_location),
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
              label: 'Ajouter un lieu',
              labelStyle: const TextStyle(fontSize: 16.0),
              onTap: _showAddLocationDialog,
            ),
            SpeedDialChild(
              child: const Icon(Icons.event),
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
              label: 'Ajouter un événement',
              labelStyle: const TextStyle(fontSize: 16.0),
              onTap: (){},
            ),
            SpeedDialChild(
              child: const Icon(Icons.local_offer),
              backgroundColor: Colors.purple,
              foregroundColor: Colors.white,
              label: 'Nouvelle promotion',
              labelStyle: const TextStyle(fontSize: 16.0),
              onTap: _showAddPromoDialog,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDashboardTab(bool isSmallScreen, bool isMediumScreen, String greeting) {
    return RefreshIndicator(
      onRefresh: () async {
        await Future.delayed(const Duration(seconds: 1));
      },
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: EdgeInsets.all(isSmallScreen ? 12.0 : 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildWelcomeSection(isSmallScreen, greeting),
                  
                  SizedBox(height: isSmallScreen ? 16 : 24),
                  
                  _buildInfoCardsSection(isSmallScreen, isMediumScreen),
                  
                  SizedBox(height: isSmallScreen ? 16 : 24),
                  
                  _buildOrdersHeader(),
                  
                  const SizedBox(height: 12),
                  
                  _buildOrdersList(isSmallScreen),
                  
                  SizedBox(height: isSmallScreen ? 24 : 32),
                  
                  _buildPromotionSection(isSmallScreen),
                  
                  const SizedBox(height: 24),
                  
                  _buildEventsSection(isSmallScreen),
                  
                  const SizedBox(height: 16),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildWelcomeSection(bool isSmallScreen, String greeting) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isSmallScreen ? 12 : 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Theme.of(context).primaryColor.withOpacity(0.7),
            Theme.of(context).primaryColor.withOpacity(0.3),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.2),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: isSmallScreen
          ? Column(
              children: [
                Row(
                  children: [
                    _buildAvatar(),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildGreeting(greeting),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const MaFichePage()),
                      );
                    },
                    icon: const Icon(Icons.edit),
                    label: const Text('Modifier fiche'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Theme.of(context).primaryColor,
                    ),
                  ),
                ),
              ],
            )
          : Row(
              children: [
                _buildAvatar(),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildGreeting(greeting),
                ),
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const MaFichePage()),
                    );
                  },
                  icon: const Icon(Icons.edit),
                  label: const Text('Modifier fiche'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Theme.of(context).primaryColor,
                  ),
                ),
              ],
            ),
    );
  }

Widget _buildAvatar() {
  String userName = "$nom $prenom".trim(); 
  String initials = "";

  if (userName.isNotEmpty) {
    initials = userName.split(' ').where((word) => word.isNotEmpty).map((word) {
      return word.isNotEmpty ? word[0].toUpperCase() : '';
    }).join();
  }

  if (initials.isEmpty) {
    initials = "U";
  }

  return Container(
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(
        color: Colors.white,
        width: 2,
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.1),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ],
    ),
    child: CircleAvatar(
      radius: 30,
      backgroundColor: Colors.white.withOpacity(0.9),
      child: Text(
        initials,
        style: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: Theme.of(context).primaryColor,
        ),
      ),
    ),
  );
}

  Widget _buildGreeting(String greeting) {
    String userName = "$nom $prenom";
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$greeting, $userName',
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Voici un résumé de votre activité',
          style: TextStyle(
            color: Colors.white.withOpacity(0.9),
          ),
        ),
      ],
    );
  }

  Widget _buildInfoCardsSection(bool isSmallScreen, bool isMediumScreen) {
    if (isSmallScreen) {
      return Column(
        children: [
          _buildInfoCard(
            title: 'Vues du profil',
            value: _totalViews.toString(),
            icon: Icons.visibility,
            color: Colors.blue,
            trend: '+12%',
            trendPositive: true,
          ),
          const SizedBox(height: 8),
          _buildInfoCard(
            title: 'Commandes',
            value: _totalOrders.toString(),
            icon: Icons.shopping_bag,
            color: Colors.orange,
            trend: '+5%',
            trendPositive: true,
          ),
          const SizedBox(height: 8),
          _buildInfoCard(
            title: 'Note moyenne',
            value: _averageRating.toString(),
            icon: Icons.star,
            color: Colors.amber,
            trend: '0.2',
            trendPositive: true,
            suffix: '/5',
          ),
        ],
      );
    } else if (isMediumScreen) {
      return Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _buildInfoCard(
                  title: 'Vues du profil',
                  value: _totalViews.toString(),
                  icon: Icons.visibility,
                  color: Colors.blue,
                  trend: '+12%',
                  trendPositive: true,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildInfoCard(
                  title: 'Commandes',
                  value: _totalOrders.toString(),
                  icon: Icons.shopping_bag,
                  color: Colors.orange,
                  trend: '+5%',
                  trendPositive: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _buildInfoCard(
            title: 'Note moyenne',
            value: _averageRating.toString(),
            icon: Icons.star,
            color: Colors.amber,
            trend: '0.2',
            trendPositive: true,
            suffix: '/5',
          ),
        ],
      );
    } else {
      return Row(
        children: [
          Expanded(
            child: _buildInfoCard(
              title: 'Vues du profil',
              value: _totalViews.toString(),
              icon: Icons.visibility,
              color: Colors.blue,
              trend: '+12%',
              trendPositive: true,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _buildInfoCard(
              title: 'Commandes',
              value: _totalOrders.toString(),
              icon: Icons.shopping_bag,
              color: Colors.orange,
              trend: '+5%',
              trendPositive: true,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _buildInfoCard(
              title: 'Note moyenne',
              value: _averageRating.toString(),
              icon: Icons.star,
              color: Colors.amber,
              trend: '0.2',
              trendPositive: true,
              suffix: '/5',
            ),
          ),
        ],
      );
    }
  }

  Widget _buildOrdersHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            const Icon(Icons.shopping_cart, size: 20),
            const SizedBox(width: 8),
            const Text(
              'Commandes en cours',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        TextButton.icon(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const CommandesHistoriquePage()),
            );
          },
          icon: const Icon(Icons.chevron_right),
          label: const Text('Voir tout'),
        ),
      ],
    );
  }

  Widget _buildOrdersList(bool isSmallScreen) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
        color: Colors.white,
      ),
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        shrinkWrap: true,
        itemCount: _currentOrders.length,
        separatorBuilder: (context, index) => Divider(
          height: 1,
          color: Colors.grey.shade300,
        ),
        itemBuilder: (context, index) {
          final order = _currentOrders[index];
          
          IconData statusIcon;
          Color statusColor;
          
          switch (order['status']) {
            case 'En préparation':
              statusIcon = Icons.pending;
              statusColor = Colors.orange;
              break;
            case 'Prêt à expédier':
              statusIcon = Icons.inventory;
              statusColor = Colors.blue;
              break;
            case 'En livraison':
              statusIcon = Icons.local_shipping;
              statusColor = Colors.green;
              break;
            default:
              statusIcon = Icons.help;
              statusColor = Colors.grey;
          }
          
          if (isSmallScreen) {
            return InkWell(
              onTap: () {},
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          order['id'],
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: statusColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(statusIcon, size: 16, color: statusColor),
                              const SizedBox(width: 4),
                              Text(
                                order['status'],
                                style: TextStyle(
                                  fontSize: 12,
                                  color: statusColor,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${order['client']} • ${DateFormat.Hm().format(order['date'])}',
                    ),
                    const SizedBox(height: 4),
                    Text(
                      NumberFormat.currency(locale: 'fr', symbol: 'FCFA', decimalDigits: 0).format(order['amount']),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
            );
          } else {
            return ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              title: Row(
                children: [
                  Text(
                    order['id'],
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(statusIcon, size: 16, color: statusColor),
                        const SizedBox(width: 4),
                        Text(
                          order['status'],
                          style: TextStyle(
                            fontSize: 12,
                            color: statusColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              subtitle: Text(
                '${order['client']} • ${DateFormat.Hm().format(order['date'])}',
              ),
              trailing: Text(
                NumberFormat.currency(locale: 'fr', symbol: 'FCFA', decimalDigits: 0).format(order['amount']),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            );
          }
        },
      ),
    );
  }

  Widget _buildPromotionSection(bool isSmallScreen) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Promotion active',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.purple[50],
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.purple[100]!),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.local_offer, color: Colors.purple),
                  const SizedBox(width: 8),
                  const Text(
                    'Réduction de 20%',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'Jusqu\'au ${DateFormat('dd/MM').format(DateTime.now().add(const Duration(days: 3)))}',
                    style: TextStyle(
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Profitez de cette réduction exceptionnelle sur tous nos produits ce week-end!',
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {},
                      child: const Text('Modifier'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {},
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.purple,
                      ),
                      child: const Text('Partager'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEventsSection(bool isSmallScreen) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Événements récents',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            TextButton(
              onPressed: () {},
              child: const Text('Voir tout'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 150,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _buildEventCard(
                title: 'Soirée dégustation',
                date: '25/05',
                location: 'Restaurant Le Délice',
              ),
              const SizedBox(width: 12),
              _buildEventCard(
                title: 'Atelier cuisine',
                date: '30/05',
                location: 'Espace Culinaire',
              ),
              const SizedBox(width: 12),
              _buildEventCard(
                title: 'Fête des mères',
                date: '02/06',
                location: 'Salle des fêtes',
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEventCard({required String title, required String date, required String location}) {
    return Container(
      width: 200,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.red[50],
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(
                  Icons.event,
                  size: 16,
                  color: Colors.red[400],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                date,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            location,
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 12,
            ),
          ),
          const Spacer(),
          ElevatedButton(
            onPressed: () {},
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(double.infinity, 36),
            ),
            child: const Text('Détails'),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required String trend,
    required bool trendPositive,
    String suffix = '',
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color: color,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: trendPositive ? Colors.green[50] : Colors.red[50],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      trendPositive ? Icons.trending_up : Icons.trending_down,
                      size: 16,
                      color: trendPositive ? Colors.green : Colors.red,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      trend,
                      style: TextStyle(
                        color: trendPositive ? Colors.green : Colors.red,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: TextStyle(
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (suffix.isNotEmpty)
                Text(
                  suffix,
                  style: TextStyle(
                    color: Colors.grey[500],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}