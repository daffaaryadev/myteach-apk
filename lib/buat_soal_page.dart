import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
// Import package Gemini AI resmi dari Google
import 'package:google_generative_ai/google_generative_ai.dart';

class BuatSoalPage extends StatefulWidget {
  const BuatSoalPage({super.key});

  @override
  State<BuatSoalPage> createState() => _BuatSoalPageState();
}

class _BuatSoalPageState extends State<BuatSoalPage> {
  final _formKey = GlobalKey<FormState>();
  
  // 1. Controller Form Utama (Murni Bawaan)
  final TextEditingController _tokenUjianController = TextEditingController(); 
  final TextEditingController _pertanyaanController = TextEditingController();
  final TextEditingController _opsiAController = TextEditingController();
  final TextEditingController _opsiBController = TextEditingController();
  final TextEditingController _opsiCController = TextEditingController();
  final TextEditingController _opsiDController = TextEditingController();

  // 2. Controller Khusus untuk Pencarian Asisten AI
  final TextEditingController _aiMapelController = TextEditingController();
  final TextEditingController _aiTopikController = TextEditingController();

  // Variabel untuk menyimpan pilihan kunci jawaban (Default: A)
  String _kunciJawabanSesuai = 'A';
  bool _isLoading = false;

  // State kontrol untuk Fitur Asisten AI
  bool _isAiLoading = false;
  String _referensiSoalAi = ""; 

  // ===========================================================================
  // PENTING: API KEY Gemini 
  // ===========================================================================
  final String _geminiApiKey = "AQ.Ab8RN6IcAt5RvXcQCA9p-uGYv50lEBPrXmS9aL1PyacWkMNy7Q";

  // FUNGSI ASISTEN AI (Meminta format khusus agar mudah dipotong otomatis)
  Future<void> _cariReferensiSoalDenganAI() async {
    String mapelAi = _aiMapelController.text.trim();
    String topikAi = _aiTopikController.text.trim();

    if (mapelAi.isEmpty || topikAi.isEmpty) {
      _tampilkanSnackbar("Isi kolom 'Mapel AI' & 'Topik AI' terlebih dahulu!", Colors.orange);
      return;
    }

    setState(() => _isAiLoading = true);

    try {
      final model = GenerativeModel(
        model: 'gemini-2.5-flash',
        apiKey: _geminiApiKey,
      );

      // Prompt ketat mewajibkan tanda pengenal khusus agar sistem tidak salah potong teks
      final prompt = "Kamu adalah asisten bank soal guru. "
          "Berikan 1 contoh rekomendasi soal pilihan ganda berkualitas tinggi berdasarkan mata pelajaran: $mapelAi dengan fokus topik: $topikAi. "
          "WAJIB ikuti format di bawah ini persis, tanpa variasi teks lain, tanpa markdown asterik (*), dan tanpa teks pembuka/penutup:\n\n"
          "Pertanyaan: [Tulis kalimat pertanyaan di sini]\n"
          "A: [Isi pilihan A]\n"
          "B: [Isi pilihan B]\n"
          "C: [Isi pilihan C]\n"
          "D: [Isi pilihan D]\n"
          "Kunci: [Hanya tulis satu huruf kapital antara A/B/C/D]";

      final response = await model.generateContent([Content.text(prompt)]);
      String? hasilTeks = response.text;

      setState(() {
        if (hasilTeks != null && hasilTeks.isNotEmpty) {
          _referensiSoalAi = hasilTeks;
        } else {
          _referensiSoalAi = "Gagal memproses jawaban dari AI. Silakan coba lagi.";
        }
      });
    } catch (e) {
      _tampilkanSnackbar("Gagal memanggil Asisten AI: $e", Colors.red);
    } finally {
      if (mounted) setState(() => _isAiLoading = false);
    }
  }

