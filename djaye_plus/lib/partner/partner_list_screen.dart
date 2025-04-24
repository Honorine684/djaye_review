import 'package:djaye_plus/auth/connexion.dart';
import 'package:djaye_plus/partner/edit_partner_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';


class PartnerListScreen extends StatefulWidget {
  const PartnerListScreen({super.key});

  @override
  _PartnerListScreenState createState() => _PartnerListScreenState();
}

class _PartnerListScreenState extends State<PartnerListScreen> {
  final List<String> _tabs = ['Actifs', 'En attente', 'Expirés'];
  int _selectedTabIndex = 0;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();



  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.appBarTheme.backgroundColor,
        title: Text('⭐ Gestion des Partenariats',
            style: TextStyle(color: theme.appBarTheme.foregroundColor)),
        actions: [
          IconButton(
            icon: Icon(Icons.filter_list,
                color: theme.appBarTheme.foregroundColor),
            onPressed: _showFilterOptions,
          ),
          IconButton(
            icon: Icon(Icons.add, color: theme.appBarTheme.foregroundColor),
            onPressed: () => _navigateToAddPartner(context),
          ),
        ],
      ),
      body: Consumer<PartnerService>(
        builder: (context, partnerService, child) {
          return Column(
            children: [
              _buildSearchBar(),
              _buildTabBar(),
              Expanded(
                child: StreamBuilder<List<Partner>>(
                  stream: partnerService.partnersStream,
                  initialData: partnerService.partners,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(child: Text('Une erreur est survenue'));
                    }

                    if (!snapshot.hasData) {
                      return Center(child: CircularProgressIndicator());
                    }

                    final filteredPartners = snapshot.data!.where((partner) {
                      // Filtre par statut
                      bool statusMatch;
                      if (_selectedTabIndex == 0) {
                        statusMatch = partner.status == 'Actif';
                      } else if (_selectedTabIndex == 1) {
                        statusMatch = partner.status == 'En attente';
                      } else {
                        statusMatch = partner.status == 'Expiré';
                      }

                      // Filtre par recherche
                      final searchMatch = partner.businessName
                          .toLowerCase()
                          .contains(_searchQuery.toLowerCase()) ||
                          partner.businessType
                              .toLowerCase()
                              .contains(_searchQuery.toLowerCase());

                      return statusMatch && searchMatch;
                    }).toList();

                    if (filteredPartners.isEmpty) {
                      return Center(
                        child: Text('Aucun partenaire trouvé'),
                      );
                    }

                    return RefreshIndicator(
                      onRefresh: () async => partnerService.refreshPartners(),
                      child: ListView.builder(
                        padding: EdgeInsets.all(16),
                        itemCount: filteredPartners.length,
                        itemBuilder: (context, index) {
                          final partner = filteredPartners[index];
                          return _buildPartnershipCard(context, partner);
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: theme.colorScheme.primary,
        child: Icon(Icons.assessment, color: Colors.white),
        onPressed: () => _showAnalyticsDialog(context),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: 'Rechercher un partenaire...',
          prefixIcon: Icon(Icons.search),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _searchQuery = '');
                  },
                )
              : null,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        onChanged: (value) => setState(() => _searchQuery = value),
      ),
    );
  }

  Widget _buildTabBar() {
    final theme = Theme.of(context);

    return Container(
      margin: EdgeInsets.only(top: 8, bottom: 8),
      height: 50,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _tabs.length,
        padding: EdgeInsets.symmetric(horizontal: 16),
        itemBuilder: (context, index) {
          bool isSelected = _selectedTabIndex == index;
          return GestureDetector(
            onTap: () {
              setState(() {
                _selectedTabIndex = index;
              });
            },
            child: Container(
              alignment: Alignment.center,
              margin: EdgeInsets.only(right: 16),
              padding: EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                color: isSelected ? theme.colorScheme.primary : theme.cardColor,
                borderRadius: BorderRadius.circular(25),
                boxShadow: [
                  if (isSelected)
                    BoxShadow(
                      color: theme.colorScheme.primary.withOpacity(0.3),
                      blurRadius: 8,
                      offset: Offset(0, 3),
                    ),
                ],
              ),
              child: Text(
                _tabs[index],
                style: TextStyle(
                  color: isSelected
                      ? Colors.white
                      : theme.textTheme.bodyMedium?.color,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildPartnershipCard(BuildContext context, Partner partner) {
    final theme = Theme.of(context);
    Color statusColor;

    switch (partner.status) {
      case "Actif":
        statusColor = Colors.green;
        break;
      case "En attente":
        statusColor = Colors.orange;
        break;
      default:
        statusColor = Colors.red;
    }

    final dateFormat = DateFormat('dd-MM-yyyy');
    final startDate = dateFormat.format(partner.datePartenariatDebut);
    final endDate = dateFormat.format(partner.datePartenariatFin);

    return Card(
      color: theme.cardColor,
      margin: EdgeInsets.only(bottom: 16),
      child: InkWell(
        onTap: () => _showPartnerDetails(context, partner),
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Icon(Icons.star, color: Colors.amber, size: 20),
                        SizedBox(width: 8),
                        Text(
                          partner.businessName,
                          style: TextStyle(
                            color: theme.textTheme.titleLarge?.color,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      partner.status,
                      style: TextStyle(color: statusColor, fontSize: 12),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.category,
                      color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7),
                      size: 16),
                  SizedBox(width: 4),
                  Text(
                    partner.businessType,
                    style: TextStyle(color: theme.colorScheme.primary),
                  ),
                  SizedBox(width: 16),
                  Icon(Icons.card_membership,
                      color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7),
                      size: 16),
                  SizedBox(width: 4),
                  Text(
                    partner.niveauPartenariat,
                    style: TextStyle(
                        color: partner.niveauPartenariat == "Premium"
                            ? Colors.amber
                            : theme.colorScheme.primary),
                  ),
                ],
              ),
              SizedBox(height: 12),
              Row(
                children: [
                  Icon(Icons.date_range,
                      color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7),
                      size: 16),
                  SizedBox(width: 4),
                  Text(
                    "Du $startDate au $endDate",
                    style: TextStyle(
                        color:
                            theme.textTheme.bodyMedium?.color?.withOpacity(0.7)),
                  ),
                ],
              ),
              SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.monetization_on,
                      color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7),
                      size: 16),
                  SizedBox(width: 4),
                  Text(
                    "Commission: ${partner.tauxCommission}%",
                    style: TextStyle(
                        color:
                            theme.textTheme.bodyMedium?.color?.withOpacity(0.7)),
                  ),
                ],
              ),
              SizedBox(height: 16),
              Divider(color: theme.dividerColor),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildActionButton(
                    icon: Icons.edit,
                    label: "Modifier",
                    color: theme.textTheme.bodyLarge?.color ?? Colors.white,
                    onTap: () => _navigateToEditPartner(context, partner),
                  ),
                  _buildActionButton(
                    icon: Icons.bar_chart,
                    label: "Statistiques",
                    color: theme.colorScheme.primary,
                    onTap: () => _showPartnerStats(context, partner),
                  ),
                  _buildActionButton(
                    icon: Icons.chat,
                    label: "Contact",
                    color: Colors.green,
                    onTap: () => _contactPartner(partner),
                  ),
                  if (partner.status == "Actif")
                    _buildActionButton(
                      icon: Icons.cancel,
                      label: "Suspendre",
                      color: Colors.red,
                      onTap: () => _confirmStatusChange(
                          context, partner.id!, "En attente"),
                    ),
                  if (partner.status == "En attente")
                    _buildActionButton(
                      icon: Icons.check_circle,
                      label: "Activer",
                      color: Colors.green,
                      onTap: () => _confirmStatusChange(
                          context, partner.id!, "Actif"),
                    ),
                  if (partner.status == "En attente")
                    _buildActionButton(
                      icon: Icons.delete,
                      label: "Supprimer",
                      color: Colors.red,
                      onTap: () => _confirmDeletePartner(partner),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 20),
          SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(color: color, fontSize: 12),
          ),
        ],
      ),
    );
  }

  void _navigateToAddPartner(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => PartnerFormScreen(),
      ),
    );
  }

  void _navigateToEditPartner(BuildContext context, Partner partner) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => PartnerFormScreen(partnershipId: partner.id,),
      ),
    );
  }

  void _confirmStatusChange(
      BuildContext context, String partnerId, String newStatus) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Confirmer la modification'),
        content: Text(
            'Voulez-vous vraiment changer le statut de ce partenaire à "$newStatus"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Annuler'),
          ),
          TextButton(
            onPressed: () {
              _changePartnerStatus(context, partnerId, newStatus);
              Navigator.pop(context);
            },
            child: Text('Confirmer'),
          ),
        ],
      ),
    );
  }



  void _changePartnerStatus(BuildContext context, String partnerId, String newStatus) {
    final partnerService = Provider.of<PartnerService>(context, listen: false);
    partnerService.changePartnerStatus(partnerId, newStatus).then((_) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Statut mis à jour avec succès')),
      );
    }).catchError((error) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur lors de la mise à jour: $error')),
      );
    });
  }

