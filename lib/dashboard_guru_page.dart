import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart'; // Tambahan untuk Firebase
import 'package:cloud_firestore/cloud_firestore.dart'; // Tambahan untuk Firestore

import 'buat_soal_page.dart';
import 'buat_peta_konsep_page.dart';
import 'buat_rangkuman_page.dart';
import 'daftar_siswa_page.dart';
import 'bank_bahan_ajar_page.dart';
import 'pengaturan_page.dart';
import 'onlinekan_soal_page.dart';
import 'lihat_nilai_page.dart';
import 'login_page.dart'; // Pastikan import halaman login Anda sudah benar

class DashboardGuruPage extends StatefulWidget {
  const DashboardGuruPage({super.key});

  @override
  State<DashboardGuruPage> createState() => _DashboardGuruPageState();
}

class _DashboardGuruPageState extends State<DashboardGuruPage> {
  String _namaGuru = "Memuat nama..."; // Nama default awal

  @override
  void initState() {
    super.initState();
    _ambilDataGuru();
  }

  // FUNGSI UNTUK MENGAMBIL NAMA DARI FIRESTORE
  Future<void> _ambilDataGuru() async {
    try {
      User? user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        DocumentSnapshot userDoc =
            await FirebaseFirestore.instance
                .collection('users')
                .doc(user.uid)
                .get();

        if (userDoc.exists && mounted) {
          setState(() {
            var data = userDoc.data() as Map<String, dynamic>;
            // Mengambil field 'nama'. Sesuaikan tulisan 'nama' dengan yang ada di Firestore Anda
            _namaGuru = data['nama'] ?? 'Bapak/Ibu Guru';
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _namaGuru = "Bapak/Ibu Guru");
      }
      print("Error mengambil data guru: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(
        0xFFF4F6FA,
      ), // Background abu-abu soft agar card terlihat kontras
      appBar: AppBar(
        title: const Text(
          "Dashboard Guru",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.indigo,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            onPressed: () async {
              // Logika logout Firebase asli
              await FirebaseAuth.instance.signOut();
              if (mounted) {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginPage()),
                );
              }
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ==================== 1. TAMPILAN PROFIL & NAMA LOGIN ====================
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  // Icon Lingkaran Profil Orang
                  const CircleAvatar(
                    radius: 26,
                    backgroundColor: Color(0xFFE8EAF6),
                    child: Icon(
                      Icons.person_rounded,
                      color: Colors.indigo,
                      size: 30,
                    ),
                  ),
                  const SizedBox(width: 16),

                  // Teks Sambutan & Nama Dinamis
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Selamat Datang 👋",
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _namaGuru,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20), // Jarak antara profil dan Grid Menu
            // ==================== 2. GRID MENU (KODE ASLI ANDA) ====================
            Expanded(
              child: GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                children: [
                  _menuButton(
                    context,
                    "Online-kan Soal",
                    Icons.cloud_upload,
                    Colors.blueAccent,
                    const OnlinekanSoalPage(),
                  ),
                  _menuButton(
                    context,
                    "Nilai Siswa",
                    Icons.assessment,
                    Colors.green,
                    const LihatNilaiPage(namaSiswa: "Nama Siswa"),
                  ),
                  _menuButton(
                    context,
                    "Buat Soal",
                    Icons.edit_note,
                    Colors.blue,
                    const BuatSoalPage(),
                  ),
                  _menuButton(
                    context,
                    "Peta Konsep",
                    Icons.account_tree,
                    Colors.teal,
                    const BuatPetaKonsepPage(),
                  ),
                  _menuButton(
                    context,
                    "Rangkuman",
                    Icons.summarize,
                    Colors.orange,
                    const BuatRangkumanPage(),
                  ),
                  _menuButton(
                    context,
                    "Daftar Siswa",
                    Icons.group,
                    Colors.purple,
                    const DaftarSiswaPage(),
                  ),
                  _menuButton(
                    context,
                    "Bahan Ajar",
                    Icons.book,
                    Colors.red,
                    const BankBahanAjarPage(),
                  ),
                  _menuButton(
                    context,
                    "Pengaturan",
                    Icons.settings,
                    Colors.grey,
                    const PengaturanPage(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _menuButton(
    BuildContext context,
    String title,
    IconData icon,
    Color color,
    Widget page,
  ) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap:
            () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => page),
            ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // 1. Amankan icon & color (bukan const karena menggunakan variabel)
            Icon(icon, size: 40, color: color),

            // 2. Ini boleh const karena nilainya tetap
            const SizedBox(height: 10),

            // 3. Pastikan di depan Text(.. ini TIDAK ADA kata 'const'
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
