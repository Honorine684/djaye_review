import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';


class KkiapayWebView extends StatelessWidget {
  final String name;
  final String email;
  final String phone;
  final int amount;

  const KkiapayWebView({
    super.key,
    required this.name,
    required this.email,
    required this.phone,
    required this.amount,
  });

  @override
  Widget build(BuildContext context) {
    final webViewController = WebViewController()
      ..loadRequest(Uri.parse(
        "https://widget-v2.kkiapay.me/?amount=$amount"
        "&email=$email"
        "&phone=$phone"
        "&name=$name"
        "&apikey=VOTRE_CLÉ_API_KKIAPAY" // Remplace par ta vraie clé
        "&sandbox=true" // mets false en prod
      ))
      ..setJavaScriptMode(JavaScriptMode.unrestricted);

    return Scaffold(
      appBar: AppBar(title: const Text("Paiement sécurisé")),
      body: WebViewWidget(controller: webViewController),
    );
  }
}