// D'abord, déclarez votre TextEditingController
final TextEditingController _passwordController = TextEditingController();

void _confirmDeletePartner(Partner partner) async {
  final email = partner.email;
  _passwordController.clear();

  final password = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Confirmation requise'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Pour confirmer la suppression, entrez votre mot de passe:'),
          const SizedBox(height: 16),
          TextField(
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'Mot de passe',
              border: OutlineInputBorder(),
            ),
            controller: _passwordController,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, _passwordController.text),
          child: const Text('Confirmer', style: TextStyle(color: Colors.red)),
        ),
      ],
    ),
  );

  if (password == null || password.isEmpty) return;

  try {
    final partnerService = Provider.of<PartnerService>(context, listen: false);
    await partnerService.deletePartner(
      partnerId: partner.id!,
      email: email,
      password: password,
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Partenaire supprimé avec succès')),
      );

      if (partner.email == FirebaseAuth.instance.currentUser?.email) {
        Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (context)=> ConnexionPage()));
      }
    }
  } catch (e) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur: ${e.toString()}')),
      );
    }
  }
}
  void _contactPartner(Partner partner) async {
    final phoneUrl = 'tel:${partner.phone}';
    final emailUrl = 'mailto:${partner.email}';

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Contacter ${partner.businessName}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.phone),
              title: Text(partner.phone),
              onTap: () async {
                Navigator.pop(context);
                if (await canLaunch(phoneUrl)) {
                  await launch(phoneUrl);
                }
              },
            ),
            ListTile(
              leading: Icon(Icons.email),
              title: Text(partner.email),
              onTap: () async {
                Navigator.pop(context);
                if (await canLaunch(emailUrl)) {
                  await launch(emailUrl);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showPartnerDetails(BuildContext context, Partner partner) {
    final dateFormat = DateFormat('dd-MM-yyyy');
    final startDate = dateFormat.format(partner.datePartenariatDebut);
    final endDate = dateFormat.format(partner.datePartenariatFin);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    partner.businessName,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              SizedBox(height: 16),
              Text(
                'Informations du partenaire',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 8),
              _buildDetailRow('Type d\'établissement', partner.businessType),
              _buildDetailRow('Niveau de partenariat', partner.niveauPartenariat),
              _buildDetailRow('Taux de commission', '${partner.tauxCommission}%'),
              _buildDetailRow('Date de début', startDate),
              _buildDetailRow('Date de fin', endDate),
              _buildDetailRow('Statut', partner.status),
              SizedBox(height: 16),
              Text(
                'Coordonnées',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 8),
              _buildDetailRow('Email', partner.email),
              _buildDetailRow('Téléphone', partner.phone),
              SizedBox(height: 24),
              Center(
                child: ElevatedButton(
                  onPressed: () => _navigateToEditPartner(context, partner),
                  child: Text('Modifier les informations'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(value),
          ),
        ],
      ),
    );
  }

  void _showPartnerStats(BuildContext context, Partner partner) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Statistiques de ${partner.businessName}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Graphiques et statistiques spécifiques au partenaire'),
            SizedBox(height: 20),
            Container(
              height: 200,
              color: Colors.grey[200],
              child: Center(child: Text('Graphique des performances')),
            ),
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

  void _showFilterOptions() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Options de filtrage'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Filtres avancés à implémenter'),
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

  void _showAnalyticsDialog(BuildContext context) {
    final theme = Theme.of(context);
    final partnerService = Provider.of<PartnerService>(context, listen: false);
    
    final totalPartners = partnerService.partners.length;
    final activePartners = partnerService.getPartnersByStatus('Actif').length;
    final pendingPartners = partnerService.getPartnersByStatus('En attente').length;
    final expiredPartners = partnerService.getPartnersByStatus('Expiré').length;
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: theme.cardColor,
        title: Text(
          'Statistiques des partenariats',
          style: TextStyle(color: theme.textTheme.titleLarge?.color),
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildStatCard(
                title: 'Total Partenaires',
                value: '$totalPartners',
                icon: Icons.people,
                color: theme.colorScheme.primary,
                theme: theme,
              ),
              SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _buildMiniStatCard(
                      title: 'Actifs',
                      value: '$activePartners',
                      trend: activePartners > expiredPartners ? 'up' : 'down',
                      theme: theme,
                    ),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: _buildMiniStatCard(
                      title: 'En attente',
                      value: '$pendingPartners',
                      trend: pendingPartners < 3 ? 'down' : 'up',
                      theme: theme,
                    ),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: _buildMiniStatCard(
                      title: 'Expirés',
                      value: '$expiredPartners',
                      trend: expiredPartners < 3 ? 'down' : 'up',
                      theme: theme,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 16),
              Container(
                height: 160,
                decoration: BoxDecoration(
                  color: theme.scaffoldBackgroundColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.bar_chart, size: 40, color: theme.colorScheme.primary),
                      SizedBox(height: 8),
                      Text(
                        'Graphique des partenariats',
                        style: TextStyle(color: theme.textTheme.bodyMedium?.color),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            child: Text('Fermer', style: TextStyle(color: theme.colorScheme.primary)),
            onPressed: () => Navigator.of(context).pop(),
          ),
          ElevatedButton.icon(
            icon: Icon(Icons.download, size: 18),
            label: Text('Rapport'),
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.colorScheme.primary,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required ThemeData theme,
  }) {
    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Container(
            height: 48,
            width: 48,
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color),
          ),
          SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7),
                  fontSize: 14,
                ),
              ),
              SizedBox(height: 4),
              Text(
                value,
                style: TextStyle(
                  color: theme.textTheme.titleLarge?.color,
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMiniStatCard({
    required String title,
    required String value,
    required String trend,
    required ThemeData theme,
  }) {
    return Container(
      padding: EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        children: [
          Text(
            title,
            style: TextStyle(
              color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7),
              fontSize: 12,
            ),
          ),
          SizedBox(height: 4),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                value,
                style: TextStyle(
                  color: theme.textTheme.titleLarge?.color,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              SizedBox(width: 4),
              Icon(
                trend == 'up' ? Icons.arrow_upward : Icons.arrow_downward,
                color: trend == 'up' ? Colors.green : Colors.red,
                size: 14,
              ),
            ],
          ),
        ],
      ),
    );
  }

}