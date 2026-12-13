import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../providers/app_providers.dart';
import '../services/api_service.dart';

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
    'All Categories',
    'Food',
    'Transportation',
    'Entertainment',
    'Shopping',
    'Bills',
    'Salary',
    'Other',
  ];
  final List<String> _transactionTypes = ['Income', 'Expenses'];
  String _selectedCategory = 'All Categories';

  List<TransactionItem> get _filteredTransactions {
    final query = _searchController.text.toLowerCase().trim();
    final transactions = ref.watch(transactionsProvider);
    return transactions
        .where((item) {
          final matchesSearch = '${item.name} ${item.category}'
              .toLowerCase()
              .contains(query);
          final matchesCategory =
              _selectedCategory == 'All Categories' ||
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

  Future<void> _scanReceipt(
    StateSetter setSheetState, {
    required void Function(String) onTypeChanged,
    required void Function(String) onCategoryChanged,
  }) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_rounded),
              title: const Text('Scan with camera'),
              onTap: () =>
                  Navigator.pop(sheetContext, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded),
              title: const Text('Choose from gallery'),
              onTap: () =>
                  Navigator.pop(sheetContext, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;

    final image = await ImagePicker().pickImage(
      source: source,
      imageQuality: 82,
      maxWidth: 1600,
    );
    if (image == null) return;

    try {
      final bytes = await image.readAsBytes();
      final result = await ApiService.extractReceipt(
        imageBase64: base64Encode(bytes),
        mimeType: image.mimeType ?? 'image/jpeg',
      );
      debugPrint("OCR RESULT => $result");
      final name = result['name']?.toString().trim() ?? '';
      final amount = num.tryParse(result['amount']?.toString() ?? '')?.round();
      final ocrCategory = result['category']?.toString().trim() ?? '';
      final ocrType = result['suggested_type']?.toString().trim();

      String? matchedCategory;
      if (ocrCategory.isNotEmpty) {
        matchedCategory = _categories.skip(1).cast<String?>().firstWhere(
              (item) =>
                  item?.toLowerCase() == ocrCategory.toLowerCase(),
              orElse: () => null,
            );

        if (matchedCategory == null) {
          switch (ocrCategory.toLowerCase()) {
            case 'transportasi':
            case 'transportation':
              matchedCategory = 'Transportation';
              break;
            case 'hiburan':
            case 'entertainment':
              matchedCategory = 'Entertainment';
              break;
            case 'belanja':
            case 'shopping':
              matchedCategory = 'Shopping';
              break;
            case 'makanan':
            case 'food':
              matchedCategory = 'Food';
              break;
            case 'bills':
            case 'bill':
            case 'salary':
              matchedCategory =
                  ocrCategory.toLowerCase() == 'salary' ? 'Salary' : 'Bills';
              break;
          }
        }
      }

      setSheetState(() {
        if (name.isNotEmpty) _nameController.text = name;
        if (amount != null && amount > 0) {
          _amountController.text = amount.toString();
        }
        if (ocrType == 'income') {
          onTypeChanged('Income');
        } else if (ocrType == 'expense') {
          onTypeChanged('Expenses');
        }
        if (matchedCategory != null) {
          onCategoryChanged(matchedCategory);
        }
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Receipt read: ${name.isEmpty ? 'transaction found' : name}. '
            'Please confirm the type and category.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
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
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F2EC),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.add_card_rounded,
                        color: _forest,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Record a new transaction',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: _forest,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'Add your income or expenses to keep track of your finances',
                            style: TextStyle(fontSize: 10.5, color: _muted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                OutlinedButton.icon(
                  onPressed: () => _scanReceipt(
                    setSheetState,
                    onTypeChanged: (value) {
                      type = value;
                    },
                    onCategoryChanged: (value) {
                      category = value;
                    },
                  ),
                  icon: const Icon(Icons.document_scanner_rounded),
                  label: const Text('Scan receipt with AI'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _forest,
                    minimumSize: const Size(double.infinity, 48),
                    side: const BorderSide(color: _line),
                  ),
                ),
                const SizedBox(height: 11),
                TextField(
                  controller: _nameController,
                  decoration: _fieldDecoration(
                    'Transaction Name',
                    hint: 'Example: Lunch',
                    icon: Icons.edit_note_rounded,
                  ),
                ),
                const SizedBox(height: 11),
                TextField(
                  controller: _amountController,
                  keyboardType: TextInputType.number,
                  decoration: _fieldDecoration(
                    'Amount',
                    hint: 'Rp 0',
                    icon: Icons.payments_outlined,
                  ),
                ),
                const SizedBox(height: 11),
                DropdownButtonFormField<String>(
                  key: ValueKey(type),
                  initialValue: type,
                  decoration: _fieldDecoration(
                    'Transaction Type',
                    icon: Icons.swap_vert_rounded,
                  ),
                  items: _transactionTypes
                      .map(
                        (item) =>
                            DropdownMenuItem(value: item, child: Text(item)),
                      )
                      .toList(),
                  onChanged: (value) =>
                      setSheetState(() => type = value ?? type),
                ),
                const SizedBox(height: 11),
                DropdownButtonFormField<String>(
                  key: ValueKey(category),
                  initialValue: category,
                  decoration: _fieldDecoration(
                    'Category',
                    icon: Icons.category_outlined,
                  ),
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
                            'Please fill in the transaction name and amount correctly.',
                          ),
                        ),
                      );
                      return;
                    }
                    try {
                      await ref
                          .read(transactionsProvider.notifier)
                          .addTransaction(
                            name: _nameController.text.trim(),
                            amount: amount,
                            category: category,
                            type: type == 'Income' ? 'income' : 'expense',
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
                    foregroundColor: Colors.white,
                    elevation: 0,
                    minimumSize: const Size(double.infinity, 48),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.check_rounded, size: 18),
                      SizedBox(width: 8),
                      Text(
                        'Save Transaction',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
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
    var type = item.type == 'income'
        ? _transactionTypes[0]
        : _transactionTypes[1];
    final updated = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 26),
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
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFEEF2),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.edit_outlined,
                        color: Color(0xFFC65C70),
                        size: 21,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Edit Transaction',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: _forest,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'Update your transaction details',
                            style: TextStyle(fontSize: 10.5, color: _muted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 15),
                TextField(
                  controller: _nameController,
                  decoration: _fieldDecoration(
                    'Transaction Name',
                    icon: Icons.edit_note_rounded,
                  ),
                ),
                const SizedBox(height: 11),
                TextField(
                  controller: _amountController,
                  keyboardType: TextInputType.number,
                  decoration: _fieldDecoration(
                    'Amount',
                    icon: Icons.payments_outlined,
                  ),
                ),
                const SizedBox(height: 11),
                DropdownButtonFormField<String>(
                  key: ValueKey(type),
                  initialValue: type,
                  decoration: _fieldDecoration(
                    'Transaction Type',
                    icon: Icons.swap_vert_rounded,
                  ),
                  items: _transactionTypes
                      .map(
                        (item) =>
                            DropdownMenuItem(value: item, child: Text(item)),
                      )
                      .toList(),
                  onChanged: (value) =>
                      setSheetState(() => type = value ?? type),
                ),
                const SizedBox(height: 11),
                DropdownButtonFormField<String>(
                  key: ValueKey(category),
                  initialValue: category,
                  decoration: _fieldDecoration(
                    'Category',
                    icon: Icons.category_outlined,
                  ),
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
                            'Please fill in the transaction name and amount correctly',
                          ),
                        ),
                      );
                      return;
                    }
                    try {
                      await ref
                          .read(transactionsProvider.notifier)
                          .updateTransaction(
                            id: item.id,
                            name: _nameController.text.trim(),
                            amount: amount,
                            category: category,
                            type: type == 'Income' ? 'income' : 'expense',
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
                    foregroundColor: Colors.white,
                    elevation: 0,
                    minimumSize: const Size(double.infinity, 48),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.check_rounded, size: 18),
                      SizedBox(width: 8),
                      Text(
                        'Save Changes',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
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
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titlePadding: const EdgeInsets.fromLTRB(22, 22, 22, 8),
        contentPadding: const EdgeInsets.fromLTRB(22, 0, 22, 20),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        title: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFFFFEEF2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.delete_outline_rounded,
                color: Color(0xFFC65C70),
                size: 21,
              ),
            ),
            const SizedBox(width: 11),
            const Expanded(
              child: Text(
                'Delete Transaction?',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF26372D),
                ),
              ),
            ),
          ],
        ),
        content: const Text(
          'This transaction will be permanently removed from your records.',
          style: TextStyle(fontSize: 11, height: 1.5, color: _muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            style: TextButton.styleFrom(
              foregroundColor: _muted,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            ),
            child: const Text(
              'Cancel',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFC65C70),
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
              ),
            ),
            child: const Text(
              'Delete',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await ref.read(transactionsProvider.notifier).deleteTransaction(id: id);

      if (mounted) setState(() {});
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  Widget _transactionTile(TransactionItem item) {
    final category = item.category;
    final isIncome = item.type == 'income';

    final categoryColor = _categoryColor(category);
    final categoryIcon = _categoryIcon(category);

    final amountColor = isIncome
        ? const Color(0xFF2F8A5B)
        : const Color(0xFFC65C70);

    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A073B20),
            blurRadius: 14,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: categoryColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(categoryIcon, color: categoryColor, size: 19),
          ),

          const SizedBox(width: 11),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF26372D),
                  ),
                ),

                const SizedBox(height: 4),

                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: categoryColor.withValues(alpha: 0.09),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        category,
                        style: TextStyle(
                          fontSize: 7,
                          color: categoryColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                isIncome ? 'Income' : 'Expense',
                style: TextStyle(
                  fontSize: 7,
                  color: amountColor,
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 3),

              Text(
                '${isIncome ? '+' : '-'} Rp${_formatRupiah(item.amount)}',
                maxLines: 1,
                style: TextStyle(
                  fontSize: 11,
                  color: amountColor,
                  fontWeight: FontWeight.w800,
                ),
              ),

              const SizedBox(height: 6),

              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _showEditTransaction(item),
                    child: Container(
                      width: 27,
                      height: 27,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F2EC),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.edit_outlined,
                        size: 13,
                        color: _forest,
                      ),
                    ),
                  ),

                  const SizedBox(width: 5),

                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _deleteTransaction(item.id),
                    child: Container(
                      width: 27,
                      height: 27,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFEEF2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.delete_outline_rounded,
                        size: 13,
                        color: Color(0xFFC65C70),
                      ),
                    ),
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
        automaticallyImplyLeading: false,
        backgroundColor: const Color(0xFFE8EFEB),
        surfaceTintColor: const Color(0xFFE8EFEB),
        elevation: 0,

        leading: Padding(
          padding: const EdgeInsets.only(left: 14),
          child: Center(
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(13),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0A073B20),
                    blurRadius: 10,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: IconButton(
                tooltip: 'Buka menu',
                padding: EdgeInsets.zero,
                onPressed: widget.onOpenMenu,
                icon: const Icon(Icons.menu_rounded, color: _forest, size: 19),
              ),
            ),
          ),
        ),

        title: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Transactions',
              style: TextStyle(
                color: _forest,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
            SizedBox(height: 1),
            Text(
              'TRACK YOUR MONEY',
              style: TextStyle(
                color: Color(0xFF8A958E),
                fontSize: 5.5,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.8,
              ),
            ),
          ],
        ),

        centerTitle: true,

        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(13),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0A073B20),
                    blurRadius: 10,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: const Icon(
                Icons.receipt_long_outlined,
                color: Color(0xFF738078),
                size: 18,
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
        children: [
          const Text(
            'Track and manage your finances',
            style: TextStyle(fontSize: 12, color: _muted),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0D073B20),
                  blurRadius: 16,
                  offset: Offset(0, 5),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F2EC),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 26,
                              height: 26,
                              decoration: BoxDecoration(
                                color: const Color(0xFFD9F3DF),
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: const Icon(
                                Icons.arrow_downward_rounded,
                                color: Color(0xFF3D8A5B),
                                size: 14,
                              ),
                            ),
                            const SizedBox(width: 7),
                            const Text(
                              'Income',
                              style: TextStyle(
                                fontSize: 9,
                                color: _muted,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 9),

                        Text(
                          'Rp${_formatRupiah(ref.read(transactionsProvider.notifier).getTotalIncome())}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF1E7A48),
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(width: 9),

                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFEEF2),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 26,
                              height: 26,
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFDDE5),
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: const Icon(
                                Icons.arrow_upward_rounded,
                                color: Color(0xFFF75D80),
                                size: 14,
                              ),
                            ),
                            const SizedBox(width: 7),
                            const Text(
                              'Expenses',
                              style: TextStyle(
                                fontSize: 9,
                                color: _muted,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 9),

                        Text(
                          'Rp${_formatRupiah(ref.read(transactionsProvider.notifier).getTotalExpense())}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFFC65C70),
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x08073B20),
                        blurRadius: 12,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (_) => setState(() {}),
                    decoration:
                        _fieldDecoration(
                          'Search transactions',
                          hint: 'Name or category',
                          icon: Icons.search_rounded,
                        ).copyWith(
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          filled: true,
                          fillColor: Colors.transparent,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 14,
                          ),
                        ),
                  ),
                ),
              ),

              const SizedBox(width: 9),

              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: _forest,
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x18073B20),
                      blurRadius: 12,
                      offset: Offset(0, 5),
                    ),
                  ],
                ),
                child: IconButton(
                  onPressed: _showAddTransaction,
                  tooltip: 'Add Transaction',
                  padding: EdgeInsets.zero,
                  icon: const Icon(
                    Icons.add_rounded,
                    color: Colors.white,
                    size: 23,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x08073B20),
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: DropdownButtonFormField<String>(
              initialValue: _selectedCategory,
              decoration: _fieldDecoration('Category').copyWith(
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: true,
                fillColor: Colors.transparent,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 14,
                ),
              ),
              items: _categories
                  .map(
                    (item) => DropdownMenuItem(
                      value: item,
                      child: Text(
                        item,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF526259),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (value) => setState(
                () => _selectedCategory = value ?? _selectedCategory,
              ),
            ),
          ),
          const SizedBox(height: 21),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Recent Transactions',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: _forest,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Your recent financial activity',
                      style: TextStyle(
                        fontSize: 8.5,
                        color: Color(0xFF8A958E),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),

              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(9),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x08073B20),
                      blurRadius: 8,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Text(
                  '${_filteredTransactions.length} items',
                  style: const TextStyle(
                    fontSize: 8,
                    color: _muted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (_filteredTransactions.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(22, 28, 22, 24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(19),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x08073B20),
                    blurRadius: 16,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F2EC),
                      borderRadius: BorderRadius.circular(21),
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        const Icon(
                          Icons.receipt_long_outlined,
                          size: 24,
                          color: _forest,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 15),

                  const Text(
                    'No transactions yet',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF26372D),
                    ),
                  ),

                  const SizedBox(height: 7),

                  const Text(
                    'Record your income or expenses to start tracking your financial status',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10.5,
                      height: 1.5,
                      color: _muted,
                    ),
                  ),

                  const SizedBox(height: 18),

                  SizedBox(
                    width: double.infinity,
                    height: 43,
                    child: FilledButton.icon(
                      onPressed: _showAddTransaction,
                      style: FilledButton.styleFrom(
                        backgroundColor: _forest,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                      ),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text(
                        'Add Transaction',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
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
