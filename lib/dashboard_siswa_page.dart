import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'lihat_nilai_page.dart';
import 'pengaturan_page.dart';
import 'gerbang_masuk_page.dart';
import 'siswa_lihat_peta_konsep.dart';

class DashboardSiswaPage extends StatefulWidget {
  const DashboardSiswaPage({super.key});

  @override
  State<DashboardSiswaPage> createState() => _DashboardSiswaPageState();
}

class _DashboardSiswaPageState extends State<DashboardSiswaPage> {
  String _namaSiswa = "Siswa";

  @override
  void initState() {
    super.initState();
    _ambilDataSiswa();
  }

  // Mengambil nama siswa dari Firestore berdasarkan UID yang sedang login
  Future<void> _ambilDataSiswa() async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      DocumentSnapshot doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      if (doc.exists) {
        setState(() {
          _namaSiswa = doc.get('nama') ?? "Siswa";
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FD),
      body: Column(
        children: [
          // 1. HERO HEADER (Modern & Clean)
          Container(
            padding: const EdgeInsets.fromLTRB(24, 60, 24, 30),
            decoration: const BoxDecoration(
              color: Colors.teal,
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(30),
                bottomRight: Radius.circular(30),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Selamat Datang,", style: TextStyle(color: Colors.white70, fontSize: 14)),
                    Text(_namaSiswa, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                  ],
                ),
                const CircleAvatar(backgroundColor: Colors.white24, radius: 25, child: Icon(Icons.person, color: Colors.white)),
              ],
            ),
          ),

          // 2. GRID MENU
          Expanded(
            child: GridView.count(
              padding: const EdgeInsets.all(20),
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              children: [
                _menuSiswa("Materi", Icons.account_tree_rounded, Colors.green, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LihatPetaKonsepSiswa()))),
                _menuSiswa("Mulai Ujian", Icons.quiz_rounded, Colors.orange, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GerbangMasukPage()))),
                _menuSiswa("Lihat Nilai", Icons.grade_rounded, Colors.blue, () => Navigator.push(context, MaterialPageRoute(builder: (_) => LihatNilaiPage(namaSiswa: _namaSiswa)))),
                _menuSiswa("Pengaturan", Icons.settings_rounded, Colors.purple, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PengaturanPage()))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _menuSiswa(String title, IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4)),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle),
              child: Icon(icon, size: 35, color: color),
            ),
            const SizedBox(height: 12),
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          ],
        ),
      ),
    );
  }
}