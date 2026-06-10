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
                      // Header
                      const Icon(Icons.psychology_alt, size: 80, color: Colors.indigo)
                          .animate().scale(duration: 600.ms, curve: Curves.easeOutBack),
                      const SizedBox(height: 20),
                      const Text("Selamat Datang", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold))
                          .animate().fadeIn(delay: 300.ms),

                      const SizedBox(height: 40),
                      
                      // Inputs
                      TextFormField(
                        controller: _emailController,
                        decoration: _inputDecor("Email", Icons.email_outlined),
                      ).animate().fadeIn(delay: 400.ms).slideX(begin: -0.1),
                      
                      const SizedBox(height: 16),
                      
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        decoration: _inputDecor("Password", Icons.lock_outline, isPassword: true),
                      ).animate().fadeIn(delay: 500.ms).slideX(begin: -0.1),

                      const SizedBox(height: 30),
                      
                      // Button
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _prosesLogin,
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.indigo, padding: const EdgeInsets.all(16)),
                          child: const Text("Masuk", style: TextStyle(color: Colors.white)),
                        ),
                      ).animate().fadeIn(delay: 600.ms),

                      TextButton(
                        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const RegisterPage())),
                        child: const Text("Belum punya akun? Daftar"),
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
      suffixIcon: isPassword ? IconButton(icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility), onPressed: () => setState(() => _obscurePassword = !_obscurePassword)) : null,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
    );
  }
}