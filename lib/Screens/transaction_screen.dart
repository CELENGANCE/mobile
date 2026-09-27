import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/app_providers.dart';

const _forest = Color(0xFF123B27);
const _muted = Color(0xFF7E8B82);
const _line = Color(0xFFE4EAE5);

class TransactionScreen extends ConsumerStatefulWidget {
  final VoidCallback? onOpenMenu;

  const TransactionScreen({super.key, this.onOpenMenu});

  @override
  ConsumerState<TransactionScreen> createState() => _TransactionScreenState();
}

class _TransactionScreenState extends ConsumerState<TransactionScreen> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();
  final List<String> _categories = [
    'Semua kategori',
    'Makanan',
    'Transportasi',
    'Hiburan',
    'Belanja',
    'Lainnya',
  ];
  final List<String> _transactionTypes = ['Pemasukan', 'Pengeluaran'];
  String _selectedCategory = 'Semua kategori';

  List<TransactionItem> get _filteredTransactions {
    final query = _searchController.text.toLowerCase().trim();
    final transactions = ref.watch(transactionsProvider);
    return transactions
        .where((item) {
          final matchesSearch = '${item.name} ${item.category}'
              .toLowerCase()
              .contains(query);
          final matchesCategory =
              _selectedCategory == 'Semua kategori' ||
              item.category == _selectedCategory;
          return matchesSearch && matchesCategory;
        })
        .toList()
        .reversed
        .toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _nameController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _showAddTransaction() async {
    var category = _categories[1];
    var type = _transactionTypes[1];
    _nameController.clear();
    _amountController.clear();
    final added = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            decoration: const BoxDecoration(
              color: Color(0xFFF8FAF8),
              borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 34,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD4DDD6),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Catat transaksi',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: _forest,
                  ),
                ),
                const SizedBox(height: 15),
                TextField(
                  controller: _nameController,
                  decoration: _fieldDecoration(
                    'Nama transaksi',
                    hint: 'Contoh: Makan siang',
                  ),
                ),
                const SizedBox(height: 11),
                TextField(
                  controller: _amountController,
                  keyboardType: TextInputType.number,
                  decoration: _fieldDecoration('Nominal', hint: 'Rp 0'),
                ),
                const SizedBox(height: 11),
                DropdownButtonFormField<String>(
                  initialValue: type,
                  decoration: _fieldDecoration('Tipe transaksi'),
                  items: _transactionTypes
                      .map((item) => DropdownMenuItem(value: item, child: Text(item)))
                      .toList(),
                  onChanged: (value) => setSheetState(() => type = value ?? type),
                ),
                const SizedBox(height: 11),
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: _fieldDecoration('Kategori'),
                  items: _categories
                      .skip(1)
                      .map(
                        (item) =>
                            DropdownMenuItem(value: item, child: Text(item)),
                      )
                      .toList(),
                  onChanged: (value) =>
                      setSheetState(() => category = value ?? category),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () async {
                    final amount = int.tryParse(
                      _amountController.text
                          .replaceAll('.', '')
                          .replaceAll(',', ''),
                    );
                    if (_nameController.text.trim().isEmpty ||
                        amount == null ||
                        amount <= 0) {
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Isi nama dan nominal transaksi dengan benar.',
                          ),
                        ),
                      );
                      return;
                    }
                    try {
                      await ref.read(transactionsProvider.notifier).addTransaction(
                        name: _nameController.text.trim(),
                        amount: amount,
                        category: category,
                        type: type == 'Pemasukan' ? 'income' : 'expense',
                      );
                      if (!mounted) return;
                      if (context.mounted) Navigator.pop(context, true);
                    } catch (error) {
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            error.toString().replaceFirst('Exception: ', ''),
                          ),
                        ),
                      );
                    }
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: _forest,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text('Simpan transaksi'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (added == true && mounted) setState(() {});
  }

  Future<void> _showEditTransaction(TransactionItem item) async {
    _nameController.text = item.name;
    _amountController.text = item.amount.toString();
    var category = item.category;
    var type = item.type == 'income' ? _transactionTypes[0] : _transactionTypes[1];
    final updated = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            decoration: const BoxDecoration(
              color: Color(0xFFF8FAF8),
              borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 34,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD4DDD6),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Edit transaksi',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: _forest,
                  ),
                ),
                const SizedBox(height: 15),
                TextField(
                  controller: _nameController,
                  decoration: _fieldDecoration('Nama transaksi'),
                ),
                const SizedBox(height: 11),
                TextField(
                  controller: _amountController,
                  keyboardType: TextInputType.number,
                  decoration: _fieldDecoration('Nominal'),
                ),
                const SizedBox(height: 11),
                DropdownButtonFormField<String>(
                  initialValue: type,
                  decoration: _fieldDecoration('Tipe transaksi'),
                  items: _transactionTypes
                      .map((item) => DropdownMenuItem(value: item, child: Text(item)))
                      .toList(),
                  onChanged: (value) => setSheetState(() => type = value ?? type),
                ),
                const SizedBox(height: 11),
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: _fieldDecoration('Kategori'),
                  items: _categories
                      .skip(1)
                      .map((item) => DropdownMenuItem(value: item, child: Text(item)))
                      .toList(),
                  onChanged: (value) => setSheetState(() => category = value ?? category),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () async {
                    final amount = int.tryParse(
                      _amountController.text.replaceAll('.', '').replaceAll(',', ''),
                    );
                    if (_nameController.text.trim().isEmpty || amount == null || amount <= 0) {
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Isi nama dan nominal transaksi dengan benar.')),
                      );
                      return;
                    }
                    try {
                      await ref.read(transactionsProvider.notifier).updateTransaction(
                        id: item.id,
                        name: _nameController.text.trim(),
                        amount: amount,
                        category: category,
                        type: type == 'Pemasukan' ? 'income' : 'expense',
                      );
                      if (!mounted) return;
                      if (context.mounted) Navigator.pop(context, true);
                    } catch (error) {
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(error.toString().replaceFirst('Exception: ', ''))),
                      );
                    }
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: _forest,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text('Simpan perubahan'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (updated == true && mounted) setState(() {});
  }

  Future<void> _deleteTransaction(int id) async {
    try {
      await ref.read(transactionsProvider.notifier).deleteTransaction(id: id);
      if (mounted) setState(() {});
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  Widget _transactionTile(TransactionItem item) {
    final category = item.category;
    final isIncome = item.type == 'income';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: _line),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: _categoryColor(category).withValues(alpha: .14),
              shape: BoxShape.circle,
            ),
            child: Icon(
              _categoryIcon(category),
              color: _categoryColor(category),
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF26372D),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  category,
                  style: const TextStyle(fontSize: 10, color: _muted),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                isIncome ? 'Pemasukan' : 'Pengeluaran',
                style: TextStyle(
                  fontSize: 9,
                  color: isIncome ? const Color(0xFF1E7A48) : const Color(0xFFC65C70),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${isIncome ? '+' : '-'} Rp${_formatRupiah(item.amount)}',
                style: const TextStyle(
                  fontSize: 11,
                  color: Color(0xFF26372D),
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GestureDetector(
                    onTap: () => _showEditTransaction(item),
                    child: const Icon(Icons.edit_outlined, size: 16, color: _forest),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => _deleteTransaction(item.id),
                    child: const Icon(Icons.delete_outline_rounded, size: 16, color: Color(0xFFC65C70)),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F4),
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Buka menu',
          onPressed: widget.onOpenMenu,
          icon: const Icon(Icons.menu_rounded, color: _forest),
        ),
        title: const Text(
          'Transaksi',
          style: TextStyle(color: _forest, fontWeight: FontWeight.w800),
        ),
        backgroundColor: const Color(0xFFF4F7F4),
        surfaceTintColor: Colors.transparent,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
        children: [
          const Text(
            'Catat dan pantau aktivitas keuanganmu.',
            style: TextStyle(fontSize: 12, color: _muted),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFE7F0E9),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Pemasukan',
                        style: TextStyle(fontSize: 11, color: _muted),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Rp${_formatRupiah(ref.read(transactionsProvider.notifier).getTotalIncome())}',
                        style: const TextStyle(
                          fontSize: 15,
                          color: Color(0xFF1E7A48),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Pengeluaran',
                        style: TextStyle(fontSize: 11, color: _muted),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Rp${_formatRupiah(ref.read(transactionsProvider.notifier).getTotalExpense())}',
                        style: const TextStyle(
                          fontSize: 15,
                          color: Color(0xFFC65C70),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: _fieldDecoration(
                    'Cari transaksi',
                    hint: 'Nama atau kategori',
                    icon: Icons.search_rounded,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                onPressed: _showAddTransaction,
                tooltip: 'Tambah transaksi',
                icon: const Icon(Icons.add_rounded),
                style: IconButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: _forest,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: _selectedCategory,
            decoration: _fieldDecoration('Kategori'),
            items: _categories
                .map((item) => DropdownMenuItem(value: item, child: Text(item)))
                .toList(),
            onChanged: (value) =>
                setState(() => _selectedCategory = value ?? _selectedCategory),
          ),
          const SizedBox(height: 21),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Transaksi terbaru',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: _forest,
                  ),
                ),
              ),
              Text(
                '${_filteredTransactions.length} item',
                style: const TextStyle(fontSize: 11, color: _muted),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (_filteredTransactions.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 22),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: _line),
              ),
              child: Column(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: const BoxDecoration(
                      color: Color(0xFFEAF2EC),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.receipt_long_outlined,
                      color: _forest,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Belum ada transaksi',
                    style: TextStyle(
                      color: _forest,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 5),
                  const Text(
                    'Tambahkan pengeluaran pertamamu untuk mulai memantau kebiasaan.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11, height: 1.45, color: _muted),
                  ),
                ],
              ),
            )
          else
            ..._filteredTransactions.map((item) => _transactionTile(item)),
        ],
      ),
    );
  }
}

