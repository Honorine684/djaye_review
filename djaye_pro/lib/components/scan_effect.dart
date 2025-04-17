/*import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:vibration/vibration.dart';

class ScanEffects {
 

  static Future<void> vibrate(Duration duration) async {
    if (await Vibration.hasVibrator()) {
      Vibration.vibrate(duration: duration.inMilliseconds);
    }
  }

  static void showChicSnackbar(BuildContext context, String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(isError ? Icons.error : Icons.check_circle, color: Colors.white),
            SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: isError ? Colors.red[800] : Colors.green[800],
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: EdgeInsets.all(20),
        elevation: 10,
      ),
    );
  }

  static Widget successAnimation() {
    return Lottie.asset(
      'assets/animations/success.json',
      width: 200,
      height: 200,
      repeat: false,
    );
  }

  static Widget errorAnimation() {
    return Lottie.asset(
      'assets/animations/error.json',
      width: 200,
      height: 200,
      repeat: false,
    );
  }
}*/