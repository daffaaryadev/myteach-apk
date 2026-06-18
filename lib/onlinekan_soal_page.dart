import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:qr_flutter/qr_flutter.dart'; // <--- Import package QR Code baru
import 'qr_soal_page.dart';

class OnlinekanSoalPage extends StatefulWidget {
  const OnlinekanSoalPage({super.key});

  @override
  State<OnlinekanSoalPage> createState() => _OnlinekanSoalPageState();
}

class _OnlinekanSoalPageState extends State<OnlinekanSoalPage> {
  final TextEditingController _judulController = TextEditingController();
  final TextEditingController _kodeController = TextEditingController();

  bool _isLoading = false;

  TimeOfDay? _jamMulai;
  TimeOfDay? _jamSelesai;

  // =====================================================
  // PILIH JAM
  // =====================================================
  Future<void> _pilihJam(BuildContext context, bool apakahMulai) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );

    if (picked != null) {
      setState(() {
        if (apakahMulai) {
          _jamMulai = picked;
        } else {
          _jamSelesai = picked;
        }
      });
    }
  }

  // =====================================================
  // SNACKBAR
  // =====================================================
  void _showSnack(String pesan, Color warna) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(pesan),
        backgroundColor: warna,
      ),
    );
  }

  // =====================================================
  // ONLINEKAN UJIAN
  // =====================================================
  Future<void> _simpanSoal() async {
    String judul = _judulController.text.trim();
    String token = _kodeController.text.trim().toUpperCase();

    if (judul.isEmpty || token.isEmpty || _jamMulai == null || _jamSelesai == null) {
      _showSnack("Semua data wajib diisi!", Colors.orange);
      return;
    }

    DateTime sekarang = DateTime.now();

    DateTime waktuMulai = DateTime(
      sekarang.year,
      sekarang.month,
      sekarang.day,
      _jamMulai!.hour,
      _jamMulai!.minute,
    );

    DateTime waktuSelesai = DateTime(
      sekarang.year,
      sekarang.month,
      sekarang.day,
      _jamSelesai!.hour,
      _jamSelesai!.minute,
    );

    if (waktuSelesai.isBefore(waktuMulai)) {
      waktuSelesai = waktuSelesai.add(const Duration(days: 1));
    }

    if (waktuSelesai.isAtSameMomentAs(waktuMulai)) {
      _showSnack("Jam selesai tidak boleh sama!", Colors.red);
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final cekSoal = await FirebaseFirestore.instance
          .collection('soal')
          .where('token_ujian', isEqualTo: token)
          .limit(1)
          .get();

      if (cekSoal.docs.isEmpty) {
        setState(() {
          _isLoading = false;
        });
        _showSnack("Token soal tidak ditemukan!", Colors.red);
        return;
      }

      String jamMulai = "${_jamMulai!.hour.toString().padLeft(2, '0')}:${_jamMulai!.minute.toString().padLeft(2, '0')}";
      String jamSelesai = "${_jamSelesai!.hour.toString().padLeft(2, '0')}:${_jamSelesai!.minute.toString().padLeft(2, '0')}";

      await FirebaseFirestore.instance
          .collection('ujian')
          .doc(token)
          .set({
        'is_aktif': true,
        'token': token,
        'nama_ujian': judul,
        'jam_mulai': jamMulai,
        'jam_selesai': jamSelesai,
        'diaktifkan_pada': FieldValue.serverTimestamp(),
      });

      _judulController.clear();
      _kodeController.clear();
      setState(() {
        _jamMulai = null;
        _jamSelesai = null;
        _isLoading = false;
      });

      _showSnack("Ujian berhasil di-onlinekan!", Colors.green);

      if (!mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => QRSoalPage(kodeSoal: token),
        ),
      );
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showSnack("Terjadi error:\n$e", Colors.red);
    }
  }

  // =====================================================
  // TUTUP UJIAN
  // =====================================================
  Future<void> _tutupUjian(String token) async {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Tutup Ujian?"),
          content: Text("Token $token akan ditutup."),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Batal"),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () async {
                Navigator.pop(context);

                await FirebaseFirestore.instance
                    .collection('ujian')
                    .doc(token)
                    .update({
                  'is_aktif': false,
                });

                _showSnack("Ujian dengan token $token ditutup!", Colors.red);
              },
              child: const Text("Tutup", style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  // =====================================================
  // UI UTAMA
  // =====================================================
  @override
  Widget build(BuildContext context) {        
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: const Text("Onlinekan Ujian", style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.indigo,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _judulController,
              decoration: const InputDecoration(
                labelText: "Judul Ujian",
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.book),
              ),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: _kodeController,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: "Token Ujian",
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.key),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _pilihJam(context, true),
                    icon: const Icon(Icons.timer),
                    label: Text(_jamMulai == null ? "Jam Mulai" : _jamMulai!.format(context)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _pilihJam(context, false),
                    icon: const Icon(Icons.access_time),
                    label: Text(_jamSelesai == null ? "Jam Selesai" : _jamSelesai!.format(context)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 25),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.indigo),
                onPressed: _isLoading ? null : _simpanSoal,
                icon: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : const Icon(Icons.cloud_upload, color: Colors.white),
                label: Text(
                  _isLoading ? "Memproses..." : "Onlinekan Ujian",
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 35),
            const Divider(),
            const SizedBox(height: 10),
            const Text(
              "Daftar Ujian yang Sedang Aktif:",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.indigo),
            ),
            const SizedBox(height: 10),

            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('ujian')
                  .where('is_aktif', isEqualTo: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Center(child: Text("Tidak ada ujian aktif")),
                  );
                }

                return Column(
                  children: snapshot.data!.docs.map((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    
                    // Memanggil widget kustom kartu ujian yang mendukung fitur Tampilkan QR
                    return UjianAktifCard(
                      data: data,
                      onTutupPressed: () => _tutupUjian(data['token'] ?? "-"),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ===========================================================================
// WIDGET KUSTOM KARTU UJIAN (DENGAN FITUR SHOW/HIDE QR CODE BARCODE)
// ===========================================================================
class UjianAktifCard extends StatefulWidget {
  final Map<String, dynamic> data;
  final VoidCallback onTutupPressed;

  const UjianAktifCard({
    super.key,
    required this.data,
    required this.onTutupPressed,
  });

  @override
  State<UjianAktifCard> createState() => _UjianAktifCardState();
}

class _UjianAktifCardState extends State<UjianAktifCard> {
  bool _tampilkanQR = false; // State untuk menyimpan status show/hide QR code

  @override
  Widget build(BuildContext context) {
    String judul = widget.data['nama_ujian'] ?? "-";
    String token = widget.data['token'] ?? "-";
    String mulai = widget.data['jam_mulai'] ?? "-";
    String selesai = widget.data['jam_selesai'] ?? "-";

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              judul,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Text("Token: $token", style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.indigo)),
            Text("Jam: $mulai - $selesai"),
            const SizedBox(height: 15),
            
            // ANIMASI / TAMPILAN QR CODE JIKA STATE TRUE
            if (_tampilkanQR) ...[
              Center(
                child: Container(
                  padding: const EdgeInsets.all(10),
                  margin: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: QrImageView(
                    data: token, // QR Code akan berisi string token ujian
                    version: QrVersions.auto,
                    size: 180.0,
                    gapless: false,
                  ),
                ),
              ),
              const Center(
                child: Text(
                  "Minta siswa scan QR di atas untuk masuk",
                  style: TextStyle(fontSize: 12, color: Colors.grey, fontStyle: FontStyle.italic),
                ),
              ),
              const SizedBox(height: 15),
            ],

            // BARIS TOMBOL AKSI
            Row(
              children: [
                // Tombol Tampilkan / Sembunyikan QR Code
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: _tampilkanQR ? Colors.orange : Colors.indigo),
                      foregroundColor: _tampilkanQR ? Colors.orange : Colors.indigo,
                    ),
                    onPressed: () {
                      setState(() {
                        _tampilkanQR = !_tampilkanQR; // Balikkan nilai boolean (Toggle)
                      });
                    },
                    icon: Icon(_tampilkanQR ? Icons.qr_code_2 : Icons.qr_code),
                    label: Text(_tampilkanQR ? "Sembunyikan QR" : "Tampilkan QR"),
                  ),
                ),
                const SizedBox(width: 10),
                // Tombol Tutup Ujian
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                    onPressed: widget.onTutupPressed,
                    child: const Text("Tutup Ujian", style: TextStyle(color: Colors.white)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}