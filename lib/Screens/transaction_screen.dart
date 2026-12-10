import 'dart:convert';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

import '../providers/app_providers.dart';
import '../services/api_service.dart';
import '../services/notification_service.dart';
import '../widgets/celengance_header.dart';

const _forest = Color(0xFF123B27);
const _muted = Color(0xFF7E8B82);
const _line = Color(0xFFE4EAE5);

class TransactionScreen extends ConsumerStatefulWidget {
  final String name;

  const TransactionScreen({super.key, this.name = ''});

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
    'Transport',
    'Bills',
    'Shopping',
    'Health',
    'Entertainment',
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

  Future<void> _refreshTransactions() async {
    try {
      await ref.read(transactionsProvider.notifier).loadFromApi();
    } catch (exception) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(exception.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _nameController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _extractReceiptWithAI(
    XFile image, {
    required BuildContext sheetContext,
    void Function(String)? updateCategory,
  }) async {
    final bytes = await image.readAsBytes();

    final result = await ApiService.extractReceipt(
      imageBase64: base64Encode(bytes),
      mimeType: image.mimeType ?? 'image/jpeg',
    );

    if (!mounted || !sheetContext.mounted) return;

    final name = result['name']?.toString().trim() ?? '';
    final amount = num.tryParse(result['amount']?.toString() ?? '')?.round();

    final category = result['category']?.toString();

    if (name.isNotEmpty) {
      _nameController.text = name;
    }

    if (amount != null && amount > 0) {
      _amountController.text = amount.toString();
    }

    if (category != null && _categories.skip(1).contains(category)) {
      updateCategory?.call(category);
    }

    ScaffoldMessenger.of(sheetContext).showSnackBar(
      const SnackBar(
        content: Text(
          'Receipt processed. Please review the transaction details.',
        ),
      ),
    );
  }

  Future<void> _pickReceipt(
    ImageSource source, {
    required BuildContext sheetContext,
    required void Function(String) updateCategory,
    required void Function(bool) updateLoading,
    required void Function(Uint8List) updatePreview,
  }) async {
    updateLoading(true);
    try {
      final image = await ImagePicker().pickImage(
        source: source,
        imageQuality: 85,
      );
      if (image == null) return;

      if (kIsWeb) {
        final previewBytes = await image.readAsBytes();

        if (!sheetContext.mounted) return;

        updatePreview(previewBytes);

        await _extractReceiptWithAI(
          image,
          sheetContext: sheetContext,
          updateCategory: updateCategory,
        );

        return;
      }

      final textRecognizer = TextRecognizer(
        script: TextRecognitionScript.latin,
      );
      late final String receiptText;
      try {
        final recognizedText = await textRecognizer.processImage(
          InputImage.fromFilePath(image.path),
        );
        receiptText = recognizedText.text.trim();
      } finally {
        await textRecognizer.close();
      }
      if (receiptText.length < 5 || receiptText.length > 12000) {
        throw Exception(
          receiptText.length < 5
              ? 'No readable text was found. Try taking a clearer photo.'
              : 'This receipt contains too much text to scan.',
        );
      }

      final extracted = await ApiService.extractReceiptTransaction(
        text: receiptText,
      );
      if (!sheetContext.mounted) return;
      _nameController.text = extracted['name'] as String;
      _amountController.text = (extracted['amount'] as num).round().toString();
      final suggestedCategory = extracted['category'] as String?;
      final hasSuggestedCategory = _categories
          .skip(1)
          .contains(suggestedCategory);
      if (hasSuggestedCategory) updateCategory(suggestedCategory!);
      ScaffoldMessenger.of(sheetContext).showSnackBar(
        SnackBar(
          content: Text(
            hasSuggestedCategory
                ? 'Receipt details filled. Review the amount and category before saving.'
                : 'Name and amount filled. Please choose a category before saving.',
          ),
        ),
      );
    } catch (error) {
      if (!sheetContext.mounted) return;
      ScaffoldMessenger.of(sheetContext).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (sheetContext.mounted) updateLoading(false);
    }
  }

  Future<void> _captureWebReceipt({
    required BuildContext sheetContext,
    required void Function(bool) updateLoading,
    required void Function(Uint8List) updatePreview,
    required void Function(String) updateCategory,
  }) async {
    CameraController? controller;
    updateLoading(true);
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        throw Exception('No camera is available in this browser.');
      }

      final cameraController = CameraController(
        cameras.first,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      controller = cameraController;
      await cameraController.initialize();
      if (!sheetContext.mounted) return;

      final capturedImage = await showDialog<XFile>(
        context: sheetContext,
        builder: (cameraContext) => AlertDialog(
          title: const Text('Ambil foto struk'),
          content: SizedBox(
            width: 560,
            child: AspectRatio(
              aspectRatio: cameraController.value.aspectRatio,
              child: CameraPreview(cameraController),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(cameraContext),
              child: const Text('Batal'),
            ),
            FilledButton.icon(
              onPressed: () async {
                try {
                  final image = await cameraController.takePicture();
                  if (cameraContext.mounted) {
                    Navigator.pop(cameraContext, image);
                  }
                } catch (error) {
                  if (!cameraContext.mounted) return;
                  ScaffoldMessenger.of(cameraContext).showSnackBar(
                    SnackBar(content: Text('Gagal mengambil foto: $error')),
                  );
                }
              },
              icon: const Icon(Icons.camera_alt_outlined),
              label: const Text('Ambil foto'),
            ),
          ],
        ),
      );
      if (capturedImage != null) {
        final previewBytes = await capturedImage.readAsBytes();

        if (!sheetContext.mounted) return;

        updatePreview(previewBytes);

        await _extractReceiptWithAI(
          capturedImage,
          sheetContext: sheetContext,
          updateCategory: updateCategory,
        );
      }
    } catch (error) {
      if (!sheetContext.mounted) return;
      ScaffoldMessenger.of(sheetContext).showSnackBar(
        SnackBar(
          content: Text(
            'Kamera tidak dapat dibuka: ${error.toString().replaceFirst('Exception: ', '')}',
          ),
        ),
      );
    } finally {
      if (controller != null) await controller.dispose();
      if (sheetContext.mounted) updateLoading(false);
    }
  }

  Future<void> _showAddTransaction() async {
    var category = _categories[1];
    var type = _transactionTypes[1];
    var isScanningReceipt = false;
    Uint8List? receiptPreview;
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
          child: SingleChildScrollView(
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
                  const SizedBox(height: 15),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: isScanningReceipt
                              ? null
                              : () => kIsWeb
                                    ? _captureWebReceipt(
                                        sheetContext: context,
                                        updatePreview: (bytes) => setSheetState(
                                          () => receiptPreview = bytes,
                                        ),
                                        updateCategory: (value) =>
                                            setSheetState(
                                              () => category = value,
                                            ),
                                        updateLoading: (value) => setSheetState(
                                          () => isScanningReceipt = value,
                                        ),
                                      )
                                    : _pickReceipt(
                                        ImageSource.camera,
                                        sheetContext: context,
                                        updatePreview: (bytes) => setSheetState(
                                          () => receiptPreview = bytes,
                                        ),
                                        updateCategory: (value) =>
                                            setSheetState(
                                              () => category = value,
                                            ),
                                        updateLoading: (value) => setSheetState(
                                          () => isScanningReceipt = value,
                                        ),
                                      ),
                          icon: const Icon(Icons.camera_alt_outlined, size: 18),
                          label: const Text('Ambil foto'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _forest,
                            minimumSize: const Size(0, 46),
                            side: const BorderSide(color: Color(0xFFC9D8CE)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: isScanningReceipt
                              ? null
                              : () => _pickReceipt(
                                  ImageSource.gallery,
                                  sheetContext: context,
                                  updatePreview: (bytes) => setSheetState(
                                    () => receiptPreview = bytes,
                                  ),
                                  updateCategory: (value) =>
                                      setSheetState(() => category = value),
                                  updateLoading: (value) => setSheetState(
                                    () => isScanningReceipt = value,
                                  ),
                                ),
                          icon: const Icon(
                            Icons.folder_open_outlined,
                            size: 18,
                          ),
                          label: const Text('Pilih file'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _forest,
                            minimumSize: const Size(0, 46),
                            side: const BorderSide(color: Color(0xFFC9D8CE)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    kIsWeb
                        ? 'Ambil foto atau pilih gambar struk. AI akan membantu mengisi detail transaksi secara otomatis.'
                        : 'Scan struk atau pilih gambar. Teks struk dibaca di perangkat, lalu AI menyarankan detail untuk diperiksa sebelum disimpan.',
                    style: const TextStyle(fontSize: 10, color: _muted),
                    textAlign: TextAlign.center,
                  ),
                  if (receiptPreview != null) ...[
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.memory(
                        receiptPreview!,
                        height: 130,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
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
                        await NotificationService.instance.add(
                          title: type == 'Income'
                              ? 'Pemasukan berhasil dicatat'
                              : 'Pengeluaran berhasil dicatat',
                          body: type == 'Income'
                              ? 'Pemasukan sebesar Rp${_formatRupiah(amount)} berhasil ditambahkan ke akun Anda.'
                              : 'Transaksi sebesar Rp${_formatRupiah(amount)} untuk kategori $category berhasil dicatat.',
                          category: 'Transaksi',
                          action: 'transactions',
                        );
                        if (!mounted) return;
                        if (context.mounted) Navigator.pop(context, true);
                      } catch (error) {
                        await NotificationService.instance.add(
                          title: 'Transaksi gagal',
                          body: 'Transaksi tidak berhasil diproses. Silakan periksa kembali data transaksi Anda.',
                          category: 'Transaksi',
                          action: 'transactions',
                        );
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
      appBar: CelenganceHeader(
        name: widget.name,
        backgroundColor: const Color(0xFFE8EFEB),
        action: Container(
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
      body: RefreshIndicator(
        onRefresh: _refreshTransactions,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 6,
                  ),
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
  'Food' || 'Makanan' => const Color(0xFFE984A0),
  'Transport' || 'Transportasi' => const Color(0xFFE78E74),
  'Entertainment' || 'Hiburan' => const Color(0xFF8972C8),
  'Shopping' || 'Belanja' => const Color(0xFFE9A466),
  'Bills' => const Color(0xFF5B8DB8),
  'Health' => const Color(0xFFD16E83),
  _ => const Color(0xFF719981),
};

IconData _categoryIcon(String category) => switch (category) {
  'Food' || 'Makanan' => Icons.restaurant_rounded,
  'Transport' || 'Transportasi' => Icons.directions_car_rounded,
  'Entertainment' || 'Hiburan' => Icons.movie_outlined,
  'Shopping' || 'Belanja' => Icons.shopping_bag_outlined,
  'Bills' => Icons.receipt_long_outlined,
  'Health' => Icons.favorite_outline_rounded,
  _ => Icons.receipt_long_outlined,
};
