import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SiswaUjianPage extends StatefulWidget {
  final String tokenDiinput;
  final String namaSiswa;

  const SiswaUjianPage({
    super.key,
    required this.tokenDiinput,
    required this.namaSiswa, required String nisnSiswa,
  });

  @override
  State<SiswaUjianPage> createState() => _SiswaUjianPageState();
}

class _SiswaUjianPageState extends State<SiswaUjianPage> {
  bool _isLoadingSoal = false;
  bool _sudahMuatSoal = false;
  bool _isSubmitting = false; 

  String _pesanError = "";
  String _judulUjian = "";

  int _sisaDetik = 0;
  Timer? _countdownTimer;

  List<Map<String, dynamic>> _daftarSoal = [];
  final Map<String, String> _jawabanSiswa = {};

  late Stream<DocumentSnapshot> _statusUjianStream;

  @override
  void initState() {
    super.initState();
    
    // PERBAIKAN AMAN: Bersihkan token & pastikan tidak kosong sebelum panggil Firestore
    String tokenClean = widget.tokenDiinput.trim().toUpperCase();
    
    if (tokenClean.isEmpty) {
      _pesanError = "Token ujian tidak boleh kosong. Silakan kembali dan masukkan token.";
    } else {
      _statusUjianStream = FirebaseFirestore.instance
          .collection('ujian')
          .doc(tokenClean)
          .snapshots();
      
      // Pulihkan jawaban yang sempat disimpan di HP jika siswa tidak sengaja keluar/HP mati
      _muatJawabanTersimpan();
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  // ===========================================================================
  // LOGIKA AUTO-SAVE (SHARED PREFERENCES)
  // ===========================================================================
  Future<void> _muatJawabanTersimpan() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final stringToken = widget.tokenDiinput.trim().toUpperCase();
      final keyPrefix = "jawaban_${widget.namaSiswa}_${stringToken}_";

      setState(() {
        for (var key in prefs.getKeys()) {
          if (key.startsWith(keyPrefix)) {
            String soalId = key.replaceFirst(keyPrefix, "");
            _jawabanSiswa[soalId] = prefs.getString(key) ?? "";
          }
        }
      });
    } catch (e) {
      debugPrint("Gagal memuat auto-save lokal: $e");
    }
  }

  Future<void> _simpanJawabanKeLokal(String soalId, String opsiDipilih) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final stringToken = widget.tokenDiinput.trim().toUpperCase();
      final key = "jawaban_${widget.namaSiswa}_${stringToken}_$soalId";
      
