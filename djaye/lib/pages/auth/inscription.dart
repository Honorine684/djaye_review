import 'package:djaye/main.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:glass_kit/glass_kit.dart';
import 'package:provider/provider.dart';
import 'package:djaye/providers/theme_provider.dart';

class Inscription extends StatefulWidget {
  const Inscription({super.key});

  @override
  State<Inscription> createState() => _InscriptionState();
}

class _InscriptionState extends State<Inscription> with SingleTickerProviderStateMixin{
  final _formKey = GlobalKey<FormState>();
  final _nomController = TextEditingController();
  final _prenomController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _pseudoController = TextEditingController();
  AnimationController? _swipeController;

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isLoading = false;

  final Auth _authService = Auth();

  Future<void> _registerUser() async {
    if (!_formKey.currentState!.validate()) return;
    
    if (_passwordController.text != _confirmPasswordController.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Les mots de passe ne correspondent pas"),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    
    setState(() => _isLoading = true);
    
    try {
      await _authService.createUserWithEmailAndPassword(
        nom: _nomController.text.trim(),
        prenom: _prenomController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
        role: 'client',
        pseudo: _pseudoController.text.trim(),
        phone: _phoneController.text.trim(),
      );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Inscription réussie !"),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => MyApp()));

    } on FirebaseAuthException catch (e) {
      setState(() => _isLoading = false);
      String errorMessage = _getFirebaseErrorMessage(e.code);
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMessage),
          backgroundColor: Colors.red,
        ),
      );
    } catch (e) {
      setState(() => _isLoading = false);
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Une erreur est survenue : ${e.toString()}"),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _signInWithGoogle() async {
    setState(() => _isLoading = true);
    
    try {
      await _authService.signInWithGoogle(role: 'client');
      
    } catch (e) {
      setState(() => _isLoading = false);
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Erreur de connexion avec Google : ${e.toString()}")),
      );
    }
  }

  String _getFirebaseErrorMessage(String code) {
    switch (code) {
      case 'weak-password':
        return 'Le mot de passe doit contenir au moins 6 caractères';
      case 'email-already-in-use':
        return 'Cet email est déjà utilisé par un autre compte';
      case 'invalid-email':
        return 'Adresse email invalide';
      case 'operation-not-allowed':
        return 'Opération non autorisée';
      case 'network-request-failed':
        return 'Problème de connexion internet';
      case 'invalid-name':
        return 'Le nom ne doit contenir que des lettres';
      case 'invalid-surname':
        return 'Le prénom ne doit contenir que des lettres';
      case 'missing-pseudo':
        return 'Le pseudo est obligatoire';
      case 'invalid-pseudo':
        return 'Le pseudo doit contenir au moins 3 caractères';
      case 'invalid-pseudo-chars':
        return 'Caractères spéciaux non autorisés dans le pseudo (sauf _)';
      case 'pseudo-taken':
        return 'Ce pseudo est déjà utilisé';
      case 'invalid-phone':
        return 'Numéro de téléphone invalide';
      default:
        return 'Une erreur est survenue lors de l\'inscription';
    }
  }

@override
void initState() {
  super.initState();
  
  _swipeController = AnimationController(
    duration: const Duration(milliseconds: 800),
    vsync: this,
  )..repeat(reverse: true);
}

@override
void dispose() {
  _swipeController?.dispose();
  super.dispose();
}

