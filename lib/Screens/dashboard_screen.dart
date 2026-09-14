import 'package:flutter/material.dart';

import 'transaction_screen.dart';

String formatRupiah(String angka) {
  int nilai = int.tryParse(angka) ?? 0;

  return nilai.toString().replaceAllMapped(
    RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
    (Match m) => '${m[1]}.',
  );
}

class DashboardScreen extends StatelessWidget {
  final String name;
  final String goal;
  final String price;
  final String duration;
  final String income;
  final String daily;

  const DashboardScreen({
    super.key,
    required this.name,
    required this.goal,
    required this.price,
    required this.duration,
    required this.income,
    required this.daily,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Dashboard")),

      body: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Text(
              'Halo, $name 👋',
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 20),

            const Text(
              "Target Finansial",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),

                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    Text(
                      goal,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 8),

                    const SizedBox(height: 8),

                    Text("Durasi: $duration bulan"),

                    const SizedBox(height: 12),

                    LinearProgressIndicator(value: 0.15),

                    const SizedBox(height: 8),

                    const Text("Progress 15%"),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            const Text(
              "Ringkasan Keuangan",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            Card(
              child: ListTile(
                title: const Text("Pendapatan Bulanan"),

                subtitle: Text("Rp${formatRupiah(income)}"),
              ),
            ),

            Card(
              child: ListTile(
                title: const Text("Pengeluaran Harian"),

                subtitle: Text("Rp${formatRupiah(daily)}"),
              ),
            ),

            const SizedBox(height: 20),

            const Text(
              "AI Financial Insight 🤖",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            Card(
              color: Colors.blue.shade50,

              child: const Padding(
                padding: EdgeInsets.all(16),

                child: Text(
                  "Target Aerox berpotensi terlambat. "
                  "Kurangi pengeluaran hiburan dan "
                  "tambah tabungan agar target tercapai.",
                ),
              ),
            ),
            const SizedBox(height: 20),

            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const TransactionScreen(),
                  ),
                );
              },
              child: const Text("Tambah Transaksi"),
            ),
          ],
        ),
      ),
    );
  }
}
