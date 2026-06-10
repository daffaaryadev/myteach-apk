import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'siswa_ujian_page.dart'; 
import 'scanner_page.dart'; 

class GerbangMasukPage extends StatefulWidget {
  const GerbangMasukPage({super.key});

  @override
  State<GerbangMasukPage> createState() => _GerbangMasukPageState();
}

class _GerbangMasukPageState extends State<GerbangMasukPage> {
  final TextEditingController _namaController = TextEditingController();
  final TextEditingController _nisnController = TextEditingController(); 
  final TextEditingController _tokenController = TextEditingController();
  bool _isChecking = false;

  // ===========================================================================
  // FUNGSI VALIDASI GANDA (CEK DATA SISWA + CEK TOKEN UJIAN)
  // ===========================================================================
  Future<void> _validasiDanMasukUjian() async {
    final namaInput = _namaController.text.trim();
    final nisnInput = _nisnController.text.trim(); 
    final tokenInput = _tokenController.text.trim().toUpperCase();

    if (namaInput.isEmpty || nisnInput.isEmpty || tokenInput.isEmpty) {
      _showSnackbar("Nama, NISN, dan Token tidak boleh kosong!", Colors.orange);
      return;
    }

    setState(() => _isChecking = true);

    try {
      // -----------------------------------------------------------------------
      // PENGGABUNGAN LANGKAH 1: Validasi ke Koleksi 'siswa' (Daftar Siswa)
      // -----------------------------------------------------------------------
      final studentDoc = await FirebaseFirestore.instance
          .collection('siswa')
          .doc(nisnInput) // Mencari dokumen berdasarkan ID yang berupa NISN
          .get();

      if (!studentDoc.exists) {
        _showSnackbar("NISN tidak terdaftar di sistem! Hubungi guru/proktor.", Colors.red);
        return;
      }

      final dataSiswa = studentDoc.data() as Map<String, dynamic>;
      String namaTerdaftar = dataSiswa['nama'] ?? '';

      // Validasi kecocokan nama (Mengabaikan huruf besar/kecil)
      if (namaInput.toLowerCase() != namaTerdaftar.toLowerCase()) {
        _showSnackbar("Nama yang kamu masukkan tidak sesuai dengan pemilik NISN ini!", Colors.red);
        return;
      }

      // -----------------------------------------------------------------------
      // LANGKAH 2: Validasi Token Ujian di Koleksi 'ujian'
      // -----------------------------------------------------------------------
      final docUjian = await FirebaseFirestore.instance
          .collection('ujian')
          .doc(tokenInput) 
          .get();

      if (!docUjian.exists) {
        _showSnackbar("Token ujian tidak valid atau tidak ditemukan!", Colors.red);
        return;
      }

      final dataUjian = docUjian.data() as Map<String, dynamic>;
      bool isAktif = dataUjian['is_aktif'] ?? false;

      if (!isAktif) {
        _showSnackbar("Ujian untuk token $tokenInput sudah ditutup atau dinonaktifkan.", Colors.red);
        return;
      }

      // -----------------------------------------------------------------------
      // LOLOS SEMUA VALIDASI -> MASUK KE HALAMAN SOAL
      // -----------------------------------------------------------------------
      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => SiswaUjianPage(
              namaSiswa: namaTerdaftar, // Menggunakan nama resmi dari database siswa
              nisnSiswa: nisnInput, 
              tokenDiinput: tokenInput, 
            ),
          ),
        );
      }
    } catch (e) {
      _showSnackbar("Terjadi kesalahan jaringan: $e", Colors.red);
    } finally {
      if (mounted) {
        setState(() => _isChecking = false);
      }
    }
  }

  void _showSnackbar(String pesan, Color warna) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(pesan), backgroundColor: warna),
    );
  }

  @override
  void dispose() {
    _namaController.dispose();
    _nisnController.dispose(); 
    _tokenController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text(
          "Masuk Ujian Online", 
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)
        ),
        backgroundColor: Colors.indigo,
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Center(
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.assignment_ind, size: 90, color: Colors.indigo),
                const SizedBox(height: 10),
                const Text(
                  "Validasi Data Siswa",
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.indigo),
                ),
                const SizedBox(height: 5),
                const Text(
                  "Silakan masukkan identitas resmi dan token ujian.",
                  style: TextStyle(color: Colors.grey, fontSize: 13),
                ),
                const SizedBox(height: 25),
                
                // Form Input Nama
                TextField(
                  controller: _namaController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: "Nama Lengkap Siswa",
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.person, color: Colors.indigo),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 15),

                // Form Input NISN
                TextField(
                  controller: _nisnController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: "Nomor Induk Siswa Nasional (NISN)",
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.badge, color: Colors.indigo),
                    filled: true,
                    fillColor: Colors.white,
                    helperText: "Contoh: 0071234567",
                  ),
                ),
                const SizedBox(height: 15),

                // Form Input Token
                TextField(
                  controller: _tokenController,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: "Masukkan Token Ujian",
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.lock, color: Colors.indigo),
                    filled: true,
                    fillColor: Colors.white,
                    helperText: "Contoh: MTK101 (Minta ke guru pengawas)",
                  ),
                ),
                const SizedBox(height: 25),

                // Tombol Validasi Masuk
                _isChecking
                    ? const CircularProgressIndicator()
                    : ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.indigo,
                          minimumSize: const Size(double.infinity, 50),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: _validasiDanMasukUjian,
                        child: const Text(
                          "Mulai Ujian",
                          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ),
                
                const SizedBox(height: 15),
                
                // Tombol Scan QR
                OutlinedButton.icon(
                  onPressed: () async {
                    if (_namaController.text.trim().isEmpty || _nisnController.text.trim().isEmpty) {
                      _showSnackbar("Ketik nama dan NISN kamu terlebih dahulu!", Colors.orange);
                      return;
                    }

                    final hasilScan = await Navigator.push<String>(
                      context,
                      MaterialPageRoute(builder: (context) => const ScannerPage()),
                    );

                    if (hasilScan != null && hasilScan.isNotEmpty) {
                      setState(() {
                        _tokenController.text = hasilScan.toUpperCase();
                      });
                      _validasiDanMasukUjian();
                    }
                  },
                  icon: const Icon(Icons.qr_code_scanner, color: Colors.indigo),
                  label: const Text("Scan QR Token", style: TextStyle(color: Colors.indigo)),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 50),
                    side: const BorderSide(color: Colors.indigo),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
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