import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:djaye_plus/providers/theme_provider.dart'; 

class WalletScreen extends StatelessWidget {
  const WalletScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Écouter directement les changements du ThemeProvider
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDarkMode = themeProvider.isDarkMode;
    
    // Définir les couleurs en fonction du mode
    final backgroundColor = isDarkMode ? const Color(0xFF0F0B16) : Colors.grey[50];
    final cardColor = isDarkMode ? const Color(0xFF1A1625) : Colors.white;
    final textColor = isDarkMode ? Colors.white : Colors.black87;
    final subtitleColor = isDarkMode ? Colors.grey[400] : Colors.grey[600];
    final dividerColor = isDarkMode ? const Color(0xFF3E3651) : Colors.grey[300];
    final primaryColor = const Color(0xFFE94D97);
    final tertiaryColor = const Color(0xFFFF6B81);
    
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: cardColor,
        elevation: 0,
        iconTheme: IconThemeData(color: textColor),
        /*title: Text(
          'Mes Revenus',
          style: TextStyle(color: textColor),
        ),*/
        
        // Bouton de test pour changer le thème directement depuis l'écran
       
      ),
      body: Column(
        children: [
          // Carte de solde
          _buildEarningsCard(context, isDarkMode, primaryColor, tertiaryColor),
          // Section historique
          Expanded(
            child: _buildTransactionsHistory(
              context, 
              isDarkMode, 
              cardColor, 
              textColor, 
              subtitleColor, 
              dividerColor, 
              primaryColor
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEarningsCard(BuildContext context, bool isDarkMode, Color primaryColor, Color tertiaryColor) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [primaryColor, tertiaryColor],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withOpacity(isDarkMode ? 0.4 : 0.3),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Solde disponible',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    '78 450 FCFA',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              Icon(Icons.account_balance_wallet, color: Colors.white, size: 30),
            ],
          ),
          const SizedBox(height: 20),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ce mois',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    '24 500 FCFA',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Total perçu',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    '156 800 FCFA',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                // Action de retrait
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: primaryColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: const Text(
                'Retirer des fonds',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionsHistory(
    BuildContext context, 
    bool isDarkMode, 
    Color cardColor, 
    Color textColor, 
    Color? subtitleColor, 
    Color? dividerColor, 
    Color primaryColor
  ) {
    final transactions = [
      Transaction(
        id: 'TRX-001',
        venueName: 'Plage Fidjrossè',
        bookingCode: 'RES-789',
        amount: 12500,
        date: DateTime.now().subtract(const Duration(hours: 2)),
        type: TransactionType.earning,
        status: TransactionStatus.completed,
      ),
      Transaction(
        id: 'TRX-002',
        venueName: 'Club Nautique',
        bookingCode: 'RES-456',
        amount: 18000,
        date: DateTime.now().subtract(const Duration(days: 1)),
        type: TransactionType.earning,
        status: TransactionStatus.completed,
      ),
      Transaction(
        id: 'TRX-003',
        venueName: 'Parc de la Pendjari',
        bookingCode: 'RES-123',
        amount: 22500,
        date: DateTime.now().subtract(const Duration(days: 3)),
        type: TransactionType.withdrawal,
        status: TransactionStatus.pending,
      ),
      Transaction(
        id: 'TRX-004',
        venueName: 'Hôtel du Lac',
        bookingCode: 'RES-012',
        amount: 15000,
        date: DateTime.now().subtract(const Duration(days: 5)),
        type: TransactionType.earning,
        status: TransactionStatus.completed,
      ),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Historique des transactions',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
                TextButton(
                  onPressed: () {
                    // Voir tout
                  },
                  child: Text(
                    'Voir tout',
                    style: TextStyle(
                      color: primaryColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: isDarkMode ? const Color(0xFF272235) : Colors.grey[50],
                borderRadius: BorderRadius.circular(12),
              ),
              child: ListView.separated(
                itemCount: transactions.length,
                separatorBuilder: (context, index) => Divider(
                  height: 1,
                  color: dividerColor,
                ),
                itemBuilder: (context, index) {
                  final transaction = transactions[index];
                  return _buildTransactionItem(
                    transaction, 
                    context, 
                    isDarkMode, 
                    textColor, 
                    subtitleColor, 
                    primaryColor
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionItem(
    Transaction transaction, 
    BuildContext context, 
    bool isDarkMode, 
    Color textColor, 
    Color? subtitleColor, 
    Color primaryColor
  ) {
    final isEarning = transaction.type == TransactionType.earning;
    final icon = isEarning ? Icons.arrow_downward : Icons.arrow_upward;
    final color = isEarning ? Colors.green : primaryColor;
    final statusColor = transaction.status == TransactionStatus.completed
        ? Colors.green
        : Colors.orange;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 8),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: color.withOpacity(isDarkMode ? 0.2 : 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: color),
      ),
      title: Text(
        transaction.venueName,
        style: TextStyle(
          fontWeight: FontWeight.w500,
          color: textColor,
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 4),
          Text(
            '${transaction.bookingCode} • ${DateFormat('dd MMM yyyy').format(transaction.date)}',
            style: TextStyle(
              color: subtitleColor,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(isDarkMode ? 0.2 : 0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  transaction.status.toString().split('.').last,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            '${isEarning ? '+' : '-'}${transaction.amount} FCFA',
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            DateFormat('HH:mm').format(transaction.date),
            style: TextStyle(
              color: subtitleColor,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class Transaction {
  final String id;
  final String venueName;
  final String bookingCode;
  final int amount;
  final DateTime date;
  final TransactionType type;
  final TransactionStatus status;

  Transaction({
    required this.id,
    required this.venueName,
    required this.bookingCode,
    required this.amount,
    required this.date,
    required this.type,
    required this.status,
  });
}

enum TransactionType { earning, withdrawal }

enum TransactionStatus { completed, pending, cancelled }