InputDecoration _fieldDecoration(
  String label, {
  String? hint,
  IconData? icon,
}) => InputDecoration(
  labelText: label,
  hintText: hint,
  prefixIcon: icon == null ? null : Icon(icon, color: _muted, size: 19),
  labelStyle: const TextStyle(fontSize: 12, color: _muted),
  hintStyle: const TextStyle(fontSize: 12, color: _muted),
  filled: true,
  fillColor: Colors.white,
  contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
  border: OutlineInputBorder(
    borderRadius: BorderRadius.circular(11),
    borderSide: const BorderSide(color: _line),
  ),
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(11),
    borderSide: const BorderSide(color: _line),
  ),
  focusedBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(11),
    borderSide: const BorderSide(color: Color(0xFF87B79A)),
  ),
);

String _formatRupiah(int amount) => amount.toString().replaceAllMapped(
  RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
  (match) => '${match[1]}.',
);

Color _categoryColor(String category) => switch (category) {
  'Makanan' => const Color(0xFFE984A0),
  'Transportasi' => const Color(0xFFE78E74),
  'Hiburan' => const Color(0xFF8972C8),
  'Belanja' => const Color(0xFFE9A466),
  _ => const Color(0xFF719981),
};

IconData _categoryIcon(String category) => switch (category) {
  'Makanan' => Icons.restaurant_rounded,
  'Transportasi' => Icons.directions_car_rounded,
  'Hiburan' => Icons.movie_outlined,
  'Belanja' => Icons.shopping_bag_outlined,
  _ => Icons.receipt_long_outlined,
};
