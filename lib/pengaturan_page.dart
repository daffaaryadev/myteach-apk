import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart'; // Import Firebase Auth untuk kelola akun
import 'main.dart'; // Membaca objek global temaAplikasi (ValueNotifier)

// ============================================================================
// PENTING: Ganti 'login_page.dart' di bawah ini dengan nama file login kamu!
// ============================================================================
import 'login_page.dart'; 

class PengaturanPage extends StatelessWidget {
  const PengaturanPage({super.key});

  // 1. FUNGSI UTAMA: UBAH KATA SANDI VIA FIREBASE AUTH
  // Mengirimkan email reset password langsung ke akun guru yang sedang aktif
  Future<void> _prosesUbahKataSandi(BuildContext context) async {
    final User? user = FirebaseAuth.instance.currentUser;

    if (user != null && user.email != null) {
      try {
        await FirebaseAuth.instance.sendPasswordResetEmail(email: user.email!);
        if (context.mounted) {
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              title: const Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.green, size: 28),
                  SizedBox(width: 10),
                  Text("Email Terkirim"),
                ],
              ),
              content: Text(
                "Link pengaturan ulang kata sandi telah dikirim ke alamat email:\n\n${user.email}\n\nSilakan periksa kotak masuk atau folder spam email Anda.",
                style: const TextStyle(height: 1.4),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Paham", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.teal)),
                )
              ],
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Gagal mengirim email reset: $e"), backgroundColor: Colors.red),
          );
        }
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Sesi pengguna tidak ditemukan. Silakan login kembali!"), backgroundColor: Colors.red),
      );
    }
  }

  // 2. FUNGSI UTAMA: LOG OUT DARI FIREBASE AUTH (FIX TANPA EROR ROUTE)
  Future<void> _prosesLogOut(BuildContext context) async {
    try {
      // Proses keluar dari Firebase Session
      await FirebaseAuth.instance.signOut();
      
      if (context.mounted) {
        // Navigasi manual yang membersihkan seluruh history halaman sebelumnya,
        // sehingga user tidak bisa klik tombol 'Back' fisik untuk kembali ke dashboard.
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            // ========================================================================
            // PENTING: Jika nama class loginmu bukan LoginPage, ganti di bawah ini!
            // ========================================================================
            builder: (context) => const LoginPage(), 
          ),
          (Route<dynamic> route) => false,
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Gagal keluar akun: $e"), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Menyesuaikan warna background halaman berdasarkan mode gelap/terang sistem
    final isDarkStyle = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDarkStyle ? Colors.grey.shade50 : Colors.grey.shade50,
      appBar: AppBar(
        title: const Text("Pengaturan", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.grey.shade700,
        iconTheme: const IconThemeData(color: Colors.white),
        centerTitle: true,
      ),
      // Menggunakan ValueListenableBuilder agar Switch merespon tema global secara realtime
      body: ValueListenableBuilder<ThemeMode>(
        valueListenable: temaAplikasi,
        builder: (context, modeSekarang, child) {
          bool isDarkMode = modeSekarang == ThemeMode.dark;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // KATEGORI BARU: TAMPILAN (DARK MODE / LIGHT MODE)
              const Text(
                "Tampilan Sistem",
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.indigo),
              ),
              const SizedBox(height: 8),
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: SwitchListTile(
                  secondary: Icon(
                    isDarkMode ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                    color: isDarkMode ? Colors.amber : Colors.blue,
                  ),
                  title: const Text("Mode Gelap (Dark Mode)", style: TextStyle(fontWeight: FontWeight.w500)),
                  subtitle: const Text("Ubah tema visual dasbor aplikasi"),
                  value: isDarkMode,
                  onChanged: (bool nilaiBaru) {
                    temaAplikasi.value = nilaiBaru ? ThemeMode.dark : ThemeMode.light;
                  },
                ),
              ),
              const SizedBox(height: 20),

              // KATEGORI 1: AKUN & KEAMANAN
              const Text(
                "Akun & Keamanan",
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.indigo),
              ),
              const SizedBox(height: 8),
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.lock_reset_rounded, color: Colors.orange),
                      title: const Text("Ubah Kata Sandi", style: TextStyle(fontWeight: FontWeight.w500)),
                      subtitle: const Text("Ganti password akun Guru via Email"),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 14),
                      onTap: () => _prosesUbahKataSandi(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // KATEGORI 2: INFORMASI APLIKASI
              const Text(
                "Tentang Aplikasi",
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.indigo),
              ),
              const SizedBox(height: 8),
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Column(
                  children: [
                    const ListTile(
                      leading: Icon(Icons.info_outline_rounded, color: Colors.blue),
                      title: Text("Versi Aplikasi"),
                      trailing: Text("v1.0.0", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
                    ),
                    const Divider(height: 1, thickness: 0.5),
                    ListTile(
                      leading: const Icon(Icons.verified_user_rounded, color: Colors.green),
                      title: const Text("Lisensi Sistem"),
                      subtitle: const Text("Hak Cipta © 2026 Daf Dev"),
                      onTap: () {
                        _showInfoDialog(context, "Lisensi", "Aplikasi ini dilindungi dan dikembangkan untuk platform ujian & bahan ajar digital.");
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 35),

              // TOMBOL LOG OUT UTAMA
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.shade600,
                  minimumSize: const Size(double.infinity, 50),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 2,
                ),
                icon: const Icon(Icons.logout_rounded, color: Colors.white),
                label: const Text(
                  "Keluar Akun (Log Out)",
                  style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                ),
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      title: const Text("Keluar Aplikasi?"),
                      content: const Text("Apakah Anda yakin ingin keluar dari Dashboard My Teach?"),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text("Batal"),
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          onPressed: () {
                            Navigator.pop(context); // Tutup dialog konfirmasi dulu
                            _prosesLogOut(context); // Jalankan fungsi bersih log out
                          },
                          child: const Text("Keluar", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }

  void _showInfoDialog(BuildContext context, String judul, String pesan) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Text(judul),
        content: Text(pesan),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Tutup"),
          )
        ],
      ),
    );
  }
}