import 'package:flutter/material.dart';


class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _specializationController = TextEditingController();
  // final _hospitalController = TextEditingController();
  final _passwordConfirmController = TextEditingController();
  final _firstNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _diplomeController = TextEditingController();
  final _gradeController = TextEditingController();
  final _experienceController = TextEditingController();

  bool _isLoading = false;
  bool _forLogin = true;
  
  List<Map<String, dynamic>> _categories = [];
  List<Map<String, dynamic>> _hospitals = [];
  String? _selectedHospitalId;
  List<String> _selectedCategories = [];

  Future<void> _handleSubmit() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });
      
      try {
        final Auth authService = Auth();
        
        if (_forLogin) {
          // Connexion
          await authService.loginWithEmailAndPassword(
            _emailController.text.trim(),
            _passwordController.text.trim(),
          );
          if (context.mounted) {
            context.go("/navbar");
            // context.go("/navbar/:0");
          }
        } else {
          // Inscription
          // Créer un nouveau DoctorModel
          final newDoctor = DoctorModel(
            firstName: _firstNameController.text.trim(),
            lastName: _lastNameController.text.trim(),
            email: _emailController.text.trim(),
            phoneNumber: _phoneController.text.trim(),
            specialization: _specializationController.text.trim(),
            subSpecializations: [],
            categoryIds: _selectedCategories,
            hospitalId: _selectedHospitalId ?? '',
            experience: int.tryParse(_experienceController.text.trim()) ?? 0,
            diplome: _diplomeController.text.trim(),
            grade: _gradeController.text.trim(),
            imageUrl: '',
            isAvailable: true,
            isVerified: false,
            createdAt: DateTime.now(),
            lastLogin: DateTime.now(),
          );
          
          // Inscrire le médecin
          await authService.createDoctorWithEmailAndPassword(
            newDoctor,
            _passwordController.text.trim(),
          );
          
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text("Inscription réussie! Vous pouvez maintenant vous connecter."),
                backgroundColor: Colors.green.shade600,
              ),
            );
            
            // Rediriger vers la connexion
            setState(() {
              _forLogin = true;
              _clearFields();
            });
          }
        }
      } on FirebaseAuthException catch (e) {
        String errorMessage = "Une erreur est survenue";
        
        // Traduire les messages d'erreur Firebase
        switch (e.code) {
          case 'user-not-found':
            errorMessage = "Aucun utilisateur trouvé avec cet email.";
            break;
          case 'wrong-password':
            errorMessage = "Mot de passe incorrect.";
            break;
          case 'email-already-in-use':
            errorMessage = "Cet email est déjà utilisé par un autre compte.";
            break;
          case 'weak-password':
            errorMessage = "Ce mot de passe est trop faible.";
            break;
          case 'invalid-email':
            errorMessage = "Format d'email invalide.";
            break;
          default:
            errorMessage = e.message ?? "Une erreur est survenue.";
        }
        
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errorMessage),
              backgroundColor: Colors.red.shade600,
            ),
          );
        }
      } catch (e) {
        Text("Erreur non gérée: $e");
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("Une erreur inattendue est survenue."),
              backgroundColor: Colors.red.shade600,
            ),
          );
        }
      } finally {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
  
  void _clearFields() {
    _emailController.clear();
    _passwordController.clear();
    _firstNameController.clear();
    _lastNameController.clear();
    _phoneController.clear();
    _specializationController.clear();
    _diplomeController.clear();
    _gradeController.clear();
    _experienceController.clear();
    _passwordConfirmController.clear();
    _selectedHospitalId = null;
    _selectedCategories = [];
  }

  @override
  void initState() {
    super.initState();
    _loadCategories();
    _loadHospitals();
  }

  Future<void> _loadCategories() async {
    try {
      final CategoryService categoryService = CategoryService();
      final categories = await categoryService.getAllCategories();
      setState(() {
        _categories = categories;
      });
    } catch (e) {
      Text("Erreur lors du chargement des catégories: $e");
    }
  }

  Future<void> _loadHospitals() async {
    try {
      final Auth authService = Auth();
      final hospitals = await authService.getAllHospitals();
      setState(() {
        _hospitals = hospitals;
      });
    } catch (e) {
      Text("Erreur lors du chargement des hôpitaux: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _forLogin 
          ? null 
          : AppBar(
              title: Text(
                "Inscription du médecin",
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              if (_forLogin) ...[
                const SizedBox(height: 40),
                Text(
                  "Mediclinique",
                  style: GoogleFonts.quicksand(
                    color: Colors.blue.shade300,
                    fontSize: 30,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 15),
                Text(
                  "Espace Médecin",
                  style: GoogleFonts.poppins(
                    color: Colors.grey.shade600,
                    fontSize: 16,
                  ),
                ),
              ],

              const SizedBox(height: 30),

              // Email (pour tous)
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: "Email",
                  labelStyle: GoogleFonts.poppins(color: Colors.grey),
                  hintStyle: GoogleFonts.poppins(color: Colors.grey.shade300),
                  prefixIcon: Icon(Icons.email, color: Colors.grey.shade400),
                  enabledBorder: OutlineInputBorder(
                    borderSide: BorderSide(
                      color: Colors.grey.shade200,
                      width: 1.0,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(
                      color: Colors.grey.shade300,
                      width: 1.0,
                    ),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return "Email requis";
                  }
                  // Validation simple du format email
                  if (!value.contains('@') || !value.contains('.')) {
                    return "Format d'email invalide";
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              
              // Mot de passe (pour tous)
              TextFormField(
                controller: _passwordController,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: "Mot De Passe",
                  labelStyle: GoogleFonts.poppins(color: Colors.grey),
                  hintStyle: GoogleFonts.poppins(color: Colors.grey.shade300),
                  prefixIcon: Icon(Icons.lock, color: Colors.grey.shade400),
                  enabledBorder: OutlineInputBorder(
                    borderSide: BorderSide(
                      color: Colors.grey.shade200,
                      width: 1.0,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(
                      color: Colors.grey.shade300,
                      width: 1.0,
                    ),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return "Mot de Passe requis";
                  }
                  if (!_forLogin && value.length < 6) {
                    return "Le mot de passe doit contenir au moins 6 caractères";
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              
              // Confirmation du mot de passe (inscription uniquement)
              if (!_forLogin) ...[
                TextFormField(
                  controller: _passwordConfirmController,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: "Confirmer Mot De Passe",
                    labelStyle: GoogleFonts.poppins(color: Colors.grey),
                    hintStyle: GoogleFonts.poppins(color: Colors.grey.shade300),
                    prefixIcon: Icon(Icons.lock_outline, color: Colors.grey.shade400),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(
                        color: Colors.grey.shade200,
                        width: 1.0,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(
                        color: Colors.grey.shade300,
                        width: 1.0,
                      ),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return "Confirmation de Mot de Passe requise";
                    } else if (value != _passwordController.text) {
                      return "Les mots de passe ne correspondent pas";
                    } else {
                      return null;
                    }
                  },
                ),
                const SizedBox(height: 30),
                
                // Section d'information personnelle
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    "Informations personnelles",
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600,
                      color: Colors.blue.shade700,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _lastNameController,
                        keyboardType: TextInputType.text,
                        decoration: InputDecoration(
                          labelText: "Nom",
                          labelStyle: GoogleFonts.poppins(color: Colors.grey),
                          hintStyle: GoogleFonts.poppins(color: Colors.grey.shade300),
                          enabledBorder: OutlineInputBorder(
                            borderSide: BorderSide(
                              color: Colors.grey.shade200,
                              width: 1.0,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderSide: BorderSide(
                              color: Colors.grey.shade300,
                              width: 1.0,
                            ),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return "Nom requis";
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: TextFormField(
                        controller: _firstNameController,
                        keyboardType: TextInputType.text,
                        decoration: InputDecoration(
                          labelText: "Prénom",
                          labelStyle: GoogleFonts.poppins(color: Colors.grey),
                          hintStyle: GoogleFonts.poppins(color: Colors.grey.shade300),
                          enabledBorder: OutlineInputBorder(
                            borderSide: BorderSide(
                              color: Colors.grey.shade200,
                              width: 1.0,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderSide: BorderSide(
                              color: Colors.grey.shade300,
                              width: 1.0,
                            ),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return "Prénom requis";
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: "Numéro de téléphone",
                    labelStyle: GoogleFonts.poppins(color: Colors.grey),
                    hintStyle: GoogleFonts.poppins(color: Colors.grey.shade300),
                    prefixIcon: Icon(Icons.phone, color: Colors.grey.shade400),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(
                        color: Colors.grey.shade200,
                        width: 1.0,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(
                        color: Colors.grey.shade300,
                        width: 1.0,
                      ),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return "Numéro de téléphone requis";
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 30),
                
                // Section d'information professionnelle
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    "Informations professionnelles",
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600,
                      color: Colors.blue.shade700,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                
                // Champ hôpital (dropdown)
                DropdownButtonFormField<String>(
                  decoration: InputDecoration(
                    labelText: "Hôpital",
                    labelStyle: GoogleFonts.poppins(color: Colors.grey),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(
                        color: Colors.grey.shade200,
                        width: 1.0,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(
                        color: Colors.grey.shade300,
                        width: 1.0,
                      ),
                    ),
                  ),
                  isExpanded: true,
                  hint: Text(
                    "Sélectionnez votre hôpital",
                    style: GoogleFonts.poppins(color: Colors.grey.shade400),
                  ),
                  value: _selectedHospitalId,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return "Sélection d'un hôpital requise";
                    }
                    return null;
                  },
                  items: _hospitals.map((hospital) {
                    return DropdownMenuItem<String>(
                      value: hospital['id'],
                      child: Text(
                        hospital['name'],
                        style: GoogleFonts.poppins(),
                      ),
                    );
                  }).toList(),
                  onChanged: (String? newValue) {
                    setState(() {
                      _selectedHospitalId = newValue;
                    });
                  },
                ),
                const SizedBox(height: 20),
                
                // Champ spécialisation (dropdown avec recherche)
                DropdownButtonFormField<String>(
                  decoration: InputDecoration(
                    labelText: "Spécialité",
                    labelStyle: GoogleFonts.poppins(color: Colors.grey),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(
                        color: Colors.grey.shade200,
                        width: 1.0,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(
                        color: Colors.grey.shade300,
                        width: 1.0,
                      ),
                    ),
                  ),
                  isExpanded: true,
                  hint: Text(
                    "Sélectionnez votre spécialité principale",
                    style: GoogleFonts.poppins(color: Colors.grey.shade400),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return "Spécialité requise";
                    }
                    return null;
                  },
                  items: _categories.map((category) {
                    return DropdownMenuItem<String>(
                      value: category['name'],
                      child: Text(
                        category['name'],
                        style: GoogleFonts.poppins(),
                      ),
                    );
                  }).toList(),
                  onChanged: (String? newValue) {
                    setState(() {
                      _specializationController.text = newValue ?? '';
                    });
                  },
                ),
                const SizedBox(height: 20),
                
                // Sous-spécialités (multi-select)
                FormField<List<String>>(
                  initialValue: _selectedCategories,
                  validator: (value) {
                    // Validation optionnelle pour les sous-spécialités
                    return null;
                  },
                  builder: (FormFieldState<List<String>> state) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Sous-spécialités (optionnel)",
                          style: GoogleFonts.poppins(
                            color: Colors.grey.shade700,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey.shade200),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: _categories.map((category) {
                              final isSelected = _selectedCategories.contains(category['id']);
                              return FilterChip(
                                label: Text(
                                  category['name'],
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    color: isSelected ? Colors.white : Colors.grey.shade700,
                                  ),
                                ),
                                selected: isSelected,
                                onSelected: (bool selected) {
                                  setState(() {
                                    if (selected) {
                                      _selectedCategories.add(category['id']);
                                    } else {
                                      _selectedCategories.remove(category['id']);
                                    }
                                    state.didChange(_selectedCategories);
                                  });
                                },
                                backgroundColor: Colors.grey.shade100,
                                selectedColor: Colors.blue.shade400,
                                checkmarkColor: Colors.white,
                              );
                            }).toList(),
                          ),
                        ),
                        if (state.hasError)
                          Padding(
                            padding: const EdgeInsets.only(left: 12, top: 8),
                            child: Text(
                              state.errorText!,
                              style: TextStyle(
                                color: Colors.red.shade700,
                                fontSize: 12,
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 20),
                
                // Experience
                TextFormField(
                  controller: _experienceController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: "Années d'expérience",
                    labelStyle: GoogleFonts.poppins(color: Colors.grey),
                    hintStyle: GoogleFonts.poppins(color: Colors.grey.shade300),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(
                        color: Colors.grey.shade200,
                        width: 1.0,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(
                        color: Colors.grey.shade300,
                        width: 1.0,
                      ),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return "Années d'expérience requises";
                    }
                    if (int.tryParse(value) == null) {
                      return "Veuillez entrer un nombre valide";
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                
                // Diplôme
                TextFormField(
                  controller: _diplomeController,
                  keyboardType: TextInputType.text,
                  decoration: InputDecoration(
                    labelText: "Diplôme",
                    labelStyle: GoogleFonts.poppins(color: Colors.grey),
                    hintStyle: GoogleFonts.poppins(color: Colors.grey.shade300),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(
                        color: Colors.grey.shade200,
                        width: 1.0,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(
                        color: Colors.grey.shade300,
                        width: 1.0,
                      ),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return "Diplôme requis";
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                
                // Grade
                TextFormField(
                  controller: _gradeController,
                  keyboardType: TextInputType.text,
                  decoration: InputDecoration(
                    labelText: "Grade",
                    labelStyle: GoogleFonts.poppins(color: Colors.grey),
                    hintStyle: GoogleFonts.poppins(color: Colors.grey.shade300),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(
                        color: Colors.grey.shade200,
                        width: 1.0,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(
                        color: Colors.grey.shade300,
                        width: 1.0,
                      ),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return "Grade requis";
                    }
                    return null;
                  },
                ),
              ],
              
              const SizedBox(height: 30),
              
              // Bouton d'action
              Container(
                margin: const EdgeInsets.only(top: 10, bottom: 20),
                width: double.infinity,
                child: ElevatedButton(
                  style: ButtonStyle(
                    padding: WidgetStateProperty.all(const EdgeInsets.all(15)),
                    backgroundColor: WidgetStateProperty.all(
                      Colors.blue.shade500,
                    ),
                    textStyle: WidgetStateProperty.all(
                      GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    shape: WidgetStateProperty.all(
                      RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    elevation: WidgetStateProperty.all(0),
                  ),
                  onPressed: _isLoading ? null : _handleSubmit,
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Text(
                          _forLogin ? "Se connecter" : "S'inscrire",
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
              
              // Lien pour basculer entre connexion et inscription
              TextButton(
                onPressed: () {
                  setState(() {
                    _forLogin = !_forLogin;
                  });
                },
                child: Text(
                  _forLogin
                      ? "Je n'ai pas de compte, S'inscrire"
                      : "J'ai déjà un compte, Connexion",
                  style: GoogleFonts.poppins(color: Colors.blue.shade700),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}