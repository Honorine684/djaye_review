// screens/payment_form_screen.dart
import 'package:djaye/payement/bgrounAnime.dart';
import 'package:djaye/payement/composantUI.dart';
import 'package:djaye/payement/kkiapay_webview.dart';
import 'package:djaye/payement/paymentConfirmationScreen.dart';
import 'package:flutter/material.dart';



class PaymentFormScreen extends StatefulWidget {
  final double totalAmount;
  
  const PaymentFormScreen({
    Key? key,
    required this.totalAmount,
  }) : super(key: key);
  
  @override
  State<PaymentFormScreen> createState() => _PaymentFormScreenState();
}

class _PaymentFormScreenState extends State<PaymentFormScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  String _selectedPaymentMethod = 'mobileMoneyMTN';
  
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  
  @override
  void dispose() {
    // Libérer les contrôleurs
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }
  // Simulation du processus de paiement
  void _processPayment() {
  if (_formKey.currentState!.validate()) {
    if (_selectedPaymentMethod == 'kkiapay') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => KkiapayWebView(
            name: _nameController.text.trim(),
            email: _emailController.text.trim(),
            phone: _phoneController.text.trim(),
            amount: widget.totalAmount.toInt(),
          ),
        ),
      );
    } else {
      setState(() => _isLoading = true);
      Future.delayed(const Duration(seconds: 2), () {
        setState(() => _isLoading = false);
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => const PaymentConfirmationScreen(),
          ),
        );
      });
    }
  }
}

  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Paiement DJAYE 💳'),
      ),
      body: DjayeBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Conteneur affichant le montant
                GlassContainer(
                  padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Montant à payer',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        '${widget.totalAmount.toStringAsFixed(0)} FCFA',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                
                const SizedBox(height: 24),
                
                // Formulaire de paiement avec effet verre
                GlassContainer(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Section infos personnelles
                        const Text(
                          'Informations personnelles',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        
                        const SizedBox(height: 20),
                        
                        // Nom complet
                        TextFormField(
                          controller: _nameController,
                          decoration: _buildInputDecoration('Nom complet', Icons.person_outline),
                          style: const TextStyle(color: Colors.white),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Veuillez entrer votre nom';
                            }
                            return null;
                          },
                        ),
                        
                        const SizedBox(height: 16),
                        
                        // Numéro de téléphone
                        TextFormField(
                          controller: _phoneController,
                          decoration: _buildInputDecoration('Numéro de téléphone', Icons.phone_outlined),
                          keyboardType: TextInputType.phone,
                          style: const TextStyle(color: Colors.white),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Veuillez entrer votre numéro';
                            }
                            return null;
                          },
                        ),
                        
                        const SizedBox(height: 16),
                        
                        // Email
                        TextFormField(
                          controller: _emailController,
                          decoration: _buildInputDecoration('Email', Icons.email_outlined),
                          keyboardType: TextInputType.emailAddress,
                          style: const TextStyle(color: Colors.white),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Veuillez entrer votre email';
                            } else if (!value.contains('@')) {
                              return 'Veuillez entrer un email valide';
                            }
                            return null;
                          },
                        ),
                        
                        const SizedBox(height: 30),
                        
                        // Section mode de paiement
                        const Text(
                          'Mode de paiement',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        
                        const SizedBox(height: 16),
                        
                        // Options de paiement
                        Column(
                          children: [
                            // MTN Mobile Money
                            _buildPaymentMethodTile(
                              title: 'MTN Mobile Money',
                              value: 'mobileMoneyMTN',
                              icon: Icons.phone_android, // Example icon
                              iconColor: Colors.yellow,
                            ),
                            
                            const SizedBox(height: 12),
                            
                            _buildPaymentMethodTile(
                              title: 'Moov Money',
                              value: 'mobileMoneyMoov',
                              icon: Icons.account_balance_wallet, // Example icon
                              iconColor: Colors.blue,
                            ),
                            const SizedBox(height: 12),
                            _buildPaymentMethodTile(
                              title: 'Kkiapay',
                              value: 'kkiapay',
                              icon: Icons.credit_card,
                              iconColor: Colors.green,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                
                const SizedBox(height: 24),
                
                // Bouton de paiement néon
                NeonButton(
                  text: 'Procéder au paiement',
                  isLoading: _isLoading,
                  onPressed: _processPayment,
                ),
                
                const SizedBox(height: 16),
                
                // Note de sécurité
                Center(
                  child: Text(
                    'Paiement 100% sécurisé',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.7),
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
  
  // Style des champs de texte
   InputDecoration _buildInputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: Colors.white.withOpacity(0.7)),
      prefixIcon: Icon(icon, color: Colors.white.withOpacity(0.7)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide(color: Colors.white.withOpacity(0.3)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: Color(0xFFFF3E9D), width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: Colors.red, width: 1),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: Colors.red, width: 2),
      ),
      filled: true,
      fillColor: Colors.black.withOpacity(0.3),
      errorStyle: const TextStyle(color: Colors.redAccent),
    );
  }
  
  Widget _buildPaymentMethodTile({
  required String title,
  required String value,
  required IconData icon,
  required Color iconColor,
}) {
  return GestureDetector(
    onTap: () {
      setState(() {
        _selectedPaymentMethod = value;
      });
    },
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: _selectedPaymentMethod == value
            ? Colors.white.withOpacity(0.2)
            : Colors.black.withOpacity(0.1),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: _selectedPaymentMethod == value
              ? const Color(0xFFFF3E9D)
              : Colors.transparent,
          width: 2,
        ),
      ),
      child: Row(
        children: [
          // Icône du mode de paiement
          CircleAvatar(
            backgroundColor: iconColor,
            child: Icon(
              Icons.payment, // Remplace par une icône spécifique si nécessaire
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 16),
          // Titre du mode de paiement
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    ),
  );
}
}