  // BARU: FUNGSI MEMBEDAH TEKS AI DAN MEMASUKKANNYA KE FORM MANUAL SECARA OTOMATIS
  void _masukkanOtomatisKeForm() {
    if (_referensiSoalAi.isEmpty) return;

    try {
      // Menggunakan RegExp untuk mencari teks setelah penanda khusus
      final regPertanyaan = RegExp(r'Pertanyaan:\s*(.*)', caseSensitive: false);
      final regA = RegExp(r'A:\s*(.*)', caseSensitive: false);
      final regB = RegExp(r'B:\s*(.*)', caseSensitive: false);
      final regC = RegExp(r'C:\s*(.*)', caseSensitive: false);
      final regD = RegExp(r'D:\s*(.*)', caseSensitive: false);
      final regKunci = RegExp(r'Kunci:\s*([A-D])', caseSensitive: false);

      // Ekstraksi nilai
      final matchPertanyaan = regPertanyaan.firstMatch(_referensiSoalAi);
      final matchA = regA.firstMatch(_referensiSoalAi);
      final matchB = regB.firstMatch(_referensiSoalAi);
      final matchC = regC.firstMatch(_referensiSoalAi);
      final matchD = regD.firstMatch(_referensiSoalAi);
      final matchKunci = regKunci.firstMatch(_referensiSoalAi);

      setState(() {
        if (matchPertanyaan != null) _pertanyaanController.text = matchPertanyaan.group(1)!.trim();
        if (matchA != null) _opsiAController.text = matchA.group(1)!.trim();
        if (matchB != null) _opsiBController.text = matchB.group(1)!.trim();
        if (matchC != null) _opsiCController.text = matchC.group(1)!.trim();
        if (matchD != null) _opsiDController.text = matchD.group(1)!.trim();
        
        if (matchKunci != null) {
          String kunci = matchKunci.group(1)!.trim().toUpperCase();
          if (['A', 'B', 'C', 'D'].contains(kunci)) {
            _kunciJawabanSesuai = kunci; // Otomatis mengubah nilai dropdown kunci jawaban
          }
        }
      });

      _tampilkanSnackbar("Soal dari AI berhasil disalin ke form manual bawah! ✨", Colors.blue);
    } catch (e) {
      _tampilkanSnackbar("Gagal menyalin otomatis, format AI tidak sesuai. Silakan salin manual.", Colors.orange);
    }
  }

  // FUNGSI SIMPAN SOAL KE CLOUD FIRESTORE
  void _simpanSoalKeFirebase() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      await FirebaseFirestore.instance.collection('soal').add({
        'token_ujian': _tokenUjianController.text.trim().toUpperCase(), 
        'pertanyaan': _pertanyaanController.text.trim(),
        'opsi_a': _opsiAController.text.trim(),
        'opsi_b': _opsiBController.text.trim(),
        'opsi_c': _opsiCController.text.trim(),
        'opsi_d': _opsiDController.text.trim(),
        'jawaban_benar': _kunciJawabanSesuai, 
        'dibuat_pada': FieldValue.serverTimestamp(), 
      });

      _pertanyaanController.clear();
      _opsiAController.clear();
      _opsiBController.clear();
      _opsiCController.clear();
      _opsiDController.clear();

      setState(() {
        _kunciJawabanSesuai = 'A';
        _isLoading = false;
        _referensiSoalAi = ""; // Reset asisten AI setelah sukses simpan
      });

