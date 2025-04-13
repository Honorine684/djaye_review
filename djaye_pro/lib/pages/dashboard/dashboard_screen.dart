import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye_pro/components/notification_badge.dart';
import 'package:flutter/material.dart';
import 'package:djaye_pro/constants.dart';
import 'package:icons_plus/icons_plus.dart';
import 'package:provider/provider.dart';
import 'package:djaye_pro/providers/theme_provider.dart';
import 'location_management_screen.dart';
import 'function_card.dart';
import 'statistics_screen.dart';
import 'activity_item.dart';
import 'event_management_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;
    
    return Scaffold(
      backgroundColor: colorScheme.background,
      appBar: AppBar(
        backgroundColor: colorScheme.surface,
        elevation: 0,
        title: Text(
          'Admin Dashboard',
          style: TextStyle(color: isDark ? Colors.white : Colors.black87),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.search, color: isDark ? Colors.white : Colors.black87),
            onPressed: () {},
          ),
         /*  IconButton(
            icon: Icon(Icons.notifications, color: isDark ? Colors.white : Colors.black87),
            onPressed: () {},
          ), */
          NotificationCountBadge(
            child: Container(
              height: 40,
              width: 40,
              decoration: BoxDecoration(
                color: isDark ? Colors.grey[900] : Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    spreadRadius: 0.5,
                    blurRadius: 2,
                    offset: const Offset(1, 1),
                  ),
                ],
              ),
              child: IconButton(
                color: isDark ? Colors.white : Colors.black87,
                icon: const Icon(Iconsax.notification_bing_outline),
                onPressed: () {
                  // Navigator.push(
                  //   context,
                  //   MaterialPageRoute(
                  //     builder: (context) => UserNotificationsScreen(),
                  //   ),
                  // );
                },
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(defaultPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(height: 16),
            _buildHeader(context),
            SizedBox(height: 20),
            _buildFunctionGrid(context),
            SizedBox(height: 10),
            _buildRecentActivities(context),
            SizedBox(height: 20),
            _buildRecentComments(context),
            SizedBox(height: 30),

          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;
    
    return Row(
      children: [
        Text(
          "Gestion",
          style: TextStyle(
            color: isDark ? Colors.white : Colors.black87,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        Spacer(),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: colorScheme.primary,
            foregroundColor: Colors.white,
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          ),
          onPressed: () {},
          icon: Icon(Icons.add, color: Colors.white),
          label: Text(
            "Ajouter",
            style: TextStyle(color: Colors.white),
          ),
        ),
      ],
    );
  }

  Widget _buildFunctionGrid(BuildContext context) {
    return GridView.count(
      shrinkWrap: true,
      physics: NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      childAspectRatio: 1.3,
      children: [
StreamBuilder<QuerySnapshot>(
  stream: FirebaseFirestore.instance
      .collection('lieux')
      .limit(1) 
      .snapshots(),
  builder: (context, snapshot) {
    if (snapshot.hasError) {
      return FunctionCard(
        color: const Color(0xFF2697FF),
        title: "📍 Lieux",
        description: "Erreur de chargement",
        count: "? lieux",
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => LocationManagementScreen()),
        ),
      );
    }

    if (!snapshot.hasData) {
      return FunctionCard(
        color: const Color(0xFF2697FF),
        title: "📍 Lieux",
        description: "Chargement...",
        count: "... lieux",
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => LocationManagementScreen()),
        ),
      );
    }

    final count = snapshot.data!.docs.isEmpty 
        ? 0 
        : snapshot.data!.size;

    return FunctionCard(
      color: const Color(0xFF2697FF),
      title: "📍 Lieux",
      description: "Restaurants, bars, autres lieux",
      count: "$count lieux",
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => LocationManagementScreen()),
      ),
    );
  },
),
        FunctionCard(
          color: Color(0xFFA4CDFF),
          title: "📅 Événements",
          description: "Concerts, expos, spectacles",
          count: "43 événements",
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => EventManagementScreen()),
          ),
        ),
        FunctionCard(
          color: Color(0xFF26E5FF),
          title: "⭐ Partenariats",
          description: "Lieux partenaires",
          count: "28 partenaires",
          onTap: () {}, // Implement partnership navigation
        ),
        FunctionCard(
          color: Colors.green,
          title: "📊 Statistiques",
          description: "Analyses et tendances",
          count: "Voir détails",
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => StatisticsScreen()),
          ),
        ),
      ],
    );
  }

  Widget _buildRecentActivities(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;
    
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "Dernières Activités",
              style: TextStyle(
                color: isDark ? Colors.white : Colors.black87,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            TextButton(
              onPressed: () {},
              child: Text(
                "Voir Tout",
                style: TextStyle(color: colorScheme.primary),
              ),
            ),
          ],
        ),
        Container(
          padding: EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? Colors.grey[900] : Colors.white,
            borderRadius: BorderRadius.circular(10),
            boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 5,
              spreadRadius: 1,
              offset: Offset(0, 2),
            ),
          ],
          ),
          child: Column(
            children: [
              _buildActivityHeader(context),
              SizedBox(height: 10),
              ActivityItem(
                icon: Icons.restaurant,
                color: Colors.orange,
                name: "Le Petit Bistro",
                date: "27-03-2025",
                action: "Modifié",
              ),
              ActivityItem(
                icon: Icons.event,
                color: Colors.blue,
                name: "Concert Jazz",
                date: "26-03-2025",
                action: "Créé",
              ),
              ActivityItem(
                icon: Icons.comment,
                color: Colors.green,
                name: "Retour client",
                date: "25-03-2025",
                action: "Répondu",
              ),
              ActivityItem(
                icon: Icons.star,
                color: Colors.amber,
                name: "Café des Arts",
                date: "24-03-2025",
                action: "Partenariat",
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActivityHeader(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: Text(
            "Élément",
            style: TextStyle(color: isDark ? Colors.grey : Colors.grey[700]),
          ),
        ),
        Expanded(
          child: Text(
            "Date",
            style: TextStyle(color: isDark ? Colors.grey : Colors.grey[700]),
          ),
        ),
        Expanded(
          child: Text(
            "Action",
            style: TextStyle(color: isDark ? Colors.grey : Colors.grey[700]),
          ),
        ),
      ],
    );
  }

  Widget _buildRecentComments(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;
    
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "💬 Commentaires Récents",
              style: TextStyle(
                color: isDark ? Colors.white : Colors.black87,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            TextButton(
              onPressed: () {},
              child: Text(
                "Voir Tout",
                style: TextStyle(color: colorScheme.primary),
              ),
            ),
          ],
        ),
       
      ],
    );
  }
}