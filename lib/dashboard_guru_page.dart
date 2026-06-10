import 'package:flutter/material.dart';
import 'buat_soal_page.dart';
import 'buat_peta_konsep_page.dart';
import 'buat_rangkuman_page.dart';
import 'daftar_siswa_page.dart';
import 'bank_bahan_ajar_page.dart';
import 'pengaturan_page.dart';
import 'onlinekan_soal_page.dart';
import 'lihat_nilai_page.dart';

class DashboardGuruPage extends StatelessWidget {
  const DashboardGuruPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Dashboard Guru", style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.indigo,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            onPressed: () {
              // Tambahkan logika logout di sini kalau sudah ada
              Navigator.pop(context);
            },
          )
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: GridView.count(
          crossAxisCount: 2,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          children: [
            _menuButton(context, "Online-kan Soal", Icons.cloud_upload, Colors.blueAccent, const OnlinekanSoalPage()),
            _menuButton(context, "Nilai Siswa", Icons.assessment, Colors.green, const LihatNilaiPage(namaSiswa: "Nama Siswa",)),
            _menuButton(context, "Buat Soal", Icons.edit_note, Colors.blue, const BuatSoalPage()),
            _menuButton(context, "Peta Konsep", Icons.account_tree, Colors.teal, const BuatPetaKonsepPage()),
            _menuButton(context, "Rangkuman", Icons.summarize, Colors.orange, const BuatRangkumanPage()),
            _menuButton(context, "Daftar Siswa", Icons.group, Colors.purple, const DaftarSiswaPage()),
            _menuButton(context, "Bahan Ajar", Icons.book, Colors.red, const BankBahanAjarPage()),
            _menuButton(context, "Pengaturan", Icons.settings, Colors.grey, const PengaturanPage()),
          ],
        ),
      ),
    );
  }

  Widget _menuButton(BuildContext context, String title, IconData icon, Color color, Widget page) {
    return Card(
      elevation: 4,
      child: InkWell(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => page)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 40, color: color),
            const SizedBox(height: 10),
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}