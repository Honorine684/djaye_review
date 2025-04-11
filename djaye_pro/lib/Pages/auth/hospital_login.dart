import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:mediclinic/models/hospital.dart';
import 'package:mediclinic/services/firebase/auth_services.dart';
import 'package:mediclinic/widgets/map_picker_widget.dart';

class HospitalLoginScreen extends StatefulWidget {
  const HospitalLoginScreen({super.key});

  @override
  State<HospitalLoginScreen> createState() => _HospitalLoginScreenState();
}

class _HospitalLoginScreenState extends State<HospitalLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _passwordConfirmController = TextEditingController();
  final _phoneController = TextEditingController();
  final _websiteController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _generalDoctorFirstnameController = TextEditingController();
  final _generalDoctorLastnameController = TextEditingController();

  // Variables pour la localisation
  double _latitude = 0.0;
  double _longitude = 0.0;
  bool _locationSelected = false;

  bool _isLoading = false;
  bool _forLogin = true;
  bool _showLocationPicker = false; // Pour gérer l'étape 2 de l'inscription

  // Méthode pour ouvrir le sélecteur de carte
  void _openMapPicker() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MapPicker(
          initialLatitude: _latitude,
          initialLongitude: _longitude,
          onLocationSelected: (lat, lng) {
            setState(() {
              _latitude = lat;
              _longitude = lng;
              _locationSelected = true;
            });
          },
        ),
      ),
    );

    // Si un résultat est retourné (optionnel)
    if (result != null && result is Map<String, double>) {
      setState(() {
        _latitude = result['latitude']!;
        _longitude = result['longitude']!;
        _locationSelected = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Text(
                "Mediclinique",
                style: GoogleFonts.quicksand(
                  color: Colors.blue.shade300,
                  fontSize: 30,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                "Portail Hôpital",
                style: GoogleFonts.quicksand(
                  color: Colors.grey.shade600,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 20),

              // Écran de connexion
              if (_forLogin) ...[
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: "Email",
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
                      return "Email requis";
                    }
                    if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$')
                        .hasMatch(value)) {
                      return "Email invalide";
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _passwordController,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: "Mot De Passe",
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
                      return "Mot de Passe requis";
                    }
                    return null;
                  },
                ),
              ],

              // Étape 1 d'inscription - Informations générales
              if (!_forLogin && !_showLocationPicker) ...[
                TextFormField(
                  controller: _nameController,
                  keyboardType: TextInputType.text,
                  decoration: InputDecoration(
                    labelText: "Nom de l'hôpital",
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
                      return "Nom de l'hôpital requis";
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: "Numéro de téléphone",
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
                      return "Numéro de téléphone requis";
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _websiteController,
                  keyboardType: TextInputType.url,
                  decoration: InputDecoration(
                    labelText: "Site web",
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
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _descriptionController,
                  keyboardType: TextInputType.multiline,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: "Description",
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
                      return "Description requise";
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _generalDoctorFirstnameController,
                  keyboardType: TextInputType.text,
                  decoration: InputDecoration(
                    labelText: "Prénom du médecin général",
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
                      return "Prénom du médecin général requis";
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _generalDoctorLastnameController,
                  keyboardType: TextInputType.text,
                  decoration: InputDecoration(
                    labelText: "Nom du médecin général",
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
                      return "Nom du médecin général requis";
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: "Email",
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
                      return "Email requis";
                    }
                    if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$')
                        .hasMatch(value)) {
                      return "Email invalide";
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _passwordController,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: "Mot De Passe",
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
                      return "Mot de Passe requis";
                    }
                    if (value.length < 6) {
                      return "Le mot de passe doit comporter au moins 6 caractères";
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _passwordConfirmController,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: "Confirmer Mot De Passe",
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
                      return "Confirmation de Mot de Passe requis";
                    } else if (value != _passwordController.text) {
                      return "Mot de Passe non conforme à celui entré";
                    }
                    return null;
                  },
                ),
              ],

              // Étape 2 d'inscription - Sélection de localisation
              if (!_forLogin && _showLocationPicker) ...[
                Text(
                  "Localisation de l'hôpital",
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey.shade700,
                  ),
                ),
                const SizedBox(height: 20),

                // Affichage des coordonnées sélectionnées
                Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Coordonnées sélectionnées:",
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w500,
                          color: Colors.grey.shade700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (_locationSelected) ...[
                        Text(
                          "Latitude: ${_latitude.toStringAsFixed(6)}",
                          style: GoogleFonts.poppins(
                            color: Colors.grey.shade700,
                          ),
                        ),
                        Text(
                          "Longitude: ${_longitude.toStringAsFixed(6)}",
                          style: GoogleFonts.poppins(
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ] else ...[
                        Text(
                          "Aucune localisation sélectionnée",
                          style: GoogleFonts.poppins(
                            color: Colors.red.shade400,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Bouton pour ouvrir le sélecteur de carte
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _openMapPicker,
                    icon: const Icon(Icons.map),
                    label: Text(
                      _locationSelected
                          ? "Modifier la localisation"
                          : "Sélectionner sur la carte",
                      style: GoogleFonts.poppins(),
                    ),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      backgroundColor: Colors.blue.shade400,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],

              Container(
                margin: const EdgeInsets.only(top: 20, bottom: 15),
                width: double.infinity,
                child: ElevatedButton(
                  style: ButtonStyle(
                    padding: WidgetStateProperty.all(const EdgeInsets.all(15)),
                    backgroundColor: WidgetStateProperty.all(
                      Colors.green.shade200,
                    ),
                    textStyle: WidgetStateProperty.all(
                      GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    shape: WidgetStateProperty.all(
                      RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(0),
                      ),
                    ),
                  ),
                  onPressed: _isLoading
                      ? null
                      : () async {
                          if (_formKey.currentState!.validate()) {
                            if (!_forLogin && !_showLocationPicker) {
                              // Première étape validée, montrer le sélecteur de localisation
                              setState(() {
                                _showLocationPicker = true;
                              });
                              return;
                            }

                            if (!_forLogin &&
                                _showLocationPicker &&
                                !_locationSelected) {
                              // Vérifier que la localisation a été sélectionnée
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                      "Veuillez sélectionner une localisation"),
                                  behavior: SnackBarBehavior.floating,
                                  backgroundColor: Colors.red.shade300,
                                ),
                              );
                              return;
                            }

                            setState(() {
                              _isLoading = true;
                            });

                            try {
                              if (_forLogin) {
                                
                                try {
                                  setState(() {
                                    _isLoading = true;
                                  });

                                  // Gérer la connexion et la vérification en une étape
                                  bool isHospital = await Auth()
                                      .loginWithEmailAndPasswordAndCheckType(
                                    _emailController.text,
                                    _passwordController.text,
                                  );

                                  if (isHospital) {
                                    // C'est bien un hôpital, on peut rediriger
                                    if (context.mounted) {
                                      context.go("/navbar");
                                      // context.go("/navbar/:0");
                                    }
                                  } else {
                                    // Ce n'est pas un hôpital, on affiche l'erreur
                                    if (context.mounted) {
                                      setState(() {
                                        _isLoading = false;
                                      });

                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                              "Ce compte n'est pas enregistré comme un hôpital"),
                                          behavior: SnackBarBehavior.floating,
                                          backgroundColor: Colors.red.shade300,
                                          showCloseIcon: true,
                                        ),
                                      );
                                    }
                                  }
                                } on FirebaseAuthException catch (e) {
                                  // Erreur d'authentification Firebase
                                  if (context.mounted) {
                                    setState(() {
                                      _isLoading = false;
                                    });

                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text("${e.message}"),
                                        behavior: SnackBarBehavior.floating,
                                        backgroundColor: Colors.red.shade300,
                                        showCloseIcon: true,
                                      ),
                                    );
                                  }
                                } catch (e) {
                                  // Autres erreurs
                                  if (context.mounted) {
                                    setState(() {
                                      _isLoading = false;
                                    });

                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content:
                                            Text("Une erreur est survenue: $e"),
                                        behavior: SnackBarBehavior.floating,
                                        backgroundColor: Colors.red.shade300,
                                        showCloseIcon: true,
                                      ),
                                    );
                                  }
                                }
                              } else {
                                // Créer le modèle d'hôpital avec les nouvelles informations
                                GeoPoint location =
                                    GeoPoint(_latitude, _longitude);

                                HospitalModel hospital =
                                    HospitalModel.empty.copyWith(
                                  name: _nameController.text,
                                  phoneNumber: _phoneController.text,
                                  email: _emailController.text,
                                  website: _websiteController.text,
                                  description: _descriptionController.text,
                                  generalDoctorFirstname:
                                      _generalDoctorFirstnameController.text,
                                  generalDoctorLastname:
                                      _generalDoctorLastnameController.text,
                                  location: location,
                                  isVerified: false,
                                  lastLogin: DateTime.now(),
                                  createdAt: DateTime.now(),
                                );

                                await Auth()
                                    .createUserWithEmailAndDetailsAsHospital(
                                  hospital,
                                  _passwordController.text,
                                );

                                // Rediriger vers la page de connexion après inscription
                                setState(() {
                                  _forLogin = true;
                                  _showLocationPicker = false;
                                  _isLoading = false;
                                });

                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                        "Inscription réussie, vous pouvez maintenant vous connecter"),
                                    behavior: SnackBarBehavior.floating,
                                    backgroundColor: Colors.green.shade300,
                                    showCloseIcon: true,
                                  ),
                                );
                              }
                            } catch (e) {
                              setState(() {
                                _isLoading = false;
                              });
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text("Une erreur est survenue: $e"),
                                  behavior: SnackBarBehavior.floating,
                                  backgroundColor: Colors.red.shade300,
                                  showCloseIcon: true,
                                ),
                              );
                            }
                          }
                        },
                  child: _isLoading
                      ? const CircularProgressIndicator()
                      : Text(
                          _forLogin
                              ? "Se connecter"
                              : (_showLocationPicker
                                  ? "S'inscrire"
                                  : "Continuer"),
                          style: GoogleFonts.poppins(
                            fontSize: 20,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),

              // Bouton retour pour l'inscription à plusieurs étapes
              if (!_forLogin && _showLocationPicker)
                TextButton(
                  onPressed: () {
                    setState(() {
                      _showLocationPicker = false;
                    });
                  },
                  child: Text(
                    "Retour",
                    style: GoogleFonts.poppins(color: Colors.blueAccent),
                  ),
                ),

              // Bouton pour basculer entre connexion et inscription
              TextButton(
                onPressed: () {
                  setState(() {
                    _forLogin = !_forLogin;
                    _showLocationPicker = false;
                  });
                },
                child: Text(
                  _forLogin
                      ? "Je n'ai pas de compte, S'inscrire"
                      : "J'ai déjà un compte, Connexion",
                  style: GoogleFonts.poppins(color: Colors.blueAccent),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
