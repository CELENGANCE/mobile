import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/transaction_provider.dart';

class TransactionScreen extends StatefulWidget {
  const TransactionScreen({super.key});

  @override
  State<TransactionScreen> createState() => _TransactionScreenState();
}

class _TransactionScreenState extends State<TransactionScreen> {
  final TextEditingController nameController = TextEditingController();

  final TextEditingController amountController = TextEditingController();

  String selectedCategory = "Makanan";

  final List<String> categories = [
    "Makanan",

    "Transportasi",

    "Hiburan",

    "Belanja",

    "Lainnya",
  ];

  void saveTransaction() {
    if (nameController.text.isEmpty || amountController.text.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Isi data transaksi dulu")));

      return;
    }

    context.read<TransactionProvider>().addTransaction(
      name: nameController.text,

      amount: int.parse(amountController.text),

      category: selectedCategory,
    );

    nameController.clear();

    amountController.clear();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Transaksi berhasil disimpan")),
    );
  }

  @override
  Widget build(BuildContext context) {
    final transactionProvider = context.watch<TransactionProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text("Tambah Transaksi")),

      body: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,

          children: [
            const Text(
              "Catat pengeluaran kamu",

              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 20),

            TextField(
              controller: nameController,

              decoration: const InputDecoration(
                labelText: "Nama transaksi",

                hintText: "Contoh: Makan siang",

                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 15),

            TextField(
              controller: amountController,

              keyboardType: TextInputType.number,

              decoration: const InputDecoration(
                labelText: "Nominal",

                hintText: "Contoh: 25000",

                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 15),

            DropdownButtonFormField<String>(
              value: selectedCategory,

              decoration: const InputDecoration(
                labelText: "Kategori",

                border: OutlineInputBorder(),
              ),

              items: categories.map((category) {
                return DropdownMenuItem(value: category, child: Text(category));
              }).toList(),

              onChanged: (value) {
                setState(() {
                  selectedCategory = value!;
                });
              },
            ),

            const SizedBox(height: 25),

            ElevatedButton(
              onPressed: saveTransaction,

              child: const Text("Simpan Transaksi"),
            ),

            const SizedBox(height: 20),

            const Text(
              "Riwayat Transaksi",

              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            Expanded(
              child: ListView.builder(
                itemCount: transactionProvider.transactions.length,

                itemBuilder: (context, index) {
                  final item = transactionProvider.transactions[index];

                  return Card(
                    child: ListTile(
                      title: Text(item.name),

                      subtitle: Text("${item.category} - Rp${item.amount}"),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
