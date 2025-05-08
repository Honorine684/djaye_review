import 'package:djaye/main.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:glass_kit/glass_kit.dart';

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
  return Container(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFF6A0DAD), // Violet profond
          Color(0xFF9C27B0), // Violet magenta
          Color(0xFFD500F9), // Magenta électrique
        ],
        stops: [0.1, 0.5, 0.9],
      ),
    ),
    child: Scaffold(
      backgroundColor: Colors.transparent,
      body: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(vertical: 40, horizontal: 20),
          child: GlassContainer(
            borderRadius: BorderRadius.circular(20),
            blur: 15,
            borderWidth: 1.5,
            width: MediaQuery.of(context).size.width * 0.9,
          
            height: MediaQuery.of(context).size.height * 0.7,
            padding: EdgeInsets.all(20),
            gradient: LinearGradient(
              colors: [
                Colors.white.withOpacity(0.2),
                Colors.white.withOpacity(0.05),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderGradient: LinearGradient(
              colors: [
                Colors.white.withOpacity(0.4),
                Colors.purpleAccent.withOpacity(0.2),
              ],
            ),
            child: Column(
              children: [
                // En-tête (toujours visible)
                Image.asset(
                  "assets/images/logodjaye.png",
                  height: 70,
                ),
                const SizedBox(height: 10),
                const Text(
                  "Inscription",
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                
                // Indicateur de défilement
                const SizedBox(height: 10),
                _buildAnimatedSwipeIcon(),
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
                            decoration: InputDecoration(
                              labelText: "Mot de passe",
                              labelStyle: const TextStyle(color: Colors.white70),
                              prefixIcon: const Icon(Icons.lock, color: Colors.white),
                              suffixIcon: IconButton(
                                icon: Icon(_obscurePassword
                                    ? Icons.visibility_off
                                    : Icons.visibility,
                                    color: Colors.white70),
                                onPressed: () {
                                  setState(() =>
                                      _obscurePassword = !_obscurePassword);
                                },
                              ),
                              filled: true,
                              fillColor: Colors.white.withOpacity(0.2),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide.none,
                              ),
                            ),
                            style: const TextStyle(color: Colors.white),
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
                            decoration: InputDecoration(
                              labelText: "Confirmer le mot de passe",
                              labelStyle: const TextStyle(color: Colors.white70),
                              prefixIcon: const Icon(Icons.lock_outline, color: Colors.white),
                              suffixIcon: IconButton(
                                icon: Icon(_obscureConfirmPassword
                                    ? Icons.visibility_off
                                    : Icons.visibility,
                                    color: Colors.white70),
                                onPressed: () {
                                  setState(() =>
                                      _obscureConfirmPassword = !_obscureConfirmPassword);
                                },
                              ),
                              filled: true,
                              fillColor: Colors.white.withOpacity(0.2),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide.none,
                              ),
                            ),
                            style: const TextStyle(color: Colors.white),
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
                              ? const CircularProgressIndicator(color: Colors.white)
                              : ElevatedButton(
  onPressed: () {},
  style: ElevatedButton.styleFrom(
    backgroundColor: Color(0xFF8E24AA),
    padding: EdgeInsets.symmetric(horizontal: 40, vertical: 15),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    ),
    elevation: 3,
    shadowColor: Color(0xFF9C27B0).withOpacity(0.5),
  ),
  child: Text(
    "S'inscrire",
    style: TextStyle(
      color: Colors.white,
      fontSize: 16,
      fontWeight: FontWeight.w500,
    ),
  ),
),
                          const SizedBox(height: 15),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text(
                                "Déjà un compte ?",
                                style: TextStyle(color: Colors.white),
                              ),
                              GestureDetector(
                                onTap: () => Navigator.pop(context),
                                child: const Text(
                                  " Connectez-vous",
                                  style: TextStyle(
                                      color: Colors.lightBlueAccent,
                                      fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          const Divider(color: Colors.white38),
                          const SizedBox(height: 10),
                          ElevatedButton.icon(
                            onPressed: _signInWithGoogle,
                            icon: Image.asset("assets/images/google-logo.png", height: 22),
                            label: const Text("Connexion avec Google",
                                style: TextStyle(color: Colors.black)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              elevation: 4,
                            ),
                          ),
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
    ),
  );
}
 
  Widget _buildInputField(
    String label, 
    TextEditingController controller, {
    IconData? prefix,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType ?? TextInputType.text,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white70),
        prefixIcon: prefix != null ? Icon(prefix, color: Colors.white) : null,
        filled: true,
        fillColor: Colors.white.withOpacity(0.2),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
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
  Widget _buildAnimatedSwipeIcon() {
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
              color: Colors.white.withOpacity(0.7),
              size: 24,
            ),
          ),
        ),
      );
    },
  );
}
}