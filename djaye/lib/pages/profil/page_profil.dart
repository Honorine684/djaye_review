import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye/components/theme_toggle_icon.dart';
import 'package:djaye/pages/auth/redirection_page.dart';
import 'package:djaye/pages/parcours/new/saved_parcours_screen.dart';
import 'package:djaye/pages/profil/ai_settings_widget.dart';
import 'package:djaye/pages/profil/edit_profil.dart';
import 'package:djaye/pages/tickets/mes_tickets.dart';
import 'package:djaye/pages/wallet/wallet_screen.dart';
import 'package:djaye/providers/theme_constants.dart';
import 'package:djaye/providers/theme_provider.dart';
import 'package:djaye/widgets/onbording/user_guide_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:intl/intl.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() {
    return ProfilePageState();
  }
}

class ProfilePageState extends State<ProfilePage> {
  String nom = '';
  String prenom = '';
  String email = '';
  String photoUrl = '';
  String phone = '';
  double solde = 0.0;
  String location = '';

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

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
          solde = (userDoc.get('solde') ?? 0).toDouble();
          location = userDoc.get('location') ?? 'Non renseigné';
        });
      }
    } catch (e) {
      print("Erreur lors de la récupération de l'user: $e");
    }
  }

  String _formatAmount(double amount) {
    final formatter = NumberFormat("#,###", "fr_FR");
    return formatter.format(amount);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final result = ModalRoute.of(context)?.settings.arguments;
    if (result == true) {
      _loadUserData();
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDark = themeProvider.isDarkMode;
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            theme.colorScheme.surface,
            theme.colorScheme.surface,
          ],
        ),
        borderRadius: BorderRadius.circular(30),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            toolbarHeight: 35,
            backgroundColor: Colors.transparent,
            elevation: 0,
            actions: [
              ThemeToggleIcon(),
            ],
            systemOverlayStyle:
                isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
          ),
          body: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 20),
                _buildProfileHeader(context),
                _buildWalletCard(context),
                _buildPersonalInfo(context),
                _buildUtilities(context),
                const SizedBox(height: 120),
              ],
            ),
          ),
        ),
      ),
    );
  }

  
  Widget _buildWalletCard(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;

    
    final List<Color> gradientColors = isDark
        ? [Color(0xFF2D2D3A), Color(0xFF1E1E2C)] 
        : [
            Color(0xFFF5F7FA),
            Color(0xFFE4EBF5)
          ]; 

    final Color textColor = isDark ? Colors.white : Color(0xFF2D3748);
    final Color accentColor =
        isDark ? Color(0xFF6C63FF).withOpacity(0.8) : DjayeColors.primary;
    final Color iconBgColor =
        isDark ? Colors.white.withOpacity(0.1) : Colors.white.withOpacity(0.6);

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: GestureDetector(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => WalletScreen()),
          ).then((_) => _loadUserData());
        },
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: gradientColors,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: isDark
                    ? Colors.black.withOpacity(0.3)
                    : Colors.grey.withOpacity(0.2),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
            border: Border.all(
              color: isDark
                  ? Colors.white.withOpacity(0.1)
                  : Colors.grey.withOpacity(0.1),
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Mon solde',
                    style: TextStyle(
                      color: textColor,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      color: iconBgColor,
                      borderRadius: BorderRadius.circular(30),
                    ),
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: Row(
                      children: [
                        Icon(
                          Icons.wallet,
                          color: accentColor,
                          size: 16,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Djaye Wallet',
                          style: TextStyle(
                            color: accentColor,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                '${_formatAmount(solde)} FCFA',
                style: TextStyle(
                  color: textColor,
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  OutlinedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => WalletScreen()),
                      ).then((_) => _loadUserData());
                    },
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: accentColor),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      padding:
                          EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    ),
                    child: Text(
                      'Historique',
                      style: TextStyle(color: accentColor),
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => WalletScreen(initialTab: 1),
                        ),
                      ).then((_) => _loadUserData());
                    },
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Recharger'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accentColor,
                      foregroundColor: Colors.white,
                      elevation: isDark ? 4 : 1,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      padding:
                          EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfileHeader(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;

    return Center(
      child: Column(
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: theme.colorScheme.primary,
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: theme.colorScheme.primary.withOpacity(0.5),
                  blurRadius: 20,
                  spreadRadius: 5,
                ),
              ],
            ),
            child: ClipOval(
              child: photoUrl.isNotEmpty
                  ? Image.network(
                      photoUrl,
                      fit: BoxFit.cover,
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return Center(
                          child: CircularProgressIndicator(
                            value: loadingProgress.expectedTotalBytes != null
                                ? loadingProgress.cumulativeBytesLoaded /
                                    loadingProgress.expectedTotalBytes!
                                : null,
                          ),
                        );
                      },
                      errorBuilder: (context, error, stackTrace) => Icon(
                        Icons.person,
                        size: 50,
                        color: theme.colorScheme.primary,
                      ),
                    )
                  : Icon(
                      Icons.person,
                      size: 50,
                      color: theme.colorScheme.primary,
                    ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            '$prenom $nom',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : Colors.black87,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            email,
            style: TextStyle(
              fontSize: 14,
              color: isDark ? Colors.grey[400] : Colors.grey[600],
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildPersonalInfo(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Informations personnelles',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
              TextButton.icon(
                onPressed: () async {
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => EditProfil()),
                  );
                  if (result == true) {
                    _loadUserData();
                  }
                },
                icon: Icon(
                  Icons.edit,
                  color: theme.colorScheme.secondary,
                  size: 14,
                ),
                label: Text(
                  'Modifier',
                  style: TextStyle(
                    color: theme.colorScheme.secondary,
                    fontSize: 14,
                  ),
                ),
                style: TextButton.styleFrom(
                  minimumSize: Size.zero,
                  padding: EdgeInsets.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          const SizedBox(height: 5),
          _buildInfoItem(context, Icons.phone_outlined, 'Téléphone', phone,
              isBeginning: true, isEnd: false),
          const SizedBox(height: 5),
          _buildInfoItem(
              context, Icons.location_on_outlined, 'Adresse', location,
              isBeginning: false, isEnd: true),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  Widget _buildInfoItem(
    BuildContext context,
    IconData icon,
    String label,
    String value, {
    bool isBeginning = false,
    bool isEnd = false,
  }) {
    final theme = Theme.of(context);
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;

    BorderRadiusGeometry radius;

    if (isBeginning && isEnd) {
      radius = BorderRadius.all(Radius.circular(12));
    } else if (isBeginning) {
      radius = const BorderRadius.only(
        topLeft: Radius.circular(12),
        topRight: Radius.circular(12),
      );
    } else if (isEnd) {
      radius = const BorderRadius.only(
        bottomLeft: Radius.circular(12),
        bottomRight: Radius.circular(12),
      );
    } else {
      radius = BorderRadius.circular(0);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0E0E1B) : Colors.white,
        borderRadius: radius,
        boxShadow: isDark
            ? []
            : [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.1),
                  spreadRadius: 1,
                  blurRadius: 1,
                  offset: Offset(0, 1),
                ),
              ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.grey[800]
                  : theme.colorScheme.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              size: 22,
              color: isDark ? Colors.white : theme.colorScheme.primary,
            ),
          ),
          const SizedBox(width: 15),
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: isDark ? Colors.grey[400] : Colors.grey[700],
            ),
          ),
          const Spacer(),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              color: isDark ? Colors.white : Colors.black87,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUtilities(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Utilitaires',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.white : Colors.black87,
            ),
          ),
          const SizedBox(height: 15),

          
          _buildUtilityItem(
            context,
            icon: Icons.confirmation_number_outlined,
            iconColor: Colors.amber.shade600,
            title: 'Mes tickets',
            onTap: () {
              
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => MesTicketsScreen(),
                ),
              );
            },
            isBeginning: true,
            isEnd: false,
          ),
          const SizedBox(height: 5),

          _buildUtilityItem(
            context,
            icon: Icons.map_outlined,
            iconColor: Colors.green.shade600,
            title: 'Mes parcours',
            onTap: () {
              
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => SavedParcoursScreen(),
                ),
              );
              /* ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                    content:
                        Text('Navigation vers Mes parcours à implémenter')),
              ); */
            },
            isBeginning: false,
            isEnd: false,
          ),
          const SizedBox(height: 5),

          _buildUtilityItem(context,
              icon: Icons.lock_open,
              iconColor: Colors.red.shade300,
              title: 'Modifier mot de passe', onTap: () {
            showChangePasswordDialog();
          }, isBeginning: false, isEnd: false),
          const SizedBox(height: 5),

          _buildUtilityItem(
            context,
            icon: Icons.person,
            iconColor: Colors.purple.shade300,
            title: 'Votre guide',
            onTap: () {
              Navigator.push(context, MaterialPageRoute(builder: (context)=>const EnhancedUserGuideScreen() ));
             
            },
            isBeginning: false,
            isEnd: false,
          ),
          const SizedBox(height: 5),

         /* _buildUtilityItem(
            context,
            icon: Icons.chat_bubble_outline,
            iconColor: Colors.blue.shade300,
            title: 'Ask Help-Desk',
            onTap: () {
              
              print('Help Desk tapped');
            },
            isBeginning: false,
            isEnd: false,
          ),
          const SizedBox(height: 5), */

          _buildUtilityItem(
          context,
          icon: Icons.smart_toy,
          iconColor: Colors.blue.shade400,
          title: 'Paramètres intelligence artificielle',
          onTap: () {
            _showAISettingsDialog(context);
          },
          isBeginning: false,
          isEnd: false,
        ),
        const SizedBox(height: 5),

          _buildUtilityItem(context,
              icon: Icons.logout_outlined,
              iconColor: Colors.orange.shade300,
              title: 'Déconnexion', onTap: () {
            showDialog(
              context: context,
              builder: (dialogContext) => AlertDialog(
                title: Text('Confirmation'),
                content: Text('Êtes-vous sûr de vouloir vous déconnecter?'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: Text('Annuler'),
                  ),
                  TextButton(
                    onPressed: () async {
                      
                      Navigator.pop(dialogContext);
                      
                      await Auth().logout();
                      
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(
                            builder: (context) => RedirectionPage()),
                        (route) => false,
                      );
                    },
                    child: Text('Déconnexion'),
                  ),
                ],
              ),
            );
          }, isBeginning: false, isEnd: true),

          const SizedBox(height: 30),
        ],
      ),
    );
  }

  void _showAISettingsDialog(BuildContext context) {
  showDialog(
    context: context,
    builder: (dialogContext) {
      return Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        child: Container(
          padding: EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Paramètres Intelligence Artificielle',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 20),
              AISettingsSection(),
              SizedBox(height: 10),
              TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext);
                },
                child: Text('Fermer'),
                style: TextButton.styleFrom(
                  foregroundColor: DjayeColors.primary,
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

  Widget _buildUtilityItem(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required String title,
    required VoidCallback onTap,
    bool isBeginning = false,
    bool isEnd = false,
  }) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;

    BorderRadiusGeometry radius;

    if (isBeginning && isEnd) {
      radius = BorderRadius.all(Radius.circular(12));
    } else if (isBeginning) {
      radius = const BorderRadius.only(
        topLeft: Radius.circular(12),
        topRight: Radius.circular(12),
      );
    } else if (isEnd) {
      radius = const BorderRadius.only(
        bottomLeft: Radius.circular(12),
        bottomRight: Radius.circular(12),
      );
    } else {
      radius = BorderRadius.circular(0);
    }

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF0E0E1B) : Colors.white,
          borderRadius: radius,
          boxShadow: isDark
              ? []
              : [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.1),
                    spreadRadius: 1,
                    blurRadius: 1,
                    offset: Offset(0, 1),
                  ),
                ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: iconColor.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                icon,
                size: 22,
                color: iconColor,
              ),
            ),
            const SizedBox(width: 15),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                color: isDark ? Colors.white : Colors.black87,
                fontWeight: FontWeight.w500,
              ),
            ),
            const Spacer(),
            Icon(
              Icons.arrow_forward_ios,
              size: 16,
              color: isDark ? Colors.grey : Colors.grey.shade600,
            ),
          ],
        ),
      ),
    );
  }

  void showChangePasswordDialog() {
    final oldPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();
    final confirmPasswordController = TextEditingController();

    bool showOldPassword = false;
    bool showNewPassword = false;
    bool showConfirmPassword = false;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Modifier le mot de passe'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: oldPasswordController,
                      obscureText: !showOldPassword,
                      decoration: InputDecoration(
                        labelText: 'Ancien mot de passe',
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          icon: Icon(
                            showOldPassword
                                ? Icons.visibility
                                : Icons.visibility_off,
                            color: Colors.grey,
                          ),
                          onPressed: () {
                            setState(() {
                              showOldPassword = !showOldPassword;
                            });
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: newPasswordController,
                      obscureText: !showNewPassword,
                      decoration: InputDecoration(
                        labelText: 'Nouveau mot de passe',
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          icon: Icon(
                            showNewPassword
                                ? Icons.visibility
                                : Icons.visibility_off,
                            color: Colors.grey,
                          ),
                          onPressed: () {
                            setState(() {
                              showNewPassword = !showNewPassword;
                            });
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: confirmPasswordController,
                      obscureText: !showConfirmPassword,
                      decoration: InputDecoration(
                        labelText: 'Confirmer le nouveau mot de passe',
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          icon: Icon(
                            showConfirmPassword
                                ? Icons.visibility
                                : Icons.visibility_off,
                            color: Colors.grey,
                          ),
                          onPressed: () {
                            setState(() {
                              showConfirmPassword = !showConfirmPassword;
                            });
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Annuler'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (newPasswordController.text !=
                        confirmPasswordController.text) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content:
                                Text('Les mots de passe ne correspondent pas')),
                      );
                      return;
                    }

                    if (newPasswordController.text.length < 6) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text(
                                'Le mot de passe doit faire au moins 6 caractères')),
                      );
                      return;
                    }

                    try {
                      final user = Auth().currentUser;
                      if (user != null) {
                        final cred = EmailAuthProvider.credential(
                          email: user.email!,
                          password: oldPasswordController.text,
                        );

                        await user.reauthenticateWithCredential(cred);
                        await user.updatePassword(newPasswordController.text);

                        Navigator.pop(dialogContext);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Mot de passe changé avec succès'),
                            backgroundColor: Colors.green,
                          ),
                        );
                      }
                    } on FirebaseAuthException catch (e) {
                      String errorMessage;
                      switch (e.code) {
                        case 'wrong-password':
                          errorMessage = 'Ancien mot de passe incorrect';
                          break;
                        case 'weak-password':
                          errorMessage = 'Le mot de passe est trop faible';
                          break;
                        default:
                          errorMessage =
                              'Une erreur est survenue: ${e.message}';
                      }
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(errorMessage)),
                      );
                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Erreur: $e')),
                      );
                    }
                  },
                  child: const Text('Valider'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
