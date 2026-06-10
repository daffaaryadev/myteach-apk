import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class LihatPetaKonsepSiswa extends StatelessWidget {
  const LihatPetaKonsepSiswa({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text(
          "Peta Konsep Materi", 
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)
        ),
        backgroundColor: Colors.teal,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: StreamBuilder<QuerySnapshot>(
        // SINKRON: Mengurutkan dari peta konsep yang paling baru dibuat guru
        stream: FirebaseFirestore.instance
            .collection('peta_konsep')
            .orderBy('dibuat_pada', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          // 1. Cek loading data
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Colors.teal));
          }
          
          // 2. Cek jika terjadi error (Misal: Belum buat indeks di Firebase, hapus orderBy jika eror)
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Text(
                  "Eror: ${snapshot.error}", 
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            );
          }

          // 3. Jika data kosong
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.account_tree_outlined, size: 70, color: Colors.grey),
                  SizedBox(height: 15),
                  Text(
                    "Belum ada peta konsep dari Guru.", 
                    style: TextStyle(color: Colors.grey, fontSize: 16, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            );
          }

          // 4. Tampilkan daftar Peta Konsep hasil rancangan Gemini AI Guru
          return ListView.builder(
            padding: const EdgeInsets.all(15),
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              var data = snapshot.data!.docs[index].data() as Map<String, dynamic>;
              
              // DIKONEKSIKAN LANGSUNG DENGAN VARIABEL DI KODE GURU KAMU
              String mataPelajaran = data['mata_pelajaran'] ?? 'Umum';
              String topikUtama = data['topik_utama'] ?? 'Tanpa Topik';
              
              // Mengambil array sub_topik dari Firestore
              List<dynamic> subTopikRaw = data['sub_topik'] ?? [];
              List<String> daftarSubTopik = subTopikRaw.map((e) => e.toString()).toList();

              return Card(
                elevation: 3,
                margin: const EdgeInsets.only(bottom: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Badge Kategori Mata Pelajaran
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.red.shade700, // Menyamakan tema merah Guru untuk penanda mapel
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          mataPelajaran.toUpperCase(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      
                      // Judul Utama / Topik Utama Peta Konsep
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.center_focus_strong, color: Colors.teal, size: 24),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              topikUtama,
                              style: const TextStyle(
                                fontSize: 18, 
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 25, thickness: 1),
                      
                      const Row(
                        children: [
                          Icon(Icons.account_tree_outlined, size: 16, color: Colors.grey),
                          SizedBox(width: 6),
                          Text(
                            "Cabang Konsep (Rancangan AI):",
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.grey),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      
                      // MENGGUNAKAN WRAP AGAR SUB-TOPIK BERBENTUK KOTAK NODES SEPERTI DIAGRAM MENTAL
                      Wrap(
                        spacing: 8.0,    // Jarak horizontal antar kotak materi
                        runSpacing: 8.0, // Jarak vertikal jika kotak turun ke baris baru
                        children: daftarSubTopik.map((subMateri) {
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.teal.withOpacity(0.06),
                              border: Border.all(color: Colors.teal.withOpacity(0.25)),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              subMateri,
                              style: TextStyle(
                                fontSize: 13, 
                                fontWeight: FontWeight.w500,
                                color: Colors.teal.shade900
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}