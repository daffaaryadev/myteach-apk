import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_animate/flutter_animate.dart'; // Pastikan sudah di-install

import 'register_page.dart';
import 'dashboard_guru_page.dart';
import 'dashboard_siswa_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  
  bool _isLoading = false;
  bool _obscurePassword = true;

  // FUNGSI LOGIN
  Future<void> _prosesLogin() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      UserCredential userCredential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userCredential.user!.uid)
          .get();

      if (userDoc.exists && mounted) {
        String role = (userDoc.data() as Map<String, dynamic>)['role'] ?? 'siswa';
        
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => role == 'guru' ? const DashboardGuruPage() : const DashboardSiswaPage()),
        );
      }
    } on FirebaseAuthException catch (e) {
      _tampilkanSnackbar(e.message ?? "Gagal login", Colors.red);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _tampilkanSnackbar(String teks, Color warna) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(teks), backgroundColor: warna));
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FD),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.indigo))
          : Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      // ==================== HEADER & BRANDING ====================
                      const Icon(Icons.psychology_alt, size: 85, color: Colors.indigo)
                          .animate().scale(duration: 600.ms, curve: Curves.easeOutBack),
                      const SizedBox(height: 12),
                      
                      // Judul Aplikasi Utama
                      const Text(
                        "MyTeach",
                        style: TextStyle(
                          fontSize: 36, 
                          fontWeight: FontWeight.bold, 
                          color: Colors.indigo,
                          letterSpacing: 1.5,
                        ),
                      ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.2, curve: Curves.easeOutQuad),
                      
                      // Slogan Aplikasi
                      const Text(
                        "Cerdas Mengajar, Mudah Menguji bersama AI",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14, 
                          color: Colors.grey, 
                          fontStyle: FontStyle.italic,
                          fontWeight: FontWeight.w500,
                        ),
                      ).animate().fadeIn(delay: 400.ms),
                      
                      const SizedBox(height: 24),
                      const Divider(color: Colors.black12, thickness: 1, indent: 40, endIndent: 40),
                      const SizedBox(height: 16),
                      
                      // Sub-teks Selamat Datang
                      const Text(
                        "Selamat Datang", 
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Color(0xFF2D3436)),
                      ).animate().fadeIn(delay: 500.ms),

                      const SizedBox(height: 32),
                      
                      // ==================== INPUT FIELDS ====================
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: _inputDecor("Email", Icons.email_outlined),
                        validator: (v) => v == null || v.isEmpty ? "Email wajib diisi" : null,
                      ).animate().fadeIn(delay: 600.ms).slideX(begin: -0.05),
                      
                      const SizedBox(height: 16),
                      
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        decoration: _inputDecor("Password", Icons.lock_outline, isPassword: true),
                        validator: (v) => v == null || v.isEmpty ? "Password wajib diisi" : null,
                      ).animate().fadeIn(delay: 700.ms).slideX(begin: -0.05),

                      const SizedBox(height: 32),
                      
                      // ==================== BUTTONS ====================
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _prosesLogin,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.indigo, 
                            padding: const EdgeInsets.all(18),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            elevation: 0,
                          ),
                          child: const Text(
                            "Masuk ke Dashboard", 
                            style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ).animate().fadeIn(delay: 800.ms),

                      const SizedBox(height: 16),

                      TextButton(
                        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const RegisterPage())),
                        child: const Text(
                          "Belum punya akun? Daftar di sini", 
                          style: TextStyle(color: Colors.indigo, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  InputDecoration _inputDecor(String label, IconData icon, {bool isPassword = false}) {
    return InputDecoration(
      filled: true,
      fillColor: Colors.white,
      labelText: label,
      prefixIcon: Icon(icon),
      suffixIcon: isPassword 
          ? IconButton(
              icon: Icon(_obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined), 
              onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
            ) 
          : null,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
    );
  }
}