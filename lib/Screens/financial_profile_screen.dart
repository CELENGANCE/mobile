import 'package:flutter/material.dart';

import 'dashboard_screen.dart';
import '../services/api_service.dart';

class FinancialProfileScreen extends StatefulWidget {
  final String name;
  final String goal;
  final String price;
  final String duration;

  const FinancialProfileScreen({
    super.key,
    required this.name,
    required this.goal,
    required this.price,
    required this.duration,
  });

  @override
  State<FinancialProfileScreen> createState() => _FinancialProfileScreenState();
}

class _FinancialProfileScreenState extends State<FinancialProfileScreen> {
  final TextEditingController incomeController = TextEditingController();
  final TextEditingController dailyController = TextEditingController();
  final TextEditingController biggestController = TextEditingController();
  final TextEditingController habitController = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    incomeController.dispose();
    dailyController.dispose();
    biggestController.dispose();
    habitController.dispose();
    super.dispose();
  }

  Future<void> submitProfile() async {
    setState(() => _saving = true);
    try {
      await ApiService.saveOnboarding(
        income: double.tryParse(incomeController.text) ?? 0,
        dailyExpense: double.tryParse(dailyController.text) ?? 0,
        biggestExpense: biggestController.text,
        habit: habitController.text,
      );
    } catch (exception) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(exception.toString())),
        );
        setState(() => _saving = false);
      }
      return;
    }

    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DashboardScreen(
          name: widget.name,
          goal: widget.goal,
          price: widget.price,
          duration: widget.duration,
          income: incomeController.text,
          daily: dailyController.text,
        ),
      ),
    );
    setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    const forest = Color(0xFF123B27);
    const muted = Color(0xFF75847A);
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F4),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              child: Row(
                children: [
                  const Icon(Icons.menu_rounded, color: forest, size: 22),
                  const SizedBox(width: 12),
                  const Icon(Icons.savings_rounded, color: forest, size: 20),
                  const SizedBox(width: 6),
                  const Expanded(
                    child: Text(
                      'Celengance',
                      style: TextStyle(
                        color: forest,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  CircleAvatar(
                    radius: 15,
                    backgroundColor: const Color(0xFFDDE8DF),
                    child: Text(
                      widget.name.isEmpty ? 'C' : widget.name[0].toUpperCase(),
                      style: const TextStyle(
                        fontSize: 10,
                        color: forest,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'LANGKAH 2 DARI 3',
                      style: TextStyle(
                        fontSize: 10,
                        color: muted,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 9),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(5),
                      child: const LinearProgressIndicator(
                        value: 2 / 3,
                        minHeight: 5,
                        color: Color(0xFF87B79A),
                        backgroundColor: Color(0xFFDCE4DE),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Kenali kondisi\nkeuanganmu',
                      style: TextStyle(
                        fontSize: 24,
                        height: 1.15,
                        color: forest,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 9),
                    const Text(
                      'Ceritakan kebiasaan dan pengeluaranmu agar rekomendasi yang kami berikan terasa lebih pas.',
                      style: TextStyle(fontSize: 12, height: 1.5, color: muted),
                    ),
                    const SizedBox(height: 22),
                    _fieldLabel('Pendapatan per bulan', forest),
                    const SizedBox(height: 6),
                    _input(
                      incomeController,
                      'Contoh: Rp 5.000.000',
                      keyboard: TextInputType.number,
                    ),
                    const SizedBox(height: 14),
                    _fieldLabel('Pengeluaran harian', forest),
                    const SizedBox(height: 6),
                    _input(
                      dailyController,
                      'Contoh: Rp 75.000',
                      keyboard: TextInputType.number,
                    ),
                    const SizedBox(height: 14),
                    _fieldLabel('Pengeluaran terbesar', forest),
                    const SizedBox(height: 6),
                    _input(biggestController, 'Contoh: Makan dan transportasi'),
                    const SizedBox(height: 14),
                    _fieldLabel('Kebiasaan konsumsi', forest),
                    const SizedBox(height: 6),
                    _input(habitController, 'Contoh: Sering pesan makanan'),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        OutlinedButton.icon(
                          onPressed: () => Navigator.maybePop(context),
                          icon: const Icon(Icons.arrow_back_rounded, size: 17),
                          label: const Text('Kembali'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: forest,
                            side: const BorderSide(color: Color(0xFFB7C8BB)),
                          ),
                        ),
                        const Spacer(),
                        FilledButton.icon(
                          onPressed: _saving ? null : submitProfile,
                          icon: _saving
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 17,
                                ),
                          label: Text(_saving ? 'Menyimpan' : 'Lanjut Analisis'),
                          style: FilledButton.styleFrom(
                            backgroundColor: forest,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fieldLabel(String label, Color forest) => Text(
    label,
    style: TextStyle(
      fontSize: 12,
      color: forest,
      fontWeight: FontWeight.w700,
    ),
  );

  Widget _input(
    TextEditingController controller,
    String hint, {
    TextInputType keyboard = TextInputType.text,
  }) => SizedBox(
    height: 48,
    child: TextField(
      controller: controller,
      keyboardType: keyboard,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF9AA69D)),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: const BorderSide(color: Color(0xFFD5DED7)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: const BorderSide(color: Color(0xFFD5DED7)),
        ),
      ),
    ),
  );
}
