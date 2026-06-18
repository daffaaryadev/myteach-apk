import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
// Import package Gemini AI resmi dari Google
import 'package:google_generative_ai/google_generative_ai.dart';

class BuatRangkumanPage extends StatefulWidget {
  const BuatRangkumanPage({super.key});

  @override
  State<BuatRangkumanPage> createState() => _BuatRangkumanPageState();
}

class _BuatRangkumanPageState extends State<BuatRangkumanPage> {
  final _judulController = TextEditingController();
  final _isiController = TextEditingController();
  final _mataPelajaranController = TextEditingController();
  
  bool _isLoading = false;
  bool _isAiLoading = false; // Loading khusus saat AI sedang berpikir

  // ===========================================================================
  // PENTING: API KEY Gemini
  // ===========================================================================
  final String _geminiApiKey = "AQ.Ab8RN6KEOlXR7_TeLWyBCKUzZpUbcQ5pqol4w-gthueushFxdg";

  // FUNGSI UTAMA INTEGRASI GEMINI AI
  Future<void> _buatRangkumanOtomatisDenganAI() async {
    String mapel = _mataPelajaranController.text.trim();
    String judul = _judulController.text.trim();

    if (mapel.isEmpty || judul.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Isi kolom 'Mata Pelajaran' & 'Judul' dulu agar AI tahu apa yang harus dirangkum!"),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isAiLoading = true);

    try {
      // Menggunakan model gemini-1.5-flash-latest yang stabil
      final model = GenerativeModel(
        model: 'gemini-2.5-flash',
        apiKey: _geminiApiKey,
      );

      // Membuat perintah (prompt) khusus agar AI memberikan format rangkuman yang bagus
      final prompt = "Kamu adalah seorang asisten Guru yang ahli. "
          "Buatkan rangkuman materi pembelajaran yang lengkap, mendalam, edukatif, dan mudah dipahami siswa "
          "untuk mata pelajaran: $mapel, dengan judul atau bab: $judul. "
          "Buat isi rangkuman dalam bahasa Indonesia, gunakan format poin-poin penjelasan yang rapi tanpa menggunakan markdown tebal asterik berlebihan.";

      final response = await model.generateContent([Content.text(prompt)]);
      
      // Memasukkan hasil ketikan AI secara otomatis ke kotak isi rangkuman
      setState(() {
        _isiController.text = response.text ?? "AI gagal menghasilkan teks.";
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Rangkuman berhasil dibuat oleh AI! ✨"), backgroundColor: Colors.teal),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Gagal terhubung ke AI: $e"), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isAiLoading = false);
    }
  }

  // FUNGSI SIMPAN KE FIREBASE
  Future<void> _simpanRangkuman() async {
    String judul = _judulController.text.trim();
    String mapel = _mataPelajaranController.text.trim();
    String isi = _isiController.text.trim();

    if (judul.isEmpty || mapel.isEmpty || isi.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Semua kolom wajib diisi!"), backgroundColor: Colors.orange),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      await FirebaseFirestore.instance.collection('rangkuman_materi').add({
        'judul': judul,
        'mata_pelajaran': mapel,
        'isi_rangkuman': isi,
        'dibuat_pada': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Rangkuman berhasil disimpan!"), backgroundColor: Colors.green),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Gagal menyimpan: $e"), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Buat Rangkuman Materi", style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.purple,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
              controller: _mataPelajaranController,
              decoration: const InputDecoration(
                labelText: "Mata Pelajaran",
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.book),
              ),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: _judulController,
              decoration: const InputDecoration(
                labelText: "Judul Rangkuman / Bab",
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.title),
              ),
            ),
            const SizedBox(height: 15),
            
            // TOMBOL: Generator AI Instan
            _isAiLoading
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.teal)),
                        SizedBox(width: 12),
                        Text("Gemini AI sedang mengetik materi... ⚡", style: TextStyle(color: Colors.teal, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  )
                : OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.teal,
                      side: const BorderSide(color: Colors.teal, width: 1.5),
                      minimumSize: const Size(double.infinity, 45),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: _buatRangkumanOtomatisDenganAI,
                    icon: const Icon(Icons.auto_awesome_rounded),
                    label: const Text("Bikin Otomatis pakai AI ✨", style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
            const SizedBox(height: 15),
            
            TextField(
              controller: _isiController,
              maxLines: 12,
              decoration: const InputDecoration(
                labelText: "Isi Rangkuman Materi",
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 25),
            _isLoading
                ? const CircularProgressIndicator()
                : ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.purple,
                      minimumSize: const Size(double.infinity, 50),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: _simpanRangkuman,
                    icon: const Icon(Icons.save, color: Colors.white),
                    label: const Text("Simpan Rangkuman", style: TextStyle(color: Colors.white, fontSize: 16)),
                  ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _judulController.dispose();
    _isiController.dispose();
    _mataPelajaranController.dispose();
    super.dispose();
  }
}