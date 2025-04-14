import 'package:djaye_pro/pages/dashboard/partnership_management_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye_pro/components/notification_badge.dart';
import 'package:flutter/material.dart';
import 'package:djaye_pro/constants.dart';
import 'package:icons_plus/icons_plus.dart';
import 'package:provider/provider.dart';
import 'package:djaye_pro/providers/theme_provider.dart';
import 'package:provider/provider.dart';
import 'location_management_screen.dart';
import 'function_card.dart';
import 'statistics_screen.dart';
import 'activity_item.dart';
import 'event_management_screen.dart';
import 'package:djaye_pro/theme.dart';
import 'package:djaye_pro/theme_provider.dart';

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
    
   
    final theme = Theme.of(context);
    
    return Scaffold(
      backgroundColor: colorScheme.background,
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: colorScheme.surface,
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: 0,
        title: Text(
          'Admin Dashboard',
          style: TextStyle(color: isDark ? Colors.white : Colors.black87),
        title: Padding(
          padding: const EdgeInsets.only(left: 15.0),
          child: Text(
            'Admin Dashboard',
            style: TextStyle(color: theme.appBarTheme.foregroundColor),
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.search, color: isDark ? Colors.white : Colors.black87),
            icon: Icon(Icons.search, color: theme.appBarTheme.foregroundColor),
            onPressed: () {},
          ),
         /*  IconButton(
            icon: Icon(Icons.notifications, color: isDark ? Colors.white : Colors.black87),
          IconButton(
            icon: Icon(Icons.notifications, color: theme.appBarTheme.foregroundColor),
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
         
          IconButton(
            icon: Icon(
              Provider.of<ThemeProvider>(context).themeData == lightMode 
                  ? Icons.dark_mode 
                  : Icons.light_mode,
              color: theme.appBarTheme.foregroundColor
            ),
            onPressed: () {
              Provider.of<ThemeProvider>(context, listen: false).toggleTheme();
            },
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
    
  Widget _buildHeader() {
    final theme = Theme.of(context);
    
    return Row(
      children: [
        Text(
          "Gestion",
          style: TextStyle(
            color: isDark ? Colors.white : Colors.black87,
            color: theme.textTheme.titleLarge?.color,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        Spacer(),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: colorScheme.primary,
            foregroundColor: Colors.white,
            backgroundColor: theme.colorScheme.primary,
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
  Widget _buildFunctionGrid() {
    final theme = Theme.of(context);
    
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
        Card(
          elevation: 6,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: FunctionCard(
            color: Color(0xFF2697FF),
            title: "📍 Lieux",
            description: "Restaurants, bars, autres lieux",
            count: "152 lieux",
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => LocationManagementScreen()),
            ),
          ),
        ),
        Card(
          elevation: 6,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: FunctionCard(
            color: Color(0xFFA4CDFF),
            title: "📅 Événements",
            description: "Concerts, expos, spectacles",
            count: "43 événements",
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => EventManagementScreen()),
            ),
          ),
        ),
        Card(
          elevation: 6,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: FunctionCard(
            color: Color(0xFF26E5FF),
            title: "⭐ Partenariats",
            description: "Lieux partenaires",
            count: "28 partenaires",
             onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => PartnerListScreen()),
            ),
          ),
        ),
        Card(
          elevation: 6,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: FunctionCard(
            color: Colors.green,
            title: "📊 Statistiques",
            description: "Analyses et tendances",
            count: "Voir détails",
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => StatisticsScreen()),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRecentActivities(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;
    
  Widget _buildRecentActivities() {
    final theme = Theme.of(context);
    
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "Dernières Activités",
              style: TextStyle(
                color: isDark ? Colors.white : Colors.black87,
                color: theme.textTheme.titleLarge?.color,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            TextButton(
              onPressed: () {},
              child: Text(
                "Voir Tout",
                style: TextStyle(color: colorScheme.primary),
                style: TextStyle(color: theme.colorScheme.primary),
              ),
            ),
          ],
        ),
        Container(
          padding: EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? Colors.grey[900] : Colors.white,
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(10),
            boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 5,
              spreadRadius: 1,
              offset: Offset(0, 2),
            ),
          ],
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 4,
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
    
  Widget _buildActivityHeader() {
    final theme = Theme.of(context);
    
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: Text(
            "Élément",
            style: TextStyle(color: isDark ? Colors.grey : Colors.grey[700]),
            style: TextStyle(color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7)),
          ),
        ),
        Expanded(
          child: Text(
            "Date",
            style: TextStyle(color: isDark ? Colors.grey : Colors.grey[700]),
            style: TextStyle(color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7)),
          ),
        ),
        Expanded(
          child: Text(
            "Action",
            style: TextStyle(color: isDark ? Colors.grey : Colors.grey[700]),
            style: TextStyle(color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7)),
          ),
        ),
      ],
    );
  }

  Widget _buildRecentComments(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;
    
  Widget _buildRecentComments() {
    final theme = Theme.of(context);
    
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "💬 Commentaires Récents",
              style: TextStyle(
                color: isDark ? Colors.white : Colors.black87,
                color: theme.textTheme.titleLarge?.color,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            TextButton(
              onPressed: () {},
              child: Text(
                "Voir Tout",
                style: TextStyle(color: colorScheme.primary),
                style: TextStyle(color: theme.colorScheme.primary),
              ),
            ),
          ],
        ),
       
      ],
    );
  }
}