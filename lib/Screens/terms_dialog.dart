import 'package:flutter/material.dart';

const celenganceTerms = '''Syarat dan Ketentuan Celengance

1. Ruang Lingkup Layanan
Celengance adalah aplikasi pengelolaan keuangan pribadi untuk membantu mencatat pemasukan dan pengeluaran, memindai struk belanja dengan OCR, mengelola target tabungan, serta menampilkan analisis kesehatan keuangan dan perencanaan berbantuan AI.

2. Akun dan Tanggung Jawab Pengguna
Pengguna wajib mendaftar dengan informasi yang benar dan menjaga kerahasiaan kata sandi. Pengguna bertanggung jawab atas ketepatan data transaksi, pemasukan, pengeluaran, dan target tabungan yang dimasukkan karena data tersebut memengaruhi skor kesehatan keuangan dan analisis AI.

3. Analisis Keuangan dan Rekomendasi AI
Fitur AI Insight, Skor Kesehatan Keuangan, pengaturan target keuangan, dan asisten konsultasi AI memberikan panduan pengelolaan arus kas, evaluasi pengeluaran, serta rekomendasi strategi keuangan dan investasi berdasarkan profil dan tujuan pengguna. Hasil AI bersifat informasi dan pertimbangan, bukan jaminan hasil. Keputusan transaksi atau investasi sepenuhnya menjadi tanggung jawab dan pilihan pengguna.

4. Privasi dan Perlindungan Data
Data identitas akun (nama dan email), catatan transaksi, gambar struk, dan profil kebiasaan keuangan dikumpulkan dan diproses oleh sistem serta mesin AI untuk menjalankan fitur aplikasi dan menghasilkan rekomendasi yang dipersonalisasi. Data keuangan pengguna dilindungi dengan standar enkripsi, tidak pernah dijual, dan tidak dibagikan kepada pihak ketiga selain untuk pemrosesan teknis yang diperlukan. Pengguna berhak mengakses, memperbarui, mengekspor, atau menghapus secara permanen seluruh catatan transaksi dan data akun melalui menu pengaturan profil.

5. Penggunaan yang Dilarang
Pengguna dilarang memakai aplikasi untuk kegiatan yang melanggar hukum, mengunggah gambar atau teks yang melanggar hukum atau membahayakan melalui fitur OCR atau chatbot AI, serta mencoba meretas, mengambil data secara otomatis, atau merekayasa balik sistem Celengance.

6. Perubahan Layanan dan Ketentuan
Celengance dapat memperbarui fitur dan ketentuan ini untuk meningkatkan layanan dan keamanan. Perubahan penting akan disampaikan melalui pemberitahuan di dalam aplikasi.

Dengan membuat akun, pengguna menyatakan telah membaca dan menyetujui Syarat dan Ketentuan serta Kebijakan Privasi Celengance.''';

Future<void> showCelenganceTerms(BuildContext context) async {
  await showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Syarat, Ketentuan & Privasi'),
      content: const SingleChildScrollView(
        child: Text(celenganceTerms, style: TextStyle(height: 1.45)),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Tutup'),
        ),
      ],
    ),
  );
}
