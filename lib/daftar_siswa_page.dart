import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class DaftarSiswaPage extends StatefulWidget {
  const DaftarSiswaPage({super.key});

  @override
  State<DaftarSiswaPage> createState() => _DaftarSiswaPageState();
}

class _DaftarSiswaPageState extends State<DaftarSiswaPage> {
  final _namaController = TextEditingController();
  final _nisnController = TextEditingController();
  final _kelasController = TextEditingController();

  // ==========================================
  // FUNGSI TAMBAH / EDIT SISWA VIA DIALOG
  // ==========================================
  void _bukaFormSiswaDialog({String? docId, String? currentNama, String? currentNisn, String? currentKelas}) {
    // Jika sedang edit, kunci input NISN agar tidak diubah (karena NISN bertindak sebagai ID dokumen)
    bool isEditing = docId != null;

    if (isEditing) {
      _namaController.text = currentNama ?? '';
      _nisnController.text = currentNisn ?? '';
      _kelasController.text = currentKelas ?? '';
    } else {
      _namaController.clear();
      _nisnController.clear();
      _kelasController.clear();
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: Text(!isEditing ? "Tambah Siswa Baru" : "Edit Data Siswa"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: _namaController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: "Nama Lengkap", hintText: "Masukkan nama siswa"),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _nisnController,
                  enabled: !isEditing, // Jika edit, NISN tidak boleh diganti agar ID Firestore tidak rusak
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: "NISN / ID Siswa (NIM)", 
                    hintText: "Masukkan nomor induk",
                    fillColor: isEditing ? Colors.grey.shade200 : Colors.transparent,
                    filled: isEditing,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _kelasController,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(labelText: "Kelas", hintText: "Contoh: XII RPL 1"),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Batal"),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.purple),
              onPressed: () async {
                final namaInput = _namaController.text.trim();
                final nisnInput = _nisnController.text.trim();
                final kelasInput = _kelasController.text.trim();

                if (namaInput.isEmpty || nisnInput.isEmpty || kelasInput.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Semua kolom data wajib diisi!")),
                  );
                  return;
                }

                // Tampilkan loading indikator saat mengecek & menyimpan data
                showDialog(
                  context: context,
                  barrierDismissible: false,
                  builder: (context) => const Center(child: CircularProgressIndicator(color: Colors.purple)),
                );

                final dataSiswa = {
                  'nama': namaInput,
                  'nisn': nisnInput,
                  'kelas': kelasInput,
                  'diupdate_pada': FieldValue.serverTimestamp(),
                };

                try {
                  if (!isEditing) {
                    // 🔍 [FIX UTAMA]: Cek terlebih dahulu apakah NISN sudah terdaftar di Firestore
                    DocumentSnapshot cekNisn = await FirebaseFirestore.instance
                        .collection('siswa')
                        .doc(nisnInput)
                        .get();

                    if (cekNisn.exists) {
                      if (context.mounted) {
                        Navigator.pop(context); // Tutup loading indikator
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("Gagal! NISN sudah terdaftar atau tidak boleh sama."),
                            backgroundColor: Colors.orange,
                          ),
                        );
                      }
                      return; // Menghentikan eksekusi kode (tidak jadi simpan)
                    }

                    // Jika NISN belum terdaftar, simpan data baru
                    await FirebaseFirestore.instance
                        .collection('siswa')
                        .doc(nisnInput)
                        .set(dataSiswa);
                  } else {
                    // Update data lama berdasarkan ID dokumen (NISN)
                    await FirebaseFirestore.instance
                        .collection('siswa')
                        .doc(docId)
                        .update(dataSiswa);
                  }

                  if (context.mounted) {
                    Navigator.pop(context); // Tutup loading indikator
                    Navigator.pop(context); // Tutup dialog Form Siswa
                  }
                  
                  _namaController.clear();
                  _nisnController.clear();
                  _kelasController.clear();
                } catch (e) {
                  if (context.mounted) Navigator.pop(context); // Tutup loading indikator jika error
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text("Gagal menyimpan data: $e"), backgroundColor: Colors.red),
                  );
                }
              },
              child: const Text("Simpan", style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  // ==========================================
  // FUNGSI HAPUS DATA SISWA
  // ==========================================
  Future<void> _hapusSiswa(String docId, String nama) async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Hapus Data?"),
        content: Text("Apakah kamu yakin ingin menghapus data siswa bernama $nama?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Batal")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              Navigator.pop(context);
              await FirebaseFirestore.instance.collection('siswa').doc(docId).delete();
            },
            child: const Text("Hapus", style: TextStyle(color: Colors.white)),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Daftar Siswa Kelas", style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.purple,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('siswa').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text("Error: ${snapshot.error}"));
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());

          final docs = snapshot.data?.docs ?? [];

          if (docs.isEmpty) {
            return const Center(
              child: Text(
                "Belum ada data siswa.\nKlik tombol + di bawah untuk menambah.",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey, fontSize: 16),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(10),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final data = docs[index].data() as Map<String, dynamic>;
              final docId = docs[index].id;

              String nama = data['nama'] ?? '-';
              String nisn = data['nisn'] ?? '-';
              String kelas = data['kelas'] ?? '-';

              return Card(
                elevation: 2,
                margin: const EdgeInsets.symmetric(vertical: 5),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.purple.shade100,
                    child: Text(
                      nama.isNotEmpty ? nama[0].toUpperCase() : '?',
                      style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.purple),
                    ),
                  ),
                  title: Text(nama, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text("NISN: $nisn | Kelas: $kelas"),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blue),
                        onPressed: () => _bukaFormSiswaDialog(
                          docId: docId,
                          currentNama: nama,
                          currentNisn: nisn,
                          currentKelas: kelas,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _hapusSiswa(docId, nama),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.purple,
        onPressed: () => _bukaFormSiswaDialog(),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  @override
  void dispose() {
    _namaController.dispose();
    _nisnController.dispose();
    _kelasController.dispose();
    super.dispose();
  }
}