@override
Widget build(BuildContext context) {
  final themeProvider = Provider.of<ThemeProvider>(context);
  final bool isDarkMode = themeProvider.isDarkMode;

  return Scaffold(
    body: Stack(
      children: [
        // Background gradient (identique à la page de connexion)
        Container(
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDarkMode
                  ? [
                      Color(0xFF0F1B3C).withOpacity(0.8),
                      Color(0xFF0F0B16).withOpacity(0.5),
                      Color(0xFF0F0B16).withOpacity(0.2),
                    ]
                  : [
                      Color(0xFFF0F4FF),
                      Color(0xFFFEF5F8),
                      Color(0xFFF5F7FA),
                    ],
            ),
          ),
        ),

        // Sphère rouge/rose (bas gauche)
        Positioned(
          left: 10,
          bottom: (MediaQuery.of(context).size.height * 0.25) / 2 + 40,
          child: Container(
            width: 110,
            height: 110,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                center: Alignment(-0.3, -0.3),
                colors: isDarkMode
                    ? [
                        Color(0xFFFF6B7A).withOpacity(0.9),
                        Color(0xFFFF4757).withOpacity(0.8),
                        Color(0xFFCC2E40).withOpacity(0.6),
                      ]
                    : [
                        Color(0xFFFFB3BA).withOpacity(0.8),
                        Color(0xFFFF6B7A).withOpacity(0.6),
                        Color(0xFFFF4757).withOpacity(0.4),
                      ],
              ),
            ),
          ),
        ),

        // Sphère rose (haut droite)
        Positioned(
          right: -150 / 2 + 30,
          top: (MediaQuery.of(context).size.height * 0.25) / 2 - 60,
          child: Container(
            width: 150,
            height: 150,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                center: Alignment(-0.4, -0.4),
                colors: isDarkMode
                    ? [
                        Color(0xFFFF4D94).withOpacity(0.9),
                        Color(0xFFE91E63).withOpacity(0.8),
                        Color(0xFFAD1457).withOpacity(0.9),
                      ]
                    : [
                        Color(0xFFFFB3D6).withOpacity(0.8),
                        Color(0xFFFF79B0).withOpacity(0.6),
                        Color(0xFFE91E63).withOpacity(0.4),
                      ],
              ),
            ),
          ),
        ),

        // Sphère violette (bas droite)
        Positioned(
          right: 0,
          bottom: (MediaQuery.of(context).size.height * 0.25) / 2 - 30,
          child: Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                center: Alignment(-0.3, -0.3),
                colors: isDarkMode
                    ? [
                        Color(0xFF7B8CFF).withOpacity(1),
                        Color(0xFF5A4FCF).withOpacity(0.9),
                        Color(0xFF3A2F8F).withOpacity(0.8),
                      ]
                    : [
                        Color(0xFFB3C4FF).withOpacity(0.8),
                        Color(0xFF8FA1FF).withOpacity(0.6),
                        Color(0xFF6C4BFB).withOpacity(0.4),
                      ],
              ),
            ),
          ),
        ),

        // Formulaire d'inscription
        Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(vertical: 40, horizontal: 20),
            child: GlassContainer(
              borderRadius: BorderRadius.circular(20),
              blur: isDarkMode ? 15 : 10,
              borderWidth: 1.5,
              width: MediaQuery.of(context).size.width * 0.9,
              height: MediaQuery.of(context).size.height * 0.8,
              padding: EdgeInsets.all(20),
              gradient: LinearGradient(
                colors: isDarkMode
                    ? [
                        Colors.white.withOpacity(0.1),
                        Colors.white.withOpacity(0.05),
                      ]
                    : [
                        Colors.white.withOpacity(0.7),
                        Colors.white.withOpacity(0.5),
                      ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderColor: isDarkMode
                  ? Colors.white.withOpacity(0.05)
                  : Colors.white.withOpacity(0.3),
              child: Column(
                children: [
                  // En-tête (toujours visible)
                  Image.asset(
                    "assets/images/logodjaye.png",
                    height: 70,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    "Inscription",
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: isDarkMode ? Colors.white : Color(0xFF1D1D1D),
                    ),
                  ),
                  
                  // Indicateur de défilement
                  const SizedBox(height: 10),
                  _buildAnimatedSwipeIcon(isDarkMode),
                  const SizedBox(height: 10),
                  
                  // Zone défilante pour le formulaire
                  Expanded(
                    child: SingleChildScrollView(
                      physics: BouncingScrollPhysics(),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _buildInputField(
                              "Nom", 
                              _nomController,
                              prefix: Icons.person,
                              isDarkMode: isDarkMode,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Veuillez entrer votre nom';
                                }
                                if (value.length < 2) {
                                  return 'Le nom doit contenir au moins 2 caractères';
                                }
                                if (!RegExp(r'^[a-zA-ZÀ-ÿ -]+$').hasMatch(value)) {
                                  return 'Le nom ne doit contenir que des lettres';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 15),
                            _buildInputField(
                              "Prénom", 
                              _prenomController,
                              prefix: Icons.person_outline,
                              isDarkMode: isDarkMode,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Veuillez entrer votre prénom';
                                }
                                if (value.length < 2) {
                                  return 'Le prénom doit contenir au moins 2 caractères';
                                }
                                if (!RegExp(r'^[a-zA-ZÀ-ÿ -]+$').hasMatch(value)) {
                                  return 'Le prénom ne doit contenir que des lettres';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 15),
                            _buildInputField(
                              "Pseudo", 
                              _pseudoController,
                              prefix: Icons.alternate_email,
                              isDarkMode: isDarkMode,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Veuillez choisir un pseudo';
                                }
                                if (value.length < 3) {
                                  return 'Le pseudo doit contenir au moins 3 caractères';
                                }
                                if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(value)) {
                                  return 'Caractères spéciaux non autorisés (sauf _)';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 15),
                            _buildInputField(
                              "Email", 
                              _emailController,
                              prefix: Icons.email,
                              keyboardType: TextInputType.emailAddress,
                              isDarkMode: isDarkMode,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Veuillez entrer votre email';
                                }
                                if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value)) {
                                  return 'Adresse email invalide';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 15),
                            _buildInputField(
                              "Numéro de téléphone", 
                              _phoneController,
                              prefix: Icons.phone,
                              keyboardType: TextInputType.phone,
                              isDarkMode: isDarkMode,
                              validator: (value) {
                                if (value != null && value.isNotEmpty && !RegExp(r'^[0-9]{9,15}$').hasMatch(value)) {
                                  return 'Numéro de téléphone invalide mettez le 01';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 15),
                            TextFormField(
                              controller: _passwordController,
                              obscureText: _obscurePassword,
                              style: TextStyle(
                                color: isDarkMode ? Colors.white : Color(0xFF1D1D1D),
                                fontSize: 12,
                              ),
                              decoration: InputDecoration(
                                labelText: "Mot de passe",
                                labelStyle: TextStyle(
                                  color: isDarkMode ? Colors.white70 : Color(0xFF757575),
                                ),
                                prefixIcon: Icon(
                                  Icons.lock, 
                                  color: isDarkMode ? Colors.white : Color(0xFF6C4BFB),
                                ),
                                suffixIcon: IconButton(
                                  icon: Icon(_obscurePassword
                                      ? Icons.visibility_off
                                      : Icons.visibility,
                                      color: isDarkMode ? Colors.white70 : Color(0xFF757575)),
                                  onPressed: () {
                                    setState(() =>
                                        _obscurePassword = !_obscurePassword);
                                  },
                                ),
                                filled: true,
                                fillColor: isDarkMode
                                    ? Colors.white.withOpacity(0.1)
                                    : Colors.white.withOpacity(0.5),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(
                                    color: isDarkMode ? Colors.white38 : Colors.grey.withOpacity(0.3),
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(
                                    color: isDarkMode ? Colors.white24 : Colors.grey.withOpacity(0.2),
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(
                                    color: isDarkMode ? Color(0xFFE91E63).withOpacity(0.8) : Color(0xFF6C4BFB),
                                    width: 1,
                                  ),
                                ),
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Veuillez entrer un mot de passe';
                                }
                                if (value.length < 6) {
                                  return 'Le mot de passe doit contenir au moins 6 caractères';
                                }
                                if (!RegExp(r'[A-Z]').hasMatch(value)) {
                                  return 'Ajoutez une majuscule pour plus de sécurité';
                                }
                                if (!RegExp(r'[0-9]').hasMatch(value)) {
                                  return 'Ajoutez un chiffre pour plus de sécurité';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 15),
                            TextFormField(
                              controller: _confirmPasswordController,
                              obscureText: _obscureConfirmPassword,
                              style: TextStyle(
                                color: isDarkMode ? Colors.white : Color(0xFF1D1D1D),
                                fontSize: 12,
                              ),
                              decoration: InputDecoration(
                                labelText: "Confirmer le mot de passe",
                                labelStyle: TextStyle(
                                  color: isDarkMode ? Colors.white70 : Color(0xFF757575),
                                ),
                                prefixIcon: Icon(
                                  Icons.lock_outline, 
                                  color: isDarkMode ? Colors.white : Color(0xFF6C4BFB),
                                ),
                                suffixIcon: IconButton(
                                  icon: Icon(_obscureConfirmPassword
                                      ? Icons.visibility_off
                                      : Icons.visibility,
                                      color: isDarkMode ? Colors.white70 : Color(0xFF757575)),
                                  onPressed: () {
                                    setState(() =>
                                        _obscureConfirmPassword = !_obscureConfirmPassword);
                                  },
                                ),
                                filled: true,
                                fillColor: isDarkMode
                                    ? Colors.white.withOpacity(0.1)
                                    : Colors.white.withOpacity(0.5),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(
                                    color: isDarkMode ? Colors.white38 : Colors.grey.withOpacity(0.3),
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(
                                    color: isDarkMode ? Colors.white24 : Colors.grey.withOpacity(0.2),
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(
                                    color: isDarkMode ? Color(0xFFE91E63).withOpacity(0.8) : Color(0xFF6C4BFB),
                                    width: 1,
                                  ),
                                ),
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Veuillez confirmer votre mot de passe';
                                }
                                if (value != _passwordController.text) {
                                  return 'Les mots de passe ne correspondent pas';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 25),

                            _isLoading
                                ? CircularProgressIndicator(
                                    color: isDarkMode ? Colors.white : Color(0xFF6C4BFB),
                                  )
                                : Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 45),
                                    child: Container(
                                      width: double.infinity,
                                      height: 45,
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: isDarkMode
                                              ? [
                                                  Color(0xFFEE3A50),
                                                  Color(0xFFFF4757),
                                                  Color(0xFFE91E63).withOpacity(0.8),
                                                ]
                                              : [
                                                  Color(0xFFFF4757).withOpacity(0.8),
                                                  Color(0xFFE91E63).withOpacity(0.8),
                                                  Color(0xFFE91E63).withOpacity(0.6),
                                                ],
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                        ),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Material(
                                        color: Colors.transparent,
                                        child: InkWell(
                                          borderRadius: BorderRadius.circular(12),
                                          onTap: _registerUser,
                                          child: Center(
                                            child: Text(
                                              "S'inscrire",
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 15,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                            const SizedBox(height: 15),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  "Déjà un compte ?",
                                  style: TextStyle(
                                    color: isDarkMode ? Colors.white : Color(0xFF757575),
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () => Navigator.pop(context),
                                  child: Text(
                                    " Connectez-vous",
                                    style: TextStyle(
                                      color: isDarkMode
                                          ? Colors.lightBlueAccent
                                          : Color(0xFF6C4BFB),
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Divider(
                              color: isDarkMode
                                  ? Colors.white38
                                  : Colors.grey.withOpacity(0.3),
                            ),
                            const SizedBox(height: 10),
                            ElevatedButton.icon(
                              onPressed: _signInWithGoogle,
                              icon: Image.asset("assets/images/google-logo.png", height: 22),
                              label: Text(
                                "Connexion avec Google",
                                style: TextStyle(
                                  color: isDarkMode ? Colors.black : Color(0xFF757575),
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: isDarkMode
                                    ? Colors.white
                                    : Colors.white.withOpacity(0.9),
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                elevation: isDarkMode ? 4 : 2,
                                shadowColor: isDarkMode ? Colors.black.withOpacity(0.1) : Colors.black.withOpacity(0.5),
                              ),
                            ),
                            const SizedBox(height: 35,),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
 
  Widget _buildInputField(
    String label, 
    TextEditingController controller, {
    IconData? prefix,
    TextInputType? keyboardType,
    required bool isDarkMode,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType ?? TextInputType.text,
      style: TextStyle(
        color: isDarkMode ? Colors.white : Color(0xFF1D1D1D),
      ),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(
          color: isDarkMode ? Colors.white70 : Color(0xFF757575),
        ),
        prefixIcon: prefix != null ? Icon(
          prefix, 
          color: isDarkMode ? Colors.white : Color(0xFF6C4BFB),
        ) : null,
        filled: true,
        fillColor: isDarkMode
            ? Colors.white.withOpacity(0.1)
            : Colors.white.withOpacity(0.5),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: isDarkMode ? Colors.white38 : Colors.grey.withOpacity(0.3),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: isDarkMode ? Colors.white24 : Colors.grey.withOpacity(0.2),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: isDarkMode ? Color(0xFFE91E63).withOpacity(0.8) : Color(0xFF6C4BFB),
            width: 1,
          ),
        ),
      ),
      validator: validator ?? (value) {
        if (value == null || value.isEmpty) {
          return 'Ce champ est requis';
        }
        return null;
      },
    );
  }

  Widget _buildAnimatedSwipeIcon(bool isDarkMode) {
    return AnimatedBuilder(
      animation: _swipeController!,
      builder: (context, child) {
        double value = Curves.easeInOut.transform(_swipeController!.value) * 2 - 1;
        
        return Transform.translate(
          offset: Offset(0, 15 * value), 
          child: Transform.scale(
            scale: 1.0 - (0.2 * value.abs()), 
            child: Opacity(
              opacity: 0.6 + (0.4 * (1 - value.abs())), 
              child: Icon(
                Icons.swipe_vertical,
                color: isDarkMode 
                    ? Colors.white.withOpacity(0.7)
                    : Color(0xFF757575).withOpacity(0.7),
                size: 24,
              ),
            ),
          ),
        );
      },
    );
  }
}