import 'package:djaye/main.dart';
import 'package:djaye/pages/auth/inscription.dart';
import 'package:flutter/material.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:glass_kit/glass_kit.dart';
import 'package:provider/provider.dart';
import 'package:djaye/providers/theme_provider.dart';

class Connexion extends StatefulWidget {
  const Connexion({super.key});

  @override
  State<Connexion> createState() => _ConnexionState();
}

class _ConnexionState extends State<Connexion> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _isLoading = false;

  final Auth _authService = Auth();

  Future<void> _loginUser() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      await _authService.signinWithEmailAndPassword(
        _emailController.text.trim(),
        _passwordController.text.trim(),
      );
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (context) => MyApp()));
    } catch (e) {
      setState(() => _isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Erreur de connexion : ${e.toString()}")),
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
        SnackBar(
            content: Text("Erreur de connexion avec Google : ${e.toString()}")),
      );
    }
  }

  Future<void> _resetPassword() async {
    final email = _emailController.text.trim();

    if (email.isEmpty || !email.contains("@")) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Veuillez entrer un email valide")),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      await _authService.sendPasswordResetEmail(email);

      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text("Email envoyé"),
            content: Text(
              "Un lien de réinitialisation a été envoyé à votre adresse email $email. "
              "Veuillez vérifier votre boîte de réception.",
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("OK"),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final bool isDarkMode = themeProvider.isDarkMode;

    return Scaffold(
      body: Stack(
        children: [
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
                /* boxShadow: isDarkMode
                    ? []
                    : [
                        BoxShadow(
                          color: Color(0xFFFF6B7A).withOpacity(0.3),
                          blurRadius: 30,
                          spreadRadius: 10,
                        ),
                      ], */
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
                /* boxShadow: isDarkMode
                    ? []
                    : [
                        BoxShadow(
                          color: Color(0xFFE91E63).withOpacity(0.3),
                          blurRadius: 40,
                          spreadRadius: 15,
                        ),
                      ], */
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
                /* boxShadow: isDarkMode
                    ? []
                    : [
                        BoxShadow(
                          color: Color(0xFF6C4BFB).withOpacity(0.3),
                          blurRadius: 25,
                          spreadRadius: 8,
                        ),
                      ], */
              ),
            ),
          ),

          // Formulaire de connexion
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 25),
              child: GlassContainer(
                height: MediaQuery.of(context).size.height * 0.7,
                width: double.infinity,
                blur: isDarkMode ? 15 : 10,
                borderRadius: BorderRadius.circular(30),
                padding: const EdgeInsets.symmetric(horizontal: 28),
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
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      "Connexion",
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: isDarkMode ? Colors.white : Color(0xFF1D1D1D),
                      ),
                    ),
                    const SizedBox(height: 30),
                    Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          _buildGlassInput(
                            controller: _emailController,
                            label: "Email",
                            icon: Icons.email,
                            keyboardType: TextInputType.emailAddress,
                            isDarkMode: isDarkMode,
                            validator: (value) =>
                                value == null || !value.contains("@")
                                    ? 'Entrez un email valide'
                                    : null,
                          ),
                          const SizedBox(height: 16),
                          _buildGlassInput(
                            controller: _passwordController,
                            label: "Mot de passe",
                            icon: Icons.lock,
                            obscureText: _obscurePassword,
                            isDarkMode: isDarkMode,
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_off
                                    : Icons.visibility,
                                color: isDarkMode
                                    ? Colors.white70
                                    : Color(0xFF757575),
                              ),
                              onPressed: () => setState(() {
                                _obscurePassword = !_obscurePassword;
                              }),
                            ),
                            validator: (value) =>
                                value == null || value.length < 6
                                    ? 'Mot de passe trop court'
                                    : null,
                          ),
                          const SizedBox(height: 15),
                          Align(
                            alignment: Alignment.centerRight,
                            child: GestureDetector(
                              onTap: _resetPassword,
                              child: Text(
                                "Mot de passe oublié ?",
                                style: TextStyle(
                                  color: isDarkMode
                                      ? Colors.lightBlueAccent
                                      : Color(0xFF6C4BFB),
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 15),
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
                                /* boxShadow: isDarkMode
                                    ? []
                                    : [
                                        BoxShadow(
                                          color: Color(0xFFE94D97).withOpacity(0.3),
                                          blurRadius: 12,
                                          offset: Offset(0, 4),
                                        ),
                                      ], */
                              ),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: _loginUser,
                                  child: Center(
                                    child: Text(
                                      "Se connecter",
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
                          "Pas encore de compte ? ",
                          style: TextStyle(
                            color: isDarkMode ? Colors.white : Color(0xFF757575),
                          ),
                        ),
                        GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const Inscription()),
                            );
                          },
                          child: Text(
                            "S'inscrire",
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
                      icon: Image.asset("assets/images/google-logo.png",
                          height: 22),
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
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        elevation: isDarkMode ? 4 : 2,
                        shadowColor: isDarkMode ? Colors.black.withOpacity(0.1) : Colors.black.withOpacity(0.5),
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

  Widget _buildGlassInput({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required bool isDarkMode,
    TextInputType keyboardType = TextInputType.text,
    bool obscureText = false,
    Widget? suffixIcon,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      style: TextStyle(
        color: isDarkMode ? Colors.white : Color(0xFF1D1D1D),
      ),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(
          color: isDarkMode ? Colors.white70 : Color(0xFF757575),
        ),
        prefixIcon: Icon(
          icon,
          color: isDarkMode ? Colors.white : Color(0xFF6C4BFB),
        ),
        suffixIcon: suffixIcon,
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
      validator: validator,
    );
  }
}