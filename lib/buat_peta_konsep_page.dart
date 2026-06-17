import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
// Import package Gemini AI resmi dari Google
import 'package:google_generative_ai/google_generative_ai.dart';

class BuatPetaKonsepPage extends StatefulWidget {
  const BuatPetaKonsepPage({super.key});

  @override
  State<BuatPetaKonsepPage> createState() => _BuatPetaKonsepPageState();
}

class _BuatPetaKonsepPageState extends State<BuatPetaKonsepPage> {
  final _mapelController = TextEditingController();
  final _topikUtamaController = TextEditingController();
  final _cabangController = TextEditingController(); 
  
  bool _isLoading = false;
  bool _isAiLoading = false; 

  // ===========================================================================
  // PENTING:API KEY Gemini
  // ===========================================================================
  final String _geminiApiKey = "AQ.Ab8RN6IcAt5RvXcQCA9p-uGYv50lEBPrXmS9aL1PyacWkMNy7Q";

  // FUNGSI UTAMA INTEGRASI GEMINI AI UNTUK PETA KONSEP
  Future<void> _generatePetaKonsepDenganAI() async {
    String mapel = _mapelController.text.trim();
    String topik = _topikUtamaController.text.trim();

    if (mapel.isEmpty || topik.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Isi kolom 'Mata Pelajaran' & 'Topik Utama' dahulu agar AI tahu konteksnya!"),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isAiLoading = true);

    try {
      // FIX: Menggunakan model gemini-2.5-flash yang terbukti berhasil di akunmu
      final model = GenerativeModel(
        model: 'gemini-2.5-flash',
        apiKey: _geminiApiKey,
      );

      // Prompt khusus agar AI memberikan output daftar kata yang dipisahkan koma saja
      final prompt = "Kamu adalah pakar kurikulum pendidikan. "
          "Buatkan daftar sub-topik atau cabang materi yang sangat penting untuk dipelajari "
          "pada mata pelajaran: $mapel, dengan topik utama: $topik. "
          "PENTING: Berikan jawabannya HANYA berupa daftar kata/frasa singkat yang dipisahkan oleh tanda koma tanpa penomoran, tanpa kalimat pembuka, dan tanpa tanda markdown asterik. "
          "Contoh format jawaban yang benar: Sub Topik 1, Sub Topik 2, Sub Topik 3, Sub Topik 4";

      final response = await model.generateContent([Content.text(prompt)]);
      
      setState(() {
        _cabangController.text = response.text ?? "";
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Cabang materi berhasil dirancang oleh AI! 🌿"), backgroundColor: Colors.teal),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Gagal memanggil AI: $e"), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isAiLoading = false);
    }
  }

  // FUNGSI SIMPAN PETA KONSEP KE FIREBASE
  Future<void> _simpanPetaKonsep() async {
    String mapel = _mapelController.text.trim();
    String topikUtama = _topikUtamaController.text.trim();
    String cabangRaw = _cabangController.text.trim();

    if (mapel.isEmpty || topikUtama.isEmpty || cabangRaw.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Semua kolom input wajib diisi!"), backgroundColor: Colors.orange),
      );
      return;
    }

    setState(() => _isLoading = true);

    // Memisahkan teks input cabang berdasarkan koma menjadi List<String> agar rapi di database
    List<String> daftarCabang = cabangRaw.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();

    try {
      await FirebaseFirestore.instance.collection('peta_konsep').add({
        'mata_pelajaran': mapel,
        'topik_utama': topikUtama,
        'sub_topik': daftarCabang,
        'dibuat_pada': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Peta Konsep berhasil disimpan!"), backgroundColor: Colors.green),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Gagal menyimpan ke Firebase: $e"), backgroundColor: Colors.red),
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
        title: const Text("Buat Peta Konsep", style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.red.shade700,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _mapelController,
              decoration: const InputDecoration(
                labelText: "Mata Pelajaran",
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.book, color: Colors.red),
              ),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: _topikUtamaController,
              decoration: const InputDecoration(
                labelText: "Topik Utama (Inti Masalah)",
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.center_focus_strong, color: Colors.red),
              ),
            ),
            const SizedBox(height: 15),
            
            // Tombol Generator AI Peta Konsep
            _isAiLoading
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.teal)),
                        SizedBox(width: 12),
                        Text("AI sedang memetakan struktur materi... 🧠", style: TextStyle(color: Colors.teal, fontWeight: FontWeight.bold)),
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
                    onPressed: _generatePetaKonsepDenganAI,
                    icon: const Icon(Icons.auto_awesome_rounded),
                    label: const Text("Rancang Cabang Materi via AI ✨", style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
            const SizedBox(height: 15),

            TextField(
              controller: _cabangController,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: "Sub-Topik / Cabang Materi",
                hintText: "Contoh: Komponen UI, State Management, Integrasi API",
                helperText: "Format pemisah otomatis menggunakan tanda koma (,).",
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 30),
            _isLoading
                ? const Center(child: CircularProgressIndicator())
                : ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red.shade700,
                      minimumSize: const Size(double.infinity, 50),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: _simpanPetaKonsep,
                    icon: const Icon(Icons.account_tree_rounded, color: Colors.white),
                    label: const Text("Simpan & Sinkronkan Peta Konsep", style: TextStyle(color: Colors.white, fontSize: 16)),
                  ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _mapelController.dispose();
    _topikUtamaController.dispose();
    _cabangController.dispose();
    super.dispose();
  }
}