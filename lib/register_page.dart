import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_animate/flutter_animate.dart'; // Import package animasi

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _namaController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _pinController = TextEditingController();
  
  bool _obscurePassword = true;
  bool _obscurePin = true;
  final String _pinGuruRahasia = "123456"; 
  String _selectedRole = 'Siswa';
  bool _isLoading = false;

  void _prosesDaftar() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedRole == 'Guru' && _pinController.text != _pinGuruRahasia) {
      _tampilkanSnackbar("PIN Verifikasi Guru salah!", Colors.red);
      return;
    }

    setState(() => _isLoading = true);
    try {
      UserCredential userCredential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      await FirebaseFirestore.instance.collection('users').doc(userCredential.user!.uid).set({
        'nama': _namaController.text.trim(),
        'email': _emailController.text.trim(),
        'role': _selectedRole.toLowerCase(),
        'dibuat_pada': FieldValue.serverTimestamp(),
      });

      _tampilkanSnackbar("Registrasi Berhasil!", Colors.green);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      _tampilkanSnackbar("Error: $e", Colors.red);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _tampilkanSnackbar(String teks, Color warna) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(teks), backgroundColor: warna));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FD),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.indigo,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.indigo))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // --- Judul dengan Animasi ---
                    const Text("Buat Akun Baru", style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFF2D3436)))
                        .animate().fadeIn().slideY(begin: -0.2),
                    const Text("Lengkapi data untuk memulai ujian AI", style: TextStyle(color: Colors.grey))
                        .animate().fadeIn(delay: 200.ms),
                    const SizedBox(height: 30),

                    // --- Inputan dengan Staggered Animation ---
                    ...[
                      _buildModernInput(controller: _namaController, label: "Nama Lengkap", icon: Icons.person_outline),
                      _buildModernInput(controller: _emailController, label: "Alamat Email", icon: Icons.email_outlined, keyboardType: TextInputType.emailAddress),
                      _buildModernInput(controller: _passwordController, label: "Password", icon: Icons.lock_outline, isPassword: true, obscure: _obscurePassword, onToggle: () => setState(() => _obscurePassword = !_obscurePassword)),
                    ].map((e) => Padding(padding: const EdgeInsets.only(bottom: 16), child: e)).toList()
                     .animate(interval: 100.ms).fadeIn().slideX(begin: -0.1),

                    // --- Dropdown ---
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedRole,
                          isExpanded: true,
                          items: ['Siswa', 'Guru'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
                          onChanged: (v) => setState(() => _selectedRole = v!),
                        ),
                      ),
                    ).animate().fadeIn(delay: 500.ms),

                    // --- Input PIN Guru ---
                    if (_selectedRole == 'Guru') ...[
                      const SizedBox(height: 16),
                      _buildModernInput(controller: _pinController, label: "PIN Khusus Guru", icon: Icons.vpn_key_outlined, isPassword: true, obscure: _obscurePin, onToggle: () => setState(() => _obscurePin = !_obscurePin), isPin: true)
                          .animate().fadeIn().slideY(begin: -0.2, duration: 400.ms),
                    ],

                    const SizedBox(height: 30),
  
                    // --- Tombol Daftar ---
                    ElevatedButton(
                      onPressed: _prosesDaftar,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _selectedRole == 'Guru' ? Colors.red.shade700 : Colors.indigo,
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        elevation: 0,
                      ),
                      child: const Text("Daftar Sekarang", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    ).animate().scale(delay: 600.ms, curve: Curves.easeOutBack),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildModernInput({required TextEditingController controller, required String label, required IconData icon, bool isPassword = false, bool obscure = false, VoidCallback? onToggle, TextInputType keyboardType = TextInputType.text, bool isPin = false}) {
    return TextFormField(
      controller: controller,
      obscureText: isPassword ? obscure : false,
      keyboardType: keyboardType,
      maxLength: isPin ? 6 : null,
      decoration: InputDecoration(
        filled: true,
        fillColor: Colors.white,
        labelText: label,
        counterText: "",
        prefixIcon: Icon(icon),
        suffixIcon: isPassword ? IconButton(icon: Icon(obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined), onPressed: onToggle) : null,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      ),
    );
  }
}