      _tampilkanSnackbar("Soal berhasil dikelompokkan ke Token ${_tokenUjianController.text.trim().toUpperCase()}!", Colors.green);
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _tampilkanSnackbar("Gagal menyimpan data: $e", Colors.red);
    }
  }

  void _tampilkanSnackbar(String teks, Color warna) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(teks),
        backgroundColor: warna,
      ),
    );
  }

  @override
  void dispose() {
    _tokenUjianController.dispose(); 
    _pertanyaanController.dispose();
    _opsiAController.dispose();
    _opsiBController.dispose();
    _opsiCController.dispose();
    _opsiDController.dispose();
    _aiMapelController.dispose();
    _aiTopikController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Buat Soal Ujian Baru", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.indigo,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(20.0),
              child: Form(
                key: _formKey,
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // KOTAK KHUSUS ASISTEN AI
                      Container(
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(
                          color: Colors.teal.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.teal.withOpacity(0.3), width: 1.5),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.auto_awesome, color: Colors.teal),
                                SizedBox(width: 8),
                                Text(
                                  "Asisten Cari Referensi Soal (AI)",
                                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.teal),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _aiMapelController,
                              decoration: const InputDecoration(
                                labelText: "Mata Pelajaran (Untuk Pencarian AI)",
                                labelStyle: TextStyle(color: Colors.teal),
                                border: OutlineInputBorder(),
                                focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.teal)),
                                prefixIcon: Icon(Icons.search, color: Colors.teal),
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              controller: _aiTopikController,
                              decoration: const InputDecoration(
                                labelText: "Topik / Bab (Untuk Pencarian AI)",
                                labelStyle: TextStyle(color: Colors.teal),
                                border: OutlineInputBorder(),
                                focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.teal)),
                                prefixIcon: Icon(Icons.topic, color: Colors.teal),
                              ),
                            ),
                            const SizedBox(height: 12),
                            
                            _isAiLoading
                                ? const Center(child: CircularProgressIndicator(color: Colors.teal))
                                : ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.teal,
                                      minimumSize: const Size(double.infinity, 45),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                    ),
                                    onPressed: _cariReferensiSoalDenganAI,
                                    icon: const Icon(Icons.psychology, color: Colors.white),
                                    label: const Text("Tanya Referensi Soal ke AI ✨", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                  ),

                            // Kotak Tampilan Hasil Referensi dari AI + TOMBOL GUNAKAN SOAL
                            if (_referensiSoalAi.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: Colors.grey.shade300),
                                ),
                                child: Text(
                                  _referensiSoalAi,
                                  style: const TextStyle(fontSize: 14, color: Colors.black87, height: 1.4, fontFamily: 'monospace'),
                                ),
                              ),
                              const SizedBox(height: 10),
                              
                              // BARU: Tombol untuk memasukkan teks ke form input secara instan!
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.blue.shade600,
                                  minimumSize: const Size(double.infinity, 40),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                                ),
                                onPressed: _masukkanOtomatisKeForm,
                                icon: const Icon(Icons.arrow_downward_rounded, color: Colors.white),
                                label: const Text("Gunakan Soal Ini & Isi ke Form ✔", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                              ),
                            ],
                          ],
                        ),
                      ),
                      
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 20),
                        child: Divider(thickness: 2, color: Colors.indigo),
                      ),
                      
                      const Text(
                        "Form Input Soal Manual & Simpan",
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.indigo),
                      ),
                      const SizedBox(height: 12),

                      // Input Token Utama
                      TextFormField(
                        controller: _tokenUjianController,
                        textCapitalization: TextCapitalization.characters, 
                        decoration: const InputDecoration(
                          labelText: "Token Ujian (Contoh: MTK101, UTS-IT)",
                          labelStyle: TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo),
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.key, color: Colors.indigo),
                          focusedBorder: OutlineInputBorder(
                            borderSide: BorderSide(color: Colors.indigo, width: 2.0),
                          ),
                          helperText: "Gunakan token yang sama untuk soal-soal dalam satu paket ujian.",
                        ),
                        validator: (value) => value == null || value.trim().isEmpty ? "Token Ujian wajib diisi sebagai identitas pengelompokan!" : null,
                      ),
                      const SizedBox(height: 15),
                      
                      // Input Pertanyaan
                      TextFormField(
                        controller: _pertanyaanController,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: "Pertanyaan Ujian",
                          border: OutlineInputBorder(),
                          alignLabelWithHint: true,
                        ),
                        validator: (value) => value == null || value.isEmpty ? "Pertanyaan wajib diisi" : null,
                      ),
                      const SizedBox(height: 15),

                      // Input Opsi A
                      TextFormField(
                        controller: _opsiAController,
                        decoration: const InputDecoration(
                          labelText: "Pilihan Opsi A",
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.font_download, color: Colors.amber),
                        ),
                        validator: (value) => value == null || value.isEmpty ? "Opsi A wajib diisi" : null,
                      ),
                      const SizedBox(height: 12),

                      // Input Opsi B
                      TextFormField(
                        controller: _opsiBController,
                        decoration: const InputDecoration(
                          labelText: "Pilihan Opsi B",
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.font_download, color: Colors.blue),
                        ),
                        validator: (value) => value == null || value.isEmpty ? "Opsi B wajib diisi" : null,
                      ),
                      const SizedBox(height: 12),

                      // Input Opsi C
                      TextFormField(
                        controller: _opsiCController,
                        decoration: const InputDecoration(
                          labelText: "Pilihan Opsi C",
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.font_download, color: Colors.green),
                        ),
                        validator: (value) => value == null || value.isEmpty ? "Opsi C wajib diisi" : null,
                      ),
                      const SizedBox(height: 12),

                      // Input Opsi D
                      TextFormField(
                        controller: _opsiDController,
                        decoration: const InputDecoration(
                          labelText: "Pilihan Opsi D",
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.font_download, color: Colors.purple),
                        ),
                        validator: (value) => value == null || value.isEmpty ? "Opsi D wajib diisi" : null,
                      ),
                      const SizedBox(height: 20),

                      // Pilihan Kunci Jawaban Benar
                      const Text(
                        "Tentukan Kunci Jawaban Benar:",
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      const SizedBox(height: 5),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _kunciJawabanSesuai,
                            isExpanded: true,
                            items: <String>['A', 'B', 'C', 'D'].map((String value) {
                              return DropdownMenuItem<String>(
                                value: value,
                                child: Text("Jawaban Benar adalah Opsi: $value"),
                              );
                            }).toList(),
                            onChanged: (String? newValue) {
                              setState(() {
                                _kunciJawabanSesuai = newValue!;
                              });
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 30),

                      // Tombol Submit Soal ke Firebase
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton.icon(
                          onPressed: _simpanSoalKeFirebase,
                          icon: const Icon(Icons.save, color: Colors.white),
                          label: const Text(
                            "Simpan Soal Baru",
                            style: TextStyle(fontSize: 16, color: Colors.white, fontWeight: FontWeight.bold),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.indigo,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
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
}