      await prefs.setString(key, opsiDipilih);
    } catch (e) {
      debugPrint("Gagal menyimpan jawaban ke lokal: $e");
    }
  }

  Future<void> _bersihkanJawabanLokal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final stringToken = widget.tokenDiinput.trim().toUpperCase();
      final keyPrefix = "jawaban_${widget.namaSiswa}_${stringToken}_";

      final semuaKeys = prefs.getKeys();
      for (var key in semuaKeys) {
        if (key.startsWith(keyPrefix)) {
          await prefs.remove(key);
        }
      }
    } catch (e) {
      debugPrint("Gagal membersihkan auto-save lokal: $e");
    }
  }

  // ===========================================================================
  // LOAD SOAL
  // ===========================================================================
  Future<void> _muatDaftarSoal(String judul) async {
    if (_sudahMuatSoal || _isLoadingSoal) return;

    setState(() {
      _isLoadingSoal = true;
    });

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('soal')
          .where(
            'token_ujian',
            isEqualTo: widget.tokenDiinput.trim().toUpperCase(),
          )
          .get();

      if (snapshot.docs.isEmpty) {
        setState(() {
          _pesanError = "Tidak ada soal untuk token ${widget.tokenDiinput}";
          _isLoadingSoal = false;
        });
        return;
      }

      List<Map<String, dynamic>> temp = [];
      for (var doc in snapshot.docs) {
        final data = doc.data();
        data['id'] = doc.id;
        temp.add(data);
      }

      setState(() {
        _judulUjian = judul;
        _daftarSoal = temp;
        _sudahMuatSoal = true;
        _isLoadingSoal = false;
      });

      _mulaiCountdown();
    } catch (e) {
      setState(() {
        _pesanError = "Gagal memuat soal:\n$e";
        _isLoadingSoal = false;
      });
    }
  }

  // ===========================================================================
  // TIMER
  // ===========================================================================
  void _mulaiCountdown() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(
      const Duration(seconds: 1),
      (timer) {
        if (_sisaDetik <= 0) {
          timer.cancel();
          _kumpulJawabanOtomatis();
        } else {
          if (mounted) {
            setState(() {
              _sisaDetik--;
            });
          }
        }
      },
    );
  }

  String _formatDurasi(int totalDetik) {
    int jam = totalDetik ~/ 3600;
    int menit = (totalDetik % 3600) ~/ 60;
    int detik = totalDetik % 60;

    return "${jam.toString().padLeft(2, '0')}:"
        "${menit.toString().padLeft(2, '0')}:"
        "${detik.toString().padLeft(2, '0')}";
  }

  // ===========================================================================
  // AUTO SUBMIT WAKTU HABIS
  // ===========================================================================
  Future<void> _kumpulJawabanOtomatis() async {
    if (!mounted) return;

    _countdownTimer?.cancel();

    int jumlahBenar = 0;
    for (int i = 0; i < _daftarSoal.length; i++) {
      String soalId = _daftarSoal[i]['id'] ?? "";
      String jawaban = (_jawabanSiswa[soalId] ?? "").trim().toUpperCase();
      String kunci = (_daftarSoal[i]['jawaban_benar'] ?? "").toString().trim().toUpperCase();
      if (jawaban == kunci) {
        jumlahBenar++;
      }
    }

    _tampilkanDialogSkor(
      jumlahBenar: jumlahBenar,
      totalSoal: _daftarSoal.length,
      otomatis: true,
    );
  }

  // ===========================================================================
  // TAMPILKAN DIALOG SKOR AKHIR & SUBMIT KE DB
  // ===========================================================================
  void _tampilkanDialogSkor({
    required int jumlahBenar,
    required int totalSoal,
    required bool otomatis,
  }) {
    int jumlahSalah = totalSoal - jumlahBenar;
    if (jumlahSalah < 0) jumlahSalah = 0;

    double nilaiAkhir = totalSoal > 0 ? (jumlahBenar / totalSoal) * 100 : 0;

    showDialog(
      context: context,
      barrierDismissible: false, 
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              Icon(
                otomatis ? Icons.timer_off : Icons.check_circle,
                color: otomatis ? Colors.red : Colors.green,
              ),
              const SizedBox(width: 10),
              Text(
                otomatis ? "Waktu Habis!" : "Ujian Selesai",
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Halo, ${widget.namaSiswa}!",
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                otomatis ? "Jawaban Anda dikumpulkan otomatis oleh sistem." : "Berikut adalah rangkuman hasil ujian Anda:",
                style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
              ),
              const Divider(height: 25, thickness: 1),
              
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildBoxSkor("✔ Benar", "$jumlahBenar", Colors.green),
                  _buildBoxSkor("✖ Salah", "$jumlahSalah", Colors.red),
                  _buildBoxSkor("📋 Soal", "$totalSoal", Colors.blue),
                ],
              ),
              const Divider(height: 25, thickness: 1),

              Center(
                child: Column(
                  children: [
                    const Text(
                      "NILAI ANDA",
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      nilaiAkhir.toStringAsFixed(0),
                      style: TextStyle(
                        fontSize: 46,
                        fontWeight: FontWeight.bold,
                        color: nilaiAkhir >= 70 ? Colors.green : Colors.red,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: _isSubmitting 
                    ? null 
                    : () async {
                        await _prosesKirimKeDatabase(
                          jumlahBenar: jumlahBenar, 
                          nilai: nilaiAkhir, 
                          otomatis: otomatis,
                        );
                      },
                child: _isSubmitting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : const Text(
                        "Selesai & Keluar",
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildBoxSkor(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          Text(value, style: TextStyle(color: color, fontSize: 15, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  // ===========================================================================
  // KIRIM DATABASE 
  // ===========================================================================
  Future<void> _prosesKirimKeDatabase({
    required int jumlahBenar,
    required double nilai,
    required bool otomatis,
  }) async {
    setState(() {
      _isSubmitting = true;
    });

    try {
      List<Map<String, dynamic>> detailJawaban = [];
      for (int i = 0; i < _daftarSoal.length; i++) {
        String soalId = _daftarSoal[i]['id'] ?? "";
        detailJawaban.add({
          "no_soal": i + 1,
          "id_soal": soalId,
          "jawaban_siswa": _jawabanSiswa[soalId] ?? "-",
        });
      }

      // 1. Simpan ke hasil_ujian
      await FirebaseFirestore.instance.collection('hasil_ujian').add({
        'nama_siswa': widget.namaSiswa,
        'token_ujian': widget.tokenDiinput.trim().toUpperCase(),
        'nama_ujian': _judulUjian.isEmpty ? "Ujian Online" : _judulUjian,
        'jumlah_benar': jumlahBenar,
        'total_soal': _daftarSoal.length,
        'nilai': nilai,
        'dikumpul_pada': FieldValue.serverTimestamp(),
        'status_pengumpulan': otomatis ? "Otomatis (Waktu Habis)" : "Manual",
        'lembar_kerja': detailJawaban,
      });

      // 2. Simpan ke nilai_ujian
      await FirebaseFirestore.instance.collection('nilai_ujian').add({
        'nama_siswa': widget.namaSiswa,
        'token_ujian': widget.tokenDiinput.trim().toUpperCase(),
        'jumlah_benar': jumlahBenar,
        'total_soal': _daftarSoal.length,
        'nilai': nilai,
        'dikirim_pada': FieldValue.serverTimestamp(),
      });

      await _bersihkanJawabanLokal();

      if (!mounted) return;

      Navigator.popUntil(context, (route) => route.isFirst);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: otomatis ? Colors.redAccent : Colors.green,
          content: Text(
            otomatis ? "Waktu habis! Nilai disimpan." : "Ujian selesai, nilai Anda berhasil direkam.",
          ),
        ),
      );
    } catch (e) {
      setState(() {
        _isSubmitting = false; 
      });
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Gagal mengamankan nilai ke database:\n$e")),
      );
    }
  }

  // ===========================================================================
  // KONFIRMASI SUBMIT MANUAL
  // ===========================================================================
  void _kumpulManualKonfirmasi() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Selesaikan Ujian?"),
        content: const Text("Yakin ingin mengumpulkan jawaban sekarang? Periksa kembali pengerjaan Anda."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Batal"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            onPressed: () {
              Navigator.pop(context); 
              _countdownTimer?.cancel(); 

              int jumlahBenar = 0;
              for (int i = 0; i < _daftarSoal.length; i++) {
                String soalId = _daftarSoal[i]['id'] ?? "";
                String jawaban = (_jawabanSiswa[soalId] ?? "").trim().toUpperCase();
                String kunci = (_daftarSoal[i]['jawaban_benar'] ?? "").toString().trim().toUpperCase();
                if (jawaban == kunci) {
                  jumlahBenar++;
                }
              }

              _tampilkanDialogSkor(
                jumlahBenar: jumlahBenar,
                totalSoal: _daftarSoal.length,
                otomatis: false,
              );
            },
            child: const Text("Kumpulkan", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // VALIDASI WAKTU
  // ===========================================================================
  Map<String, dynamic> _periksaAksesUjian(String jamMulaiStr, String jamSelesaiStr) {
    final sekarang = DateTime.now();

    try {
      List<String> mulaiSplit = jamMulaiStr.split(":");
      int jamMulai = int.parse(mulaiSplit[0]);
      int menitMulai = int.parse(mulaiSplit[1]);

      List<String> selesaiSplit = jamSelesaiStr.split(":");
      int jamSelesai = int.parse(selesaiSplit[0]);
      int menitSelesai = int.parse(selesaiSplit[1]);

      DateTime waktuMulai = DateTime(sekarang.year, sekarang.month, sekarang.day, jamMulai, menitMulai);
      DateTime waktuSelesai = DateTime(sekarang.year, sekarang.month, sekarang.day, jamSelesai, menitSelesai);

      if (waktuSelesai.isBefore(waktuMulai)) {
        waktuSelesai = waktuSelesai.add(const Duration(days: 1));
      }

      if (sekarang.isBefore(waktuMulai)) {
        return {
          "bisaAkses": false,
          "pesan": "Ujian belum dibuka.\nMasuk lagi pukul $jamMulaiStr WIB."
        };
      }

      if (sekarang.isAfter(waktuSelesai)) {
        return {
          "bisaAkses": false,
          "pesan": "Waktu ujian sudah habis.\nGerbang ditutup pukul $jamSelesaiStr WIB."
        };
      }

      int sisaDetik = waktuSelesai.difference(sekarang).inSeconds;
      return {"bisaAkses": true, "sisaDetik": sisaDetik};
    } catch (e) {
      return {
        "bisaAkses": false,
        "pesan": "Format jam tidak valid.\nPeriksa jam mulai & selesai.",
      };
    }
  }

  // ===========================================================================
  // BUILD
  // ===========================================================================
  @override
  Widget build(BuildContext context) {
    if (_pesanError.isNotEmpty) {
      return _buildTampilanError(_pesanError);
    }

    if (_sudahMuatSoal) {
      return _buildTampilanUtamaUjian();
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: _statusUjianStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (!snapshot.hasData || !snapshot.data!.exists) {
          return _buildTampilanError("Token '${widget.tokenDiinput.trim().toUpperCase()}' tidak terdaftar atau salah.");
        }

        final data = snapshot.data!.data() as Map<String, dynamic>?;
        if (data == null) {
          return _buildTampilanError("Gagal mengambil rincian data ujian.");
        }

        bool isAktif = data['is_aktif'] ?? false;
        String jamMulaiStr = data['jam_mulai'] ?? "00:00";
        String jamSelesaiStr = data['jam_selesai'] ?? "23:59";

        if (!isAktif) {
          return _buildTampilanError("Ujian dengan token '${widget.tokenDiinput.trim().toUpperCase()}' sedang ditutup oleh guru.");
        }

        final hasilValidasi = _periksaAksesUjian(jamMulaiStr, jamSelesaiStr);
        if (!hasilValidasi['bisaAkses']) {
          _countdownTimer?.cancel();
          return _buildTampilanError(hasilValidasi['pesan']);
        }

        _sisaDetik = hasilValidasi['sisaDetik'];
        Future.microtask(() {
          _muatDaftarSoal(data['nama_ujian'] ?? "Ujian Online");
        });

        return const Scaffold(
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 15),
                Text("Memverifikasi token & memuat soal..."),
              ],
            ),
          ),
        );
      },
    );
  }

  // ===========================================================================
  // TAMPILKAN UTAMA SOAL
  // ===========================================================================
  Widget _buildTampilanUtamaUjian() {
    return PopScope(
      canPop: false, 
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: Colors.orange,
            content: Text("Dilarang keluar! Gunakan tombol kumpulkan di bawah untuk menyelesaikan ujian."),
          ),
        );
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_judulUjian, style: const TextStyle(color: Colors.white)),
          backgroundColor: Colors.indigo,
          automaticallyImplyLeading: false,
          actions: [
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: _sisaDetik < 60 ? Colors.red : Colors.indigo.shade900,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(Icons.timer, color: Colors.white, size: 18),
                  const SizedBox(width: 5),
                  Text(
                    _formatDurasi(_sisaDetik),
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ],
        ),
        body: ListView.builder(
          padding: const EdgeInsets.all(15),
          itemCount: _daftarSoal.length,
          itemBuilder: (context, index) {
            final soal = _daftarSoal[index];
            String soalId = soal['id'] ?? "";

            return Card(
              elevation: 3,
              margin: const EdgeInsets.only(bottom: 15),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Soal ${index + 1}",
                      style: const TextStyle(color: Colors.indigo, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      soal['pertanyaan'] ?? "-",
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 15),
                    ...['A', 'B', 'C', 'D'].map((opsi) {
                      return RadioListTile<String>(
                        title: Text(soal['opsi_${opsi.toLowerCase()}'] ?? "-"),
                        value: opsi,
                        groupValue: _jawabanSiswa[soalId],
                        activeColor: Colors.indigo,
                        onChanged: (value) {
                          setState(() {
                            _jawabanSiswa[soalId] = value!;
                          });
                          _simpanJawabanKeLokal(soalId, value!);
                        },
                      );
                    }),
                  ],
                ),
              ),
            );
          },
        ),
        bottomNavigationBar: Container(
          padding: const EdgeInsets.all(15),
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              minimumSize: const Size(double.infinity, 55),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: _isSubmitting ? null : _kumpulManualKonfirmasi,
            child: const Text(
              "Selesai & Kumpulkan",
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // ERROR SCREEN
  // ===========================================================================
  Widget _buildTampilanError(String pesan) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Ujian Online", style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.orange,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(25),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.vpn_key_off, size: 80, color: Colors.grey),
              const SizedBox(height: 20),
              Text(
                pesan,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, color: Colors.black87, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 25),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                onPressed: () => Navigator.pop(context),
                child: const Text("Kembali", style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}