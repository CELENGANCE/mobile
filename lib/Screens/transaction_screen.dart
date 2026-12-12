import 'dart:ui';

import '../theme/app_background.dart';
import '../theme/app_colors.dart';

import 'dart:convert';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/services.dart';

import '../providers/app_providers.dart';
import '../services/api_service.dart';
import '../services/notification_service.dart';
import '../widgets/celengance_header.dart';

const _forest = AppColors.primary;
const _muted = Color(0xFF68756D);
const _line = AppColors.border;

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

      final selectedCamera = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      final cameraController = CameraController(
        selectedCamera,
        ResolutionPreset.high,
        enableAudio: false,
      );

      controller = cameraController;
      await cameraController.initialize();
      if (!sheetContext.mounted) return;

      final capturedImage = await showDialog<XFile>(
        context: sheetContext,
        builder: (cameraContext) => Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 28),
          child: Container(
            width: 340,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x18000000),
                  blurRadius: 24,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // HEADER
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: AppColors.softPink,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: const Icon(
                        Icons.receipt_long_rounded,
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
                            'Capture Receipt',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                              letterSpacing: -0.3,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'Position your receipt inside the frame',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 10,
                              color: _muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 18),

                // CAMERA PREVIEW
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    width: double.infinity,
                    color: const Color(0xFFEAF0EC),
                    child: AspectRatio(
                      aspectRatio: cameraController.value.aspectRatio,
                      child: CameraPreview(cameraController),
                    ),
                  ),
                ),

                const SizedBox(height: 18),

                // ACTION BUTTONS
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () {
                        Navigator.pop(cameraContext);
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                      ),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),

                    const SizedBox(width: 6),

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
                            SnackBar(
                              content: Text('Failed to capture photo: $error'),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.camera_alt_outlined, size: 16),
                      label: const Text('Take Photo'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 15,
                          vertical: 12,
                        ),
                        textStyle: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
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
            'Unable to access camera: ${error.toString().replaceFirst('Exception: ', '')}',
          ),
        ),
      );
    } finally {
      if (controller != null) await controller.dispose();
      if (sheetContext.mounted) updateLoading(false);
    }
  }

  Widget _receiptScannerCard({
    required Widget actions,
    required bool isScanning,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: const Color(0xFFEAF3EA),
        borderRadius: BorderRadius.circular(18),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,

                decoration: BoxDecoration(
                  color: AppColors.mint,
                  borderRadius: BorderRadius.circular(10),
                ),

                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: AppColors.emerald,
                  size: 19,
                ),
              ),

              const SizedBox(width: 10),

              const Expanded(
                child: Text(
                  'AI Receipt Scanner',

                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          Text(
            kIsWeb
                ? 'Capture or upload your receipt. AI will help fill in your transaction details.'
                : 'Scan or upload your receipt. Text is recognized on your device, and AI suggests transaction details for review.',

            style: const TextStyle(fontSize: 11, height: 1.5, color: _muted),
          ),

          const SizedBox(height: 14),

          actions,

          if (isScanning) ...[
            const SizedBox(height: 14),

            const LinearProgressIndicator(
              minHeight: 4,
              color: AppColors.emerald,
              backgroundColor: AppColors.mint,
            ),

            const SizedBox(height: 8),

            const Center(
              child: Text(
                'Processing receipt...',

                style: TextStyle(fontSize: 11, color: AppColors.emerald),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _typeSelector(
    String type,
    ValueChanged<String> onChanged, {
    bool enabled = true,
  }) {
    return SizedBox(
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Transaction Type',
            textAlign: TextAlign.left,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),

          const SizedBox(height: 7),

          Align(
            alignment: Alignment.centerLeft,
            child: SegmentedButton<String>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: 'Income',
                  label: Text('Income'),
                  icon: Icon(Icons.south_west_rounded, size: 16),
                ),
                ButtonSegment(
                  value: 'Expenses',
                  label: Text('Expenses'),
                  icon: Icon(Icons.north_east_rounded, size: 16),
                ),
              ],
              selected: {type},
              onSelectionChanged: enabled
                  ? (values) => onChanged(values.first)
                  : null,
              style: ButtonStyle(
                textStyle: const WidgetStatePropertyAll(
                  TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                foregroundColor: const WidgetStatePropertyAll(
                  AppColors.primary,
                ),
                backgroundColor: WidgetStateProperty.resolveWith(
                  (states) => states.contains(WidgetState.selected)
                      ? (type == 'Income' ? AppColors.mint : AppColors.softPink)
                      : AppColors.surface,
                ),
                side: const WidgetStatePropertyAll(
                  BorderSide(color: AppColors.border),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddTransaction() async {
    var category = _categories[1];
    var type = _transactionTypes[1];
    var isScanningReceipt = false;
    var isSaving = false;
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
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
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
                        color: AppColors.border,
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
                              'Add Transaction',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: _forest,
                                letterSpacing: -0.3,
                              ),
                            ),
                            SizedBox(height: 3),
                            Text(
                              'Record your income and expenses to stay on track.',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 11,
                                fontWeight: FontWeight.w400,
                                color: _muted,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _receiptScannerCard(
                    isScanning: isScanningReceipt,
                    actions: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: isScanningReceipt || isSaving
                                ? null
                                : () => kIsWeb
                                      ? _captureWebReceipt(
                                          sheetContext: context,
                                          updatePreview: (bytes) =>
                                              setSheetState(
                                                () => receiptPreview = bytes,
                                              ),
                                          updateCategory: (value) =>
                                              setSheetState(
                                                () => category = value,
                                              ),
                                          updateLoading: (value) =>
                                              setSheetState(
                                                () => isScanningReceipt = value,
                                              ),
                                        )
                                      : _pickReceipt(
                                          ImageSource.camera,
                                          sheetContext: context,
                                          updatePreview: (bytes) =>
                                              setSheetState(
                                                () => receiptPreview = bytes,
                                              ),
                                          updateCategory: (value) =>
                                              setSheetState(
                                                () => category = value,
                                              ),
                                          updateLoading: (value) =>
                                              setSheetState(
                                                () => isScanningReceipt = value,
                                              ),
                                        ),
                            icon: const Icon(
                              Icons.camera_alt_outlined,
                              size: 16,
                            ),
                            label: const Text('Take Photo'),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: _forest,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              textStyle: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                              minimumSize: const Size(0, 44),
                              side: const BorderSide(
                                color: Color(0xFFDCE4DE),
                                width: 1,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: isScanningReceipt || isSaving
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
                              size: 16,
                            ),
                            label: const Text('Upload Receipt'),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: _forest,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              textStyle: const TextStyle(fontSize: 11),
                              minimumSize: const Size(0, 46),
                              side: BorderSide.none,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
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
                    enabled: !isSaving && !isScanningReceipt,
                    decoration: _fieldDecoration(
                      'Transaction Name',
                      hint: 'Example: Lunch',
                      icon: Icons.edit_note_rounded,
                    ),
                  ),
                  const SizedBox(height: 11),
                  TextField(
                    controller: _amountController,
                    enabled: !isSaving && !isScanningReceipt,
                    keyboardType: TextInputType.number,
                    decoration: _fieldDecoration(
                      'Amount',
                      hint: 'Rp 0',
                      icon: Icons.payments_outlined,
                    ),
                  ),
                  const SizedBox(height: 11),
                  _typeSelector(
                    type,
                    (value) => setSheetState(() => type = value),
                    enabled: !isSaving && !isScanningReceipt,
                  ),
                  const SizedBox(height: 11),

                  DropdownButtonFormField<String>(
                    key: ValueKey(category),
                    initialValue: category,
                    isExpanded: true,
                    iconSize: 18,
                    decoration: _fieldDecoration(
                      'Category',
                      icon: Icons.category_outlined,
                    ),
                    items: _categories.skip(1).map((item) {
                      return DropdownMenuItem<String>(
                        value: item,
                        child: Text(item),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setSheetState(() {
                          category = value;
                        });
                      }
                    },
                  ),

                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: isSaving || isScanningReceipt
                        ? null
                        : () async {
                            if (isSaving || isScanningReceipt) return;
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
                            setSheetState(() => isSaving = true);
                            final savedType = type;
                            final savedCategory = category;
                            try {
                              await ref
                                  .read(transactionsProvider.notifier)
                                  .addTransaction(
                                    name: _nameController.text.trim(),
                                    amount: amount,
                                    category: savedCategory,
                                    type: savedType == 'Income'
                                        ? 'income'
                                        : 'expense',
                                  );
                            } catch (error) {
                              if (context.mounted) {
                                setSheetState(() => isSaving = false);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Unable to confirm the transaction. Check your records before trying again.',
                                    ),
                                  ),
                                );
                              }
                              try {
                                await NotificationService.instance.add(
                                  title: 'Transaction not confirmed',
                                  body: 'Please check your transaction records before trying again.',
                                  category: 'Transaksi',
                                  action: 'transactions',
                                );
                              } catch (error) {
                                debugPrint('Notification failed: $error');
                              }
                              return;
                            }
                            try {
                              await NotificationService.instance.add(
                                title: savedType == 'Income'
                                    ? 'Income recorded'
                                    : 'Expense recorded',
                                body:
                                    'Rp${_formatRupiah(amount)} recorded for $savedCategory.',
                                category: 'Transaksi',
                                action: 'transactions',
                              );
                            } catch (error) {
                              debugPrint('Notification failed: $error');
                            }
                            if (mounted && context.mounted) {
                              Navigator.pop(context, true);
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
                    child: isSaving
                        ? const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.emerald,
                                ),
                              ),
                              SizedBox(width: 8),
                              Text('Saving transaction...'),
                            ],
                          )
                        : const Row(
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

    final availableCategories = <String>{
      ..._categories.skip(1),
      item.category,
    }.toList();

    final updated = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFFFDFDFB),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          insetPadding: const EdgeInsets.symmetric(horizontal: 28),
          titlePadding: const EdgeInsets.fromLTRB(22, 20, 22, 8),
          contentPadding: const EdgeInsets.fromLTRB(22, 0, 22, 8),
          actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),

          title: const Text(
            'Edit Transaction',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),

          content: SizedBox(
            width: 300,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: _nameController,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    color: AppColors.primary,
                  ),
                  decoration:
                      _fieldDecoration(
                        'Transaction Name',
                        icon: Icons.edit_note_rounded,
                      ).copyWith(
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 14,
                        ),
                      ),
                ),

                const SizedBox(height: 12),

                TextField(
                  controller: _amountController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    color: AppColors.primary,
                  ),
                  decoration:
                      _fieldDecoration(
                        'Amount',
                        icon: Icons.payments_outlined,
                      ).copyWith(
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 14,
                        ),
                      ),
                ),

                const SizedBox(height: 14),

                _typeSelector(
                  type,
                  (value) => setDialogState(() => type = value),
                ),

                const SizedBox(height: 12),

                DropdownButtonFormField<String>(
                  key: ValueKey(category),
                  initialValue: category,
                  isExpanded: true,
                  decoration:
                      _fieldDecoration(
                        'Category',
                        icon: Icons.category_outlined,
                      ).copyWith(
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 14,
                        ),
                      ),
                  items: availableCategories.map((item) {
                    return DropdownMenuItem<String>(
                      value: item,
                      child: Text(
                        item,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13,
                        ),
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() => category = value);
                    }
                  },
                ),
              ],
            ),
          ),

          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text(
                'Cancel',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  color: AppColors.primary,
                ),
              ),
            ),

            FilledButton(
              onPressed: () async {
                final amount = int.tryParse(_amountController.text.trim());

                if (_nameController.text.trim().isEmpty ||
                    amount == null ||
                    amount <= 0) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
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

                  if (!dialogContext.mounted) return;

                  Navigator.pop(dialogContext, true);
                } catch (error) {
                  if (!dialogContext.mounted) return;

                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    SnackBar(
                      content: Text(
                        error.toString().replaceFirst('Exception: ', ''),
                      ),
                    ),
                  );
                }
              },
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Save',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (updated == true && mounted) {
      setState(() {});
    }
  }

  Future<void> _deleteTransaction(int id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 28),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titlePadding: const EdgeInsets.fromLTRB(22, 20, 22, 8),
        contentPadding: const EdgeInsets.fromLTRB(22, 0, 22, 8),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),

        title: const Text(
          'Delete Transaction?',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),

        content: const SizedBox(
          width: 300,
          child: Text(
            'Are you sure you want to delete this transaction? '
            'This action cannot be undone.',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 11,
              height: 1.5,
              color: Color(0xFF68756D),
            ),
          ),
        ),

        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text(
              'Cancel',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ),

          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text(
              'Delete',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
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

  Widget _summaryCard({
    required String title,
    required int amount,
    required String description,
    required Color accent,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),

        boxShadow: const [
          BoxShadow(
            color: Color(0x0A0C3C31),
            blurRadius: 18,
            offset: Offset(0, 5),
          ),
        ],
      ),

      child: Row(
        children: [
          // VERTICAL ACCENT
          Container(
            width: 4,
            height: 66,

            decoration: BoxDecoration(
              color: accent,
              borderRadius: BorderRadius.circular(10),
            ),
          ),

          const SizedBox(width: 10),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Text(
                  title,

                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: accent,
                  ),
                ),

                const SizedBox(height: 7),

                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,

                  child: Text(
                    'Rp${_formatRupiah(amount)}',

                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                      letterSpacing: -0.5,
                    ),
                  ),
                ),

                const SizedBox(height: 7),

                Text(
                  description,

                  style: const TextStyle(fontSize: 9, color: _muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _transactionTile(TransactionItem item) {
    final category = item.category;
    final isIncome = item.type == 'income';

    final categoryColor = _categoryColor(category);
    final categoryIcon = _categoryIcon(category);

    final amountColor = isIncome ? AppColors.emerald : const Color(0xFFC65C70);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(12, 13, 4, 13),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),

        boxShadow: const [
          BoxShadow(
            color: Color(0x080C3C31),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),

      child: Row(
        children: [
          // CATEGORY ICON
          Container(
            width: 42,
            height: 42,

            decoration: BoxDecoration(
              color: categoryColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),

            child: Icon(categoryIcon, color: categoryColor, size: 20),
          ),

          const SizedBox(width: 11),

          // TRANSACTION NAME & CATEGORY
          Expanded(
            flex: 3,

            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,

                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  category,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,

                  style: const TextStyle(fontSize: 11, color: _muted),
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          // TRANSACTION AMOUNT
          Expanded(
            flex: 2,

            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,

              child: Text(
                '${isIncome ? '+' : '-'} Rp${_formatRupiah(item.amount)}',

                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: amountColor,
                ),
              ),
            ),
          ),

          // EDIT & DELETE MENU
          SizedBox(
            width: 48,
            height: 48,
            child: PopupMenuButton<String>(
              tooltip: 'Transaction Options',
              padding: EdgeInsets.zero,
              iconSize: 18,
              icon: const Icon(Icons.more_vert_rounded, color: _muted),
              color: Colors.white,
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              onSelected: (value) {
                if (value == 'edit') {
                  _showEditTransaction(item);
                } else if (value == 'delete') {
                  _deleteTransaction(item.id);
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem<String>(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(
                        Icons.edit_outlined,
                        color: AppColors.primary,
                        size: 18,
                      ),
                      SizedBox(width: 10),
                      Text(
                        'Edit Transaction',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                const PopupMenuItem<String>(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(
                        Icons.delete_outline_rounded,
                        color: AppColors.error,
                        size: 18,
                      ),
                      SizedBox(width: 10),
                      Text(
                        'Delete Transaction',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          color: AppColors.error,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final transactions = ref.watch(transactionsProvider);

    final filterCategories = <String>{
      'All Categories',
      ..._categories.skip(1),
      ...transactions.map((item) => item.category),
    }.toList();

    final totalIncome = transactions
        .where((item) => item.type == 'income')
        .fold<int>(0, (sum, item) => sum + item.amount);

    final totalExpense = transactions
        .where((item) => item.type == 'expense')
        .fold<int>(0, (sum, item) => sum + item.amount);

    return Scaffold(
      backgroundColor: AppColors.background,
      extendBodyBehindAppBar: true,

      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(64),

        child: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),

            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.65),

                border: Border(
                  bottom: BorderSide(
                    color: Colors.white.withValues(alpha: 0.4),
                  ),
                ),
              ),

              child: CelenganceHeader(
                name: widget.name,
                backgroundColor: Colors.transparent,
              ),
            ),
          ),
        ),
      ),

      body: AppBackground(
        child: RefreshIndicator(
          onRefresh: _refreshTransactions,

          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),

            padding: EdgeInsets.fromLTRB(
              20,
              MediaQuery.paddingOf(context).top + 80,
              20,
              120,
            ),

            children: [
              const Text(
                'Transactions',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                  letterSpacing: -0.6,
                ),
              ),

              const SizedBox(height: 6),

              const Text(
                'Track and manage your finances.',
                style: TextStyle(fontSize: 13, color: _muted, height: 1.5),
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: _summaryCard(
                      title: 'Total Income',
                      amount: totalIncome,
                      description: 'All recorded income',
                      accent: AppColors.emerald,
                    ),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: _summaryCard(
                      title: 'Total Expenses',
                      amount: totalExpense,
                      description: 'All recorded expenses',
                      accent: const Color(0xFFD75D7C),
                    ),
                  ),
                ],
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
                      color: AppColors.softPink,
                      borderRadius: BorderRadius.circular(14),
                    ),

                    child: IconButton(
                      onPressed: _showAddTransaction,
                      tooltip: 'Add Transaction',
                      padding: EdgeInsets.zero,

                      icon: const Icon(
                        Icons.add_rounded,
                        color: AppColors.primary,
                        size: 25,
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
                  isExpanded: true,
                  iconSize: 18,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.primary,
                  ),
                  decoration: _fieldDecoration('Category').copyWith(
                    isDense: true,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    filled: true,
                    fillColor: Colors.transparent,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 6,
                    ),
                  ),
                  items: filterCategories.map((item) {
                    return DropdownMenuItem<String>(
                      value: item,
                      child: Text(
                        item,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13,
                        ),
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedCategory = value ?? 'All Categories';
                    });
                  },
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

                      Text(
                        transactions.isEmpty
                            ? 'No transactions yet'
                            : 'No transactions found',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),

                      const SizedBox(height: 7),

                      Text(
                        transactions.isEmpty
                            ? 'Record your income or expenses to start tracking your finances.'
                            : 'Try a different keyword or category.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12,
                          height: 1.5,
                          color: _muted,
                        ),
                      ),

                      const SizedBox(height: 18),

                      SizedBox(
                        width: double.infinity,
                        height: 43,
                        child: FilledButton.icon(
                          onPressed: transactions.isEmpty
                              ? _showAddTransaction
                              : () {
                                  setState(() {
                                    _searchController.clear();
                                    _selectedCategory = 'All Categories';
                                  });
                                },
                          icon: Icon(
                            transactions.isEmpty
                                ? Icons.add_rounded
                                : Icons.refresh_rounded,
                            size: 18,
                          ),

                          label: Text(
                            transactions.isEmpty
                                ? 'Add Transaction'
                                : 'Clear Filters',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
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
