import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class LihatNilaiPage extends StatefulWidget {
  const LihatNilaiPage({super.key, required String namaSiswa});

  @override
  State<LihatNilaiPage> createState() => _LihatNilaiPageState();
}

class _LihatNilaiPageState extends State<LihatNilaiPage> {
  DateTime? _tanggalTerpilih;

  // =========================
  // PILIH TANGGAL & RESET
  // =========================
  Future<void> _pilihTanggal(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _tanggalTerpilih ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );

    if (picked != null) {
      setState(() {
        _tanggalTerpilih = picked;
      });
    }
  }

  void _resetFilter() {
    setState(() {
      _tanggalTerpilih = null;
    });
  }

  // =========================
  // GET STREAM (DENGAN FILTER)
  // =========================
  Stream<QuerySnapshot> _getNilaiStream() {
    Query query = FirebaseFirestore.instance.collection('nilai_ujian');

    if (_tanggalTerpilih != null) {
      // Membuat batas awal hari (00:00:00) dan akhir hari (23:59:59)
      DateTime startOfDay = DateTime(_tanggalTerpilih!.year, _tanggalTerpilih!.month, _tanggalTerpilih!.day, 0, 0, 0);
      DateTime endOfDay = DateTime(_tanggalTerpilih!.year, _tanggalTerpilih!.month, _tanggalTerpilih!.day, 23, 59, 59);

      query = query
          .where('dikirim_pada', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
          .where('dikirim_pada', isLessThanOrEqualTo: Timestamp.fromDate(endOfDay));
    }

    // Urutkan berdasarkan waktu terbaru (opsional, tapi disarankan)
    // Catatan: Jika menggunakan filter di atas, pastikan sudah membuat indeks di Firestore jika diperlukan
    return query.orderBy('dikirim_pada', descending: true).snapshots();
  }

  // =========================
  // DIALOG PDF
  // =========================
  void _konfirmasiDownloadPdf(List<QueryDocumentSnapshot> docs) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Download PDF"),
          content: Text("Unduh rekap nilai sebanyak ${docs.length} data sekarang?"),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Batal"),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(context);
                final bytes = await _generatePdf(docs);

                await Printing.sharePdf(
                  bytes: bytes,
                  filename: "rekap_${DateTime.now().millisecondsSinceEpoch}.pdf",
                );
              },
              child: const Text("Download"),
            ),
          ],
        );
      },
    );
  }

  // =========================
  // GENERATE PDF (MULTI-PAGE)
  // =========================
  Future<Uint8List> _generatePdf(List<QueryDocumentSnapshot> docs) async {
    final pdf = pw.Document();

    final titleDate = _tanggalTerpilih != null
        ? DateFormat('dd MMM yyyy').format(_tanggalTerpilih!)
        : "Semua Data";

    // Menggunakan MultiPage agar halaman otomatis bertambah jika baris tabel penuh
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(24),
        build: (context) {
          return [
            pw.Center(
              child: pw.Text(
                "REKAP NILAI UJIAN",
                style: pw.TextStyle(
                  fontSize: 18,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),
            pw.Center(child: pw.Text("Filter Tanggal: $titleDate")),
            pw.SizedBox(height: 20),

            pw.Table.fromTextArray(
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              headers: [
                "No",
                "Nama",
                "Token",
                "Benar",
                "Salah",
                "Total",
                "Nilai",
                "Waktu"
              ],
              data: List.generate(docs.length, (i) {
                final data = docs[i].data() as Map<String, dynamic>;

                int benar = data['jumlah_benar'] ?? 0;
                int total = data['total_soal'] ?? 0;
                int salah = total - benar;
                if (salah < 0) salah = 0;

                String waktu = "-";
                final ts = data['dikirim_pada'];
                if (ts is Timestamp) {
                  waktu = DateFormat('HH:mm | dd MMM yyyy').format(ts.toDate());
                }

                return [
                  (i + 1).toString(),
                  data['nama_siswa'] ?? '-',
                  data['token_ujian'] ?? '-',
                  benar.toString(),
                  salah.toString(),
                  total.toString(),
                  ((data['nilai'] ?? 0) as num).toStringAsFixed(0),
                  waktu,
                ];
              }),
            ),
          ];
        },
      ),
    );

    return pdf.save();
  }

  // =========================
  // UI
  // =========================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      appBar: AppBar(
        title: const Text("Rekap Nilai"),
        centerTitle: true,
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _getNilaiStream(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text("Terjadi kesalahan: ${snapshot.error}"));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          List<QueryDocumentSnapshot> docs = snapshot.data!.docs;

          return Column(
            children: [
              // =========================
              // FILTER BAR
              // =========================
              Container(
                margin: const EdgeInsets.all(12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _pilihTanggal(context),
                        icon: const Icon(Icons.date_range),
                        label: Text(
                          _tanggalTerpilih == null
                              ? "Filter Tanggal"
                              : DateFormat('dd MMM yyyy').format(_tanggalTerpilih!),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color.fromARGB(255, 230, 230, 230),
                          foregroundColor: Colors.black87,
                        ),
                      ),
                    ),
                    if (_tanggalTerpilih != null) ...[
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.refresh, color: Colors.orange),
                        onPressed: _resetFilter,
                        tooltip: "Reset Filter",
                      ),
                    ],
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const Icon(Icons.picture_as_pdf, color: Colors.green),
                      onPressed: docs.isEmpty
                          ? null
                          : () => _konfirmasiDownloadPdf(docs),
                    ),
                  ],
                ),
              ),

              // =========================
              // LIST DATA NILAI
              // =========================
              Expanded(
                child: docs.isEmpty
                    ? const Center(child: Text("Tidak ada data nilai."))
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        itemCount: docs.length,
                        itemBuilder: (context, i) {
                          final data = docs[i].data() as Map<String, dynamic>;

                          final nama = data['nama_siswa'] ?? '-';
                          final token = data['token_ujian'] ?? '-';
                          final benar = data['jumlah_benar'] ?? 0;
                          final total = data['total_soal'] ?? 0;

                          int salah = total - benar;
                          if (salah < 0) salah = 0;

                          final nilai = ((data['nilai'] ?? 0) as num).toDouble();

                          String waktu = "-";
                          final ts = data['dikirim_pada'];
                          if (ts is Timestamp) {
                            waktu = DateFormat('dd MMM yyyy • HH:mm').format(ts.toDate());
                          }

                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: nilai >= 70
                                    ? Colors.green.shade100
                                    : Colors.red.shade100,
                                child: Text(
                                  nilai.toStringAsFixed(0),
                                  style: TextStyle(
                                    color: nilai >= 70 ? Colors.green : Colors.red,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              title: Text(
                                nama,
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text("Token: $token"),
                                  const SizedBox(height: 5),
                                  Row(
                                    children: [
                                      _chip("✔ $benar", Colors.green),
                                      const SizedBox(width: 5),
                                      _chip("✖ $salah", Colors.red),
                                      const SizedBox(width: 5),
                                      _chip("Soal: $total", Colors.blue),
                                    ],
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    waktu,
                                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  // =========================
  // CHIP UI
  // =========================
  Widget _chip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }
}