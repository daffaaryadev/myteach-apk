import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class ScannerPage extends StatefulWidget {
  const ScannerPage({super.key});

  @override
  State<ScannerPage> createState() => _ScannerPageState();
}

class _ScannerPageState extends State<ScannerPage> {
  bool _isScanned = false; // Mencegah scan ganda dalam waktu bersamaan

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Scan QR Code Ujian", style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.indigo,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Stack(
        children: [
          // Widget Kamera Pengenal QR
          MobileScanner(
            onDetect: (capture) {
              final List<Barcode> barcodes = capture.barcodes;
              if (barcodes.isNotEmpty && !_isScanned) {
                _isScanned = true;
                
                // Ambil teks yang ada di dalam QR Code
                final String? code = barcodes.first.rawValue;
                
                if (code != null) {
                  // Tutup halaman scanner dan kirimkan hasilnya kembali
                  Navigator.pop(context, code);
                } else {
                  _isScanned = false;
                }
              }
            },
          ),
          
          // Efek Kotak Target di Tengah Layar (UI bantuan siswa)
          Center(
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.green, width: 4),
                borderRadius: BorderRadius.circular(20),
                color: Colors.transparent,
              ),
            ),
          ),
          
          const Positioned(
            bottom: 50,
            left: 0,
            right: 0,
            child: Center(
              child: Text(
                "Arahkan kamera ke QR Code di layar guru",
                style: TextStyle(color: Colors.white, backgroundColor: Colors.black54, fontSize: 14),
              ),
            ),
          )
        ],
      ),
    );
  }
}