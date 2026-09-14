import 'package:flutter/material.dart';

class GoalInputScreen extends StatefulWidget {
  const GoalInputScreen({super.key});

  @override
  State<GoalInputScreen> createState() => _GoalInputScreenState();
}

class _GoalInputScreenState extends State<GoalInputScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _goalController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _durationController = TextEditingController();

  void _submitGoal() {
    // Sementara cuma print ke console (data dummy)
    // Nanti ini yang bakal dikirim ke backend via API
    print('Nama: ${_nameController.text}');
    print('Tujuan: ${_goalController.text}');
    print('Harga: ${_priceController.text}');
    print('Durasi: ${_durationController.text} bulan');

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Goal berhasil disimpan (dummy)!')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Buat Target Menabung')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Yuk, tentukan target nabung kamu!',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Nama Kamu',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _goalController,
              decoration: const InputDecoration(
                labelText: 'Mau nabung buat apa? (misal: Aerox)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _priceController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Harga target (Rp)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _durationController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Durasi menabung (bulan)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _submitGoal,
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text('Simpan Target'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}