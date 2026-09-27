import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/app_providers.dart';
import '../services/api_service.dart';
import 'financial_profile_screen.dart';

class GoalInputScreen extends ConsumerStatefulWidget {
  const GoalInputScreen({super.key});

  @override
  ConsumerState<GoalInputScreen> createState() => _GoalInputScreenState();
}

class _GoalInputScreenState extends ConsumerState<GoalInputScreen> {
  final TextEditingController _goalController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  DateTime _targetDate = DateTime.now().add(const Duration(days: 365));
  String _category = 'Rumah';
  bool _saving = false;

  Future<void> _submitGoal() async {
    final rawTarget = _priceController.text
        .replaceAll('.', '')
        .replaceAll(',', '')
        .trim();
    final target = double.tryParse(rawTarget);

    if (_goalController.text.trim().isEmpty || target == null || target <= 0) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lengkapi target dan nominal dengan benar'),
        ),
      );
      return;
    }

    final token = ref.read(authProvider).token ?? await ApiService.readToken();
    if ((token ?? '').isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Silakan login ulang sebelum membuat goal.')),
      );
      return;
    }

    final today = DateTime.now();
    final duration =
        ((_targetDate.year - today.year) * 12 + _targetDate.month - today.month)
            .clamp(1, 600);

    setState(() => _saving = true);

    try {
      await ApiService.createGoal(
        name: _goalController.text.trim(),
        targetAmount: target,
        deadline: _targetDate.toIso8601String().substring(0, 10),
      );
      await ref.read(goalsProvider.notifier).loadFromApi();
    } catch (exception) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(exception.toString().replaceFirst('Exception: ', ''))),
      );
      setState(() => _saving = false);
      return;
    }

    if (!mounted) return;

    final currentUser = ref.read(authProvider).name ?? 'Celengance';
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => FinancialProfileScreen(
          name: currentUser,
          goal: '$_category: ${_goalController.text.trim()}',
          price: target.toInt().toString(),
          duration: duration.toString(),
        ),
      ),
    );

    setState(() => _saving = false);
  }

  void _skip() {
    final currentUser = ref.read(authProvider).name ?? 'Celengance';
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => FinancialProfileScreen(
          name: currentUser,
          goal: '',
          price: '0',
          duration: '1',
        ),
      ),
    );
  }

  Future<void> _selectDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _targetDate,
      firstDate: DateTime.now().add(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(primary: Color(0xFF123B27)),
        ),
        child: child!,
      ),
    );
    if (date != null) setState(() => _targetDate = date);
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
                      (ref.read(authProvider).name ?? 'C').isEmpty
                          ? 'C'
                          : (ref.read(authProvider).name ?? 'C')
                              .substring(0, 1)
                              .toUpperCase(),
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
                      'LANGKAH 1 DARI 3',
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
                        value: 1 / 3,
                        minHeight: 5,
                        color: Color(0xFF87B79A),
                        backgroundColor: Color(0xFFDCE4DE),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Yuk, tentukan tujuan\nkeuanganmu',
                      style: TextStyle(
                        fontSize: 24,
                        height: 1.15,
                        color: forest,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 9),
                    const Text(
                      'Pilih satu hal yang ingin kamu capai. AI akan bantu menyusun rencana yang realistis.',
                      style: TextStyle(fontSize: 12, height: 1.5, color: muted),
                    ),
                    const SizedBox(height: 20),
                    Wrap(
                      spacing: 9,
                      runSpacing: 9,
                      children: [
                        _categoryTile('Rumah', Icons.home_outlined, forest),
                        _categoryTile(
                          'Kendaraan',
                          Icons.directions_car_outlined,
                          forest,
                        ),
                        _categoryTile(
                          'Darurat',
                          Icons.health_and_safety_outlined,
                          forest,
                        ),
                        _categoryTile(
                          'Liburan',
                          Icons.flight_takeoff_rounded,
                          forest,
                        ),
                        _categoryTile(
                          'Investasi',
                          Icons.trending_up_rounded,
                          forest,
                        ),
                        _categoryTile('Lainnya', Icons.add_rounded, forest),
                      ],
                    ),
                    const SizedBox(height: 22),
                    const Text(
                      'Nama tujuan',
                      style: TextStyle(
                        fontSize: 12,
                        color: forest,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    _input(_goalController, 'Contoh: Rumah pertama'),
                    const SizedBox(height: 14),
                    const Text(
                      'Nominal target',
                      style: TextStyle(
                        fontSize: 12,
                        color: forest,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    _input(
                      _priceController,
                      'Rp 0',
                      keyboard: TextInputType.number,
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Tanggal target',
                      style: TextStyle(
                        fontSize: 12,
                        color: forest,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    InkWell(
                      onTap: _selectDate,
                      borderRadius: BorderRadius.circular(11),
                      child: Container(
                        height: 48,
                        padding: const EdgeInsets.symmetric(horizontal: 13),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(color: const Color(0xFFD5DED7)),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.calendar_month_outlined,
                              size: 18,
                              color: muted,
                            ),
                            const SizedBox(width: 9),
                            Text(
                              '${_targetDate.day.toString().padLeft(2, '0')}/${_targetDate.month.toString().padLeft(2, '0')}/${_targetDate.year}',
                              style: const TextStyle(
                                fontSize: 13,
                                color: forest,
                              ),
                            ),
                            const Spacer(),
                            const Icon(Icons.expand_more_rounded, color: muted),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        OutlinedButton(
                          onPressed: () => Navigator.maybePop(context),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: forest,
                            side: const BorderSide(color: Color(0xFFB7C8BB)),
                          ),
                          child: const Text('Kembali'),
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: _skip,
                          style: TextButton.styleFrom(foregroundColor: muted),
                          child: const Text('Lewati'),
                        ),
                        const SizedBox(width: 7),
                        FilledButton.icon(
                          onPressed: _saving ? null : _submitGoal,
                          icon: const Icon(
                            Icons.arrow_forward_rounded,
                            size: 17,
                          ),
                          label: Text(_saving ? 'Menyimpan' : 'Lanjut'),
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

  Widget _categoryTile(String label, IconData icon, Color forest) {
    final selected = _category == label;
    return GestureDetector(
      onTap: () => setState(() => _category = label),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: (MediaQuery.sizeOf(context).width - 58) / 3,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFE5F0E7) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? const Color(0xFF87B79A) : const Color(0xFFDCE5DE),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: forest, size: 23),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                color: forest,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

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
