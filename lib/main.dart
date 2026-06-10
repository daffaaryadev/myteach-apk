import 'package:apktest1/login_page.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

// IMPORT PAGE
import 'daftar_siswa_page.dart';
import 'buat_soal_page.dart';
import 'onlinekan_soal_page.dart';
import 'lihat_nilai_page.dart';
import 'gerbang_masuk_page.dart';
import 'buat_rangkuman_page.dart';
import 'bank_bahan_ajar_page.dart';
import 'buat_peta_konsep_page.dart';
import 'pengaturan_page.dart';

// FIX: Objek global untuk mengontrol tema aplikasi secara real-time
final ValueNotifier<ThemeMode> temaAplikasi = ValueNotifier(ThemeMode.light);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const MaterialApp(home: LoginPage()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // FIX: Membungkus MaterialApp dengan ValueListenableBuilder agar tema mendengarkan perubahan saklar
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: temaAplikasi,
      builder: (context, modeSekarang, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'My Teach',
          // Konfigurasi Tema Terang (Light Mode)
          theme: ThemeData(
            brightness: Brightness.light,
            primarySwatch: Colors.blue,
            scaffoldBackgroundColor: Colors.grey.shade100,
          ),
          // Konfigurasi Tema Gelap (Dark Mode)
          darkTheme: ThemeData(
            brightness: Brightness.dark,
            scaffoldBackgroundColor: Colors.grey.shade900,
          ),
          themeMode: modeSekarang, // Mengikuti data dari saklar switch
          home: const LoginPage(),
        );
      },
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.indigo,
        title: const Text(
          "My Teach Dashboard",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: "Masuk Sebagai Siswa",
            icon: const Icon(Icons.school, color: Colors.white),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const GerbangMasukPage()),
              );
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 10),
            const Text(
              "Hai, Pak/Bu Guru 👋",
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              "Kelola pembelajaran dan ujian siswa dengan mudah.",
              style: TextStyle(fontSize: 15, color: Colors.grey.shade700),
            ),
            const SizedBox(height: 25),
            Expanded(
              child: GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                childAspectRatio: 1.05,
                children: [
                  menuUtama(context, "Onlinekan Soal", Icons.cloud_upload_rounded, Colors.orange),
                  menuUtama(context, "Rekap Nilai", Icons.bar_chart_rounded, Colors.green),
                  menuUtama(context, "Bank Bahan Ajar", Icons.book_rounded, Colors.blue),
                  menuUtama(context, "Daftar Siswa", Icons.people_alt_rounded, Colors.purple),
                  menuUtama(context, "Buat Peta Konsep", Icons.account_tree_rounded, Colors.red),
                  menuUtama(context, "Buat Rangkuman", Icons.description_rounded, Colors.teal),
                  menuUtama(context, "Buat Soal", Icons.edit_note_rounded, Colors.indigo),
                  menuUtama(context, "Pengaturan", Icons.settings_rounded, Colors.grey),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Widget menuUtama(BuildContext context, String judul, IconData icon, Color warna) {
    return Material(
      color: Theme.of(context).cardColor, // Mengikuti warna tema (gelap/terang)
      borderRadius: BorderRadius.circular(22),
      elevation: 3,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () {
          if (judul == "Daftar Siswa") {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const DaftarSiswaPage()));
          } else if (judul == "Buat Soal") {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const BuatSoalPage()));
          } else if (judul == "Onlinekan Soal") {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const OnlinekanSoalPage()));
          } else if (judul == "Rekap Nilai") {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const LihatNilaiPage(namaSiswa: "Nama Siswa")));
          } else if (judul == "Buat Rangkuman") {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const BuatRangkumanPage()));
          } else if (judul == "Bank Bahan Ajar") {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const BankBahanAjarPage()));
          } else if (judul == "Buat Peta Konsep") {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const BuatPetaKonsepPage()));
          } else if (judul == "Pengaturan") {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const PengaturanPage()));
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: warna.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(icon, size: 42, color: warna),
              ),
              const SizedBox(height: 16),
              Text(
                judul,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      ),
    );
  }
}