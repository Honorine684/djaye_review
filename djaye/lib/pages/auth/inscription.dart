import 'package:djaye/main.dart';
import 'package:djaye/widgets/onbording/animate_background.dart';
import 'package:flutter/material.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:glass_kit/glass_kit.dart';

class Inscription extends StatefulWidget {
  const Inscription({super.key});

  @override
  State<Inscription> createState() => _InscriptionState();
}

class _InscriptionState extends State<Inscription> {
  final _formKey = GlobalKey<FormState>();
  final _nomController = TextEditingController();
  final _prenomController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _pseudoController = TextEditingController();

  bool _obscurePassword = true;
  bool _isLoading = false;

  final Auth _authService = Auth();

  Future<void> _registerUser() async {
    if (!_formKey.currentState!.validate()) return;
    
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
        const SnackBar(content: Text("Inscription réussie !")),
      );
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => MyApp()));

    } catch (e) {
      setState(() => _isLoading = false);
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Erreur lors de l'inscription : ${e.toString()}")),
      );
    }
  }

  Future<void> _signInWithGoogle() async {
    setState(() => _isLoading = true);
    
    try {
      final pseudo = _pseudoController.text.trim();
      
      if (pseudo.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Veuillez entrer un pseudo avant de vous connecter avec Google")),
        );
        setState(() => _isLoading = false);
        return;
      }
      
      await _authService.signInWithGoogle(
        role: 'client',
        pseudo: pseudo,
      );
      
    } catch (e) {
      setState(() => _isLoading = false);
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Erreur de connexion avec Google : ${e.toString()}")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBackgroundDJAYE(
      child: Scaffold(
        backgroundColor: const Color.fromARGB(0, 99, 90, 90),
        body: Stack(
          children: [
            Center(
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: GlassContainer(
                    borderRadius: BorderRadius.circular(20),
                    blur: 15,
                    borderWidth: 1.5,
                    height: 740,
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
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
                        const SizedBox(height: 10),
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
                        const SizedBox(height: 20),
                        Form(
                          key: _formKey,
                          child: Column(
                            children: [
                              _buildInputField("Nom", _nomController,
                                  prefix: Icons.person),
                              const SizedBox(height: 15),
                              _buildInputField("Prénom", _prenomController,
                                  prefix: Icons.person_outline),
                              const SizedBox(height: 15),
                              _buildInputField("Pseudo", _pseudoController,
                                  prefix: Icons.alternate_email),
                              const SizedBox(height: 15),
                              _buildInputField("Email", _emailController,
                                  prefix: Icons.email),
                              const SizedBox(height: 15),
                              _buildInputField("Numéro de téléphone", _phoneController,
                                  prefix: Icons.phone, isNumber: true),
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
                                  if (value == null || value.length < 6) {
                                    return '6 caractères minimum';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 25),
                              _isLoading
                                  ? const CircularProgressIndicator(color: Colors.white)
                                  : ElevatedButton(
                                      onPressed: _registerUser,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(0xFF3D0D91),
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 40, vertical: 15),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                      ),
                                      child: const Text("S'inscrire",
                                      style: TextStyle(color: Colors.white, fontSize: 16)),
                                    ),
                            ],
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
                        /* const SizedBox(height: 20),
                        const Divider(color: Colors.white54),
                        const SizedBox(height: 10),
                        ElevatedButton.icon(
                          onPressed: _signInWithGoogle,
                          icon: Image.asset("assets/images/google-logo.png", height: 24),
                          label: const Text(
                            "S'inscrire avec Google",
                            style: TextStyle(color: Colors.black),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            elevation: 4,
                          ),
                        ), */
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputField(String label, TextEditingController controller,
      {IconData? prefix, bool isNumber = false}) {
    return TextFormField(
      controller: controller,
      keyboardType: isNumber ? TextInputType.phone : TextInputType.text,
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
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'Ce champ est requis';
        }
        return null;
      },
    );
  }
}