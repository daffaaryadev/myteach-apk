import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

class QRSoalPage extends StatelessWidget {

  final String kodeSoal;

  const QRSoalPage({
    super.key,
    required this.kodeSoal,
  });

  @override
  Widget build(BuildContext context) {

    return Scaffold(

      appBar: AppBar(
        title: const Text(
          "QR Code Soal",
        ),
      ),

      body: Center(

        child: Column(

          mainAxisAlignment:
              MainAxisAlignment.center,

          children: [

            QrImageView(

              data: kodeSoal,

              version:
                  QrVersions.auto,

              size: 250,
            ),

            const SizedBox(height: 20),

            Text(

              "Kode Soal: $kodeSoal",

              style: const TextStyle(
                fontSize: 20,
                fontWeight:
                    FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}