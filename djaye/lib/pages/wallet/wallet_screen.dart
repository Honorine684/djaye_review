import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:djaye/providers/theme_constants.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:intl/intl.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'package:kkiapay_flutter_sdk/kkiapay_flutter_sdk.dart';
import 'package:djaye/pages/wallet/transaction_detail_screen.dart';

class WalletScreen extends StatefulWidget {
  final int initialTab;
  
  const WalletScreen({
    Key? key, 
    this.initialTab = 0,
  }) : super(key: key);

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> with SingleTickerProviderStateMixin {
  final TextEditingController _amountController = TextEditingController();
  late TabController _tabController;
  
  bool _isLoading = false;
  double _userBalance = 0.0;
  List<Map<String, dynamic>> _transactions = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTab,
    );
    _loadUserData();
    _loadTransactions();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    try {
      final User? currentUser = Auth().currentUser;
      if (currentUser != null) {
        DocumentSnapshot userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(currentUser.uid)
            .get();

        if (userDoc.exists) {
          setState(() {
            _userBalance = (userDoc.get('solde') ?? 0).toDouble();
          });
        }
      }
    } catch (e) {
      print("Erreur lors de la récupération du solde: $e");
    }
  }

  Future<void> _loadTransactions() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final User? currentUser = Auth().currentUser;
      if (currentUser == null) {
        throw Exception('Utilisateur non connecté');
      }

      // Récupérer les transactions depuis Firestore
      final QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('transactions')
          .where('userId', isEqualTo: currentUser.uid)
          .orderBy('date', descending: true)
          .get();

      if (snapshot.docs.isEmpty) {
        setState(() {
          _transactions = [];
          _isLoading = false;
        });
        return;
      }

      final List<Map<String, dynamic>> transactions = snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        
        // Formatter la date
        String formattedDate = '';
        if (data['date'] != null) {
          try {
            final DateTime date = DateTime.parse(data['date']);
            formattedDate = '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
          } catch (e) {
            formattedDate = data['date'] ?? '';
          }
        }

        // Créer un objet transaction formaté pour l'affichage
        return {
          'id': doc.id,
          'type': data['type'] ?? 'Inconnu',
          'amount': (data['amount'] ?? 0).toDouble(),
          'date': formattedDate,
          'status': data['status'] ?? 'Inconnu',
          'method': data['method'] ?? 'N/A',
          'reference': data['reference'] ?? 'N/A',
          'description': data['description'] ?? '',
        };
      }).toList();

      setState(() {
        _transactions = transactions;
        _isLoading = false;
      });
    } catch (e) {
      print("Erreur lors du chargement des transactions: $e");
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur lors du chargement des transactions: $e')),
      );
    }
  }

  void _handlePaymentCallback(Map<String, dynamic> response, BuildContext context) async {
    print("KKiaPay response: $response");

    if (response['status'] == PAYMENT_SUCCESS) {
      String transactionId = response['transactionId'];
      int amount = response['requestData']['amount'];

      try {
        final User? currentUser = Auth().currentUser;
        if (currentUser == null) {
          throw Exception('Utilisateur non connecté');
        }

        // Mettre à jour le solde dans Firestore
        await FirebaseFirestore.instance.collection('users').doc(currentUser.uid).update({
          'solde': FieldValue.increment(amount.toDouble()),
        });

        // Enregistrer la transaction dans Firestore
        await FirebaseFirestore.instance.collection('transactions').add({
          'userId': currentUser.uid,
          'amount': amount.toDouble(),
          'type': 'Rechargement',
          'date': DateTime.now().toIso8601String(),
          'status': 'Réussi',
          'method': 'KKiaPay',
          'reference': transactionId,
          'description': 'Rechargement de solde via KKiaPay',
        });

        // Recharger les données
        await _loadUserData();
        await _loadTransactions();

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Rechargement de $amount FCFA réussi!')),
        );
      } catch (e) {
        print("Erreur lors de l'enregistrement de la transaction: $e");
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors de l\'enregistrement de la transaction: $e')),
        );
      }
    } else if (response['status'] == PAYMENT_CANCELLED) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Paiement annulé')),
      );
    }
  }

  void _initiatePayment() async{
    if (_amountController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez entrer un montant')),
      );
      return;
    }

    int amount = int.tryParse(_amountController.text) ?? 0;
    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez entrer un montant valide')),
      );
      return;
    }

    final currentUser = Auth().currentUser;
    if (currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Utilisateur non connecté')),
      );
      return;
    }

    setState(() {
    _isLoading = true;
  });

  try {
    // Récupérer les informations de l'utilisateur depuis Firestore
    DocumentSnapshot userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(currentUser.uid)
        .get();

    if (!userDoc.exists) {
      throw Exception("Impossible de récupérer les informations de l'utilisateur");
    }

    final userData = userDoc.data() as Map<String, dynamic>;
    
    final nom = userData['nom'] ?? '';
    final prenom = userData['prenom'] ?? '';
    final fullName = '$prenom $nom'.trim();
    
    final phone = userData['phone'] ?? '';

    // Configurer KKiaPay avec les informations utilisateur
    final kkiapay = KKiaPay(
      amount: amount,
      countries: ["BJ"], // Bénin
      phone: phone, // Numéro de téléphone de l'utilisateur
      name: fullName, // Nom complet de l'utilisateur
      email: currentUser.email ?? "",
      reason: 'Rechargement de solde Djaye',
      data: 'userId:${currentUser.uid}',
      sandbox: true, // Mode test, à remplacer par false en production
      apikey: dotenv.env['KKIAPAY_PUBLIC_KEY'] ?? '',
      callback: _handlePaymentCallback,
      theme: "#6C4BFB", 
      paymentMethods: ["momo", "card"],
    );

    setState(() {
      _isLoading = false;
    });

    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => kkiapay),
    );
    } catch (e) {
    setState(() {
      _isLoading = false;
    });
    
    print("Erreur lors de l'initialisation du paiement: $e");
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Erreur lors de l\'initialisation du paiement: $e')),
    );
  }
  }

  String _formatAmount(double amount) {
    final formatter = NumberFormat("#,###", "fr_FR");
    return formatter.format(amount);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Mon Portefeuille'),
        backgroundColor: DjayeColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white.withOpacity(0.7),
          tabs: [
            Tab(text: 'Historique'),
            Tab(text: 'Recharger'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Tab 1: Historique des transactions
          RefreshIndicator(
            onRefresh: _loadTransactions,
            child: _buildTransactionsTab(),
          ),
          
          // Tab 2: Recharger le compte
          _buildRechargeTab(),
        ],
      ),
    );
  }

  Widget _buildTransactionsTab() {
    return Column(
      children: [
        // Carte du solde
        Container(
          width: double.infinity,
          margin: EdgeInsets.all(16),
          padding: EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                DjayeColors.primary,
                DjayeColors.secondary,
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: DjayeColors.primary.withOpacity(0.3),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Solde disponible',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                ),
              ),
              SizedBox(height: 10),
              Text(
                '${_formatAmount(_userBalance)} FCFA',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        
        // Liste des transactions
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Historique des transactions',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (_transactions.isNotEmpty && !_isLoading)
                TextButton(
                  onPressed: _loadTransactions,
                  child: Text('Actualiser'),
                  style: TextButton.styleFrom(
                    foregroundColor: DjayeColors.primary,
                  ),
                ),
            ],
          ),
        ),

        // Contenu de la liste
        Expanded(
          child: _isLoading
              ? Center(child: CircularProgressIndicator())
              : _transactions.isEmpty
                  ? _buildEmptyState()
                  : ListView.builder(
                      padding: EdgeInsets.all(16),
                      itemCount: _transactions.length,
                      itemBuilder: (context, index) {
                        final transaction = _transactions[index];
                        return _buildTransactionCard(transaction);
                      },
                    ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.receipt_long,
            size: 80,
            color: Colors.grey.withOpacity(0.5),
          ),
          SizedBox(height: 16),
          Text(
            'Aucune transaction',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey[700],
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Vos transactions apparaîtront ici',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
          ),
          SizedBox(height: 24),
          ElevatedButton(
            onPressed: () {
              _tabController.animateTo(1); // Naviguer vers l'onglet de recharge
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: DjayeColors.primary,
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
            ),
            child: Text('Recharger mon compte'),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionCard(Map<String, dynamic> transaction) {
    final bool isPositive = transaction['amount'] >= 0;
    final Color statusColor = transaction['status'] == 'Réussi' 
        ? Colors.green 
        : transaction['status'] == 'En attente' 
            ? Colors.orange 
            : Colors.red;

    return Card(
      margin: EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context, 
            MaterialPageRoute(
              builder: (context) => TransactionDetailScreen(transaction: transaction),
            ),
          );
        },
        borderRadius: BorderRadius.circular(12),
        child: ListTile(
          contentPadding: EdgeInsets.symmetric(vertical: 8, horizontal: 16),
          leading: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: isPositive 
                  ? Colors.green.withOpacity(0.1) 
                  : Colors.red.withOpacity(0.1),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Center(
              child: Icon(
                isPositive ? Icons.arrow_downward : Icons.arrow_upward,
                color: isPositive ? Colors.green : Colors.red,
              ),
            ),
          ),
          title: Text(
            transaction['type'],
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
              overflow: TextOverflow.ellipsis
            ),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: 4),
              Text(
                transaction['date'],
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
              ),
              SizedBox(height: 4),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: statusColor.withOpacity(0.3),
                  ),
                ),
                child: Text(
                  transaction['status'],
                  style: TextStyle(
                    fontSize: 10,
                    color: statusColor,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          trailing: Text(
            '${isPositive ? '+' : ''}${_formatAmount(transaction['amount'])} FCFA',
            style: TextStyle(
              color: isPositive ? Colors.green : Colors.red,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRechargeTab() {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Solde actuel
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Solde actuel',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey[700],
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    '${_formatAmount(_userBalance)} FCFA',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                ],
              ),
            ),
            
            SizedBox(height: 24),
            
            // Formulaire de recharge
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 3,
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Recharger mon compte',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 16),
                    
                    // Sélection rapide de montants
                    Text(
                      'Montant prédéfini',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                    ),
                    SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildAmountButton(1000),
                        _buildAmountButton(2000),
                        _buildAmountButton(5000),
                        _buildAmountButton(10000),
                      ],
                    ),
                    SizedBox(height: 24),
                    
                    // Champ de montant personnalisé
                    Text(
                      'Montant personnalisé (FCFA)',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                    ),
                    SizedBox(height: 12),
                    TextField(
                      controller: _amountController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        hintText: 'Saisir un montant',
                        prefixIcon: Icon(Icons.payments_outlined),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: DjayeColors.primary,
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: 24),
                    
                    // Bouton de paiement
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: _initiatePayment,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: DjayeColors.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          'Procéder au paiement',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            // Informations sur les paiements
            SizedBox(height: 24),
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 1,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: DjayeColors.secondary,
                          size: 20,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Informations',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: DjayeColors.secondary,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Nous utilisons KKiaPay pour sécuriser vos paiements. '
                      'Vous pouvez recharger votre solde avec Mobile Money ou carte bancaire.',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                    ),
                    SizedBox(height: 16),
                    Row(
                      children: [
                        _buildPaymentMethodIcon('assets/images/momo.png', 'Mobile Money'),
                        SizedBox(width: 12),
                        _buildPaymentMethodIcon('assets/images/visa.png', 'Visa'),
                        SizedBox(width: 12),
                        _buildPaymentMethodIcon('assets/images/mastercard.png', 'Mastercard'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAmountButton(int amount) {
    return InkWell(
      onTap: () {
        setState(() {
          _amountController.text = amount.toString();
        });
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          border: Border.all(
            color: DjayeColors.primary.withOpacity(0.3),
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          '$amount',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: DjayeColors.primary,
          ),
        ),
      ),
    );
  }

  Widget _buildPaymentMethodIcon(String imagePath, String label) {
    return Column(
      children: [
        Container(
          width: 60,
          height: 40,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: Colors.grey[300]!,
            ),
          ),
          child: Center(
            child: Image.asset(
              imagePath,
              width: 40,
              height: 24,
              // Si les images ne sont pas disponibles, vous pouvez les remplacer par des icônes
              errorBuilder: (context, error, stackTrace) => Icon(
                Icons.payment,
                color: DjayeColors.primary,
              ),
            ),
          ),
        ),
        SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }
}