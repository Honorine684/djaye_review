import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:djaye_plus/partner/partner_model.dart';
import 'package:djaye_plus/partner/add_partner_screen.dart';
import 'package:djaye_plus/partner/partner_service.dart';
import 'package:djaye_plus/partner/edit_partner_screen.dart';
import 'package:intl/intl.dart';

class PartnerListScreen extends StatefulWidget {
  const PartnerListScreen({super.key});

  @override
  _PartnerListScreenState createState() => _PartnerListScreenState();
}

class _PartnerListScreenState extends State<PartnerListScreen> {
  final List<String> _tabs = ['Actifs', 'En attente', 'Expirés'];
  int _selectedTabIndex = 0;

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
            onPressed: () {},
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
              _buildTabBar(),
              Expanded(
                child: StreamBuilder<List<Partner>>(
                  stream: partnerService.partnersStream,
                  initialData: partnerService.partners,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(child: Text('Une erreur est survenue'));
                    }

                    if (!snapshot.hasData || snapshot.data!.isEmpty) {
                      return Center(child: Text('Aucun partenaire disponible'));
                    }

                    final partners = snapshot.data!.where((partner) {
                      if (_selectedTabIndex == 0) return partner.status == 'Actif';
                      if (_selectedTabIndex == 1) return partner.status == 'En attente';
                      return partner.status == 'Expiré';
                    }).toList();

                    if (partners.isEmpty) {
                      return Center(
                        child: Text('Aucun partenaire ${_tabs[_selectedTabIndex].toLowerCase()}'),
                      );
                    }

                    return ListView.builder(
                      padding: EdgeInsets.all(16),
                      itemCount: partners.length,
                      itemBuilder: (context, index) {
                        final partner = partners[index];
                        return _buildPartnershipCard(context, partner);
                      },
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

  Widget _buildTabBar() {
    final theme = Theme.of(context);

    return Container(
      margin: EdgeInsets.only(top: 16),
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

 Widget _buildPartnershipCard(BuildContext context, partner) {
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
                  onTap: () {},
                ),
                _buildActionButton(
                  icon: Icons.chat,
                  label: "Contact",
                  color: Colors.green,
                  onTap: () {},
                ),
                if (partner.status == "Actif")
                  _buildActionButton(
                    icon: Icons.cancel,
                    label: "Suspendre",
                    color: Colors.red,
                    onTap: () => _changePartnerStatus(context, partner.id!, "En attente"),
                  ),
                if (partner.status == "En attente")
                  _buildActionButton(
                    icon: Icons.check_circle,
                    label: "Activer",
                    color: Colors.green,
                    onTap: () => _changePartnerStatus(context, partner.id!, "Actif"),
                  ),
              ],
            ),
          ],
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
        builder: (context) => AddPartnerScreen(),
      ),
    );
  }

  void _navigateToEditPartner(BuildContext context, Partner partner) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => EditPartnerScreen(partner: partner),
      ),
    );
  }

  void _changePartnerStatus(BuildContext context, String partnerId, String newStatus) {
    final partnerService = Provider.of<PartnerService>(context, listen: false);
    partnerService.changePartnerStatus(partnerId, newStatus);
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