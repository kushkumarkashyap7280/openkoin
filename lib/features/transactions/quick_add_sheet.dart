import 'dart:io';
import 'package:drift/drift.dart' show Value;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../../core/theme/openkoin_theme.dart';
import '../../data/database/app_database.dart';
import '../../data/database/database_queries.dart';
import '../../data/providers/database_providers.dart';
import '../../domain/amount_calculator.dart';
import '../../shared/widgets/slide_up_page.dart';
import 'quick_add_widgets.dart';

const kPaymentModes = ['Cash', 'UPI', 'Card', 'Bank'];

const kIncomeSources = [
  'Work / Daily Pay',
  'Salary',
  'Refund',
  'Gift / Family',
  'Other',
];

class _PendingAttachment {
  const _PendingAttachment({
    required this.sourcePath,
    required this.fileName,
    required this.mimeType,
    required this.sizeBytes,
  });

  final String sourcePath;
  final String fileName;
  final String mimeType;
  final int sizeBytes;
}

Future<void> showQuickAddSheet(
  BuildContext context, {
  Transaction? existing,
  String initialType = 'expense',
}) {
  return pushSlideUpPage<void>(
    context,
    _QuickAddSheet(existing: existing, initialType: initialType),
  );
}

class _QuickAddSheet extends ConsumerStatefulWidget {
  const _QuickAddSheet({
    this.existing,
    this.initialType = 'expense',
  });

  final Transaction? existing;
  final String initialType;

  @override
  ConsumerState<_QuickAddSheet> createState() => _QuickAddSheetState();
}

class _QuickAddSheetState extends ConsumerState<_QuickAddSheet> {
  late final TextEditingController _amountCtrl;
  late final TextEditingController _noteCtrl;
  late String _type;
  late String _paymentMode;
  late DateTime _selectedDate;
  int? _categoryId;
  String _incomeSource = kIncomeSources.first;
  final List<_PendingAttachment> _attachments = [];
  bool _showDetails = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _amountCtrl = TextEditingController(
      text: e != null ? e.amount.toStringAsFixed(e.amount % 1 == 0 ? 0 : 2) : '',
    );
    _noteCtrl = TextEditingController(text: e?.note ?? '');
    _type = e?.type ?? widget.initialType;
    _paymentMode = e?.paymentMode ?? 'Cash';
    _selectedDate = e?.date ?? DateTime.now();
    _categoryId = e?.categoryId;
    _showDetails = e != null && e.note.trim().isNotEmpty;
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final file = await ImagePicker().pickImage(source: source, imageQuality: 78);
      if (file == null) return;
      final size = await File(file.path).length();
      setState(() {
        _attachments.add(_PendingAttachment(
          sourcePath: file.path,
          fileName: file.name,
          mimeType: 'image/jpeg',
          sizeBytes: size,
        ));
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open camera or gallery.')),
        );
      }
    }
  }

  Future<void> _pickPdfOrFile() async {
    final res = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg'],
    );
    if (res == null || res.files.single.path == null) return;
    final f = res.files.single;
    setState(() {
      _attachments.add(_PendingAttachment(
        sourcePath: f.path!,
        fileName: f.name,
        mimeType: f.extension?.toLowerCase() == 'pdf'
            ? 'application/pdf'
            : 'image/jpeg',
        sizeBytes: f.size,
      ));
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<String> _saveIntoPrivateVault(String sourcePath, String name) async {
    final docsDir = await getApplicationDocumentsDirectory();
    final vaultDir = Directory(p.join(docsDir.path, 'openkoin_vault'));
    if (!await vaultDir.exists()) {
      await vaultDir.create(recursive: true);
    }
    final dest = File(
      p.join(vaultDir.path, '${DateTime.now().millisecondsSinceEpoch}_$name'),
    );
    await File(sourcePath).copy(dest.path);
    return dest.path;
  }

  Future<void> _save() async {
    final evaluated = evaluateAmountExpression(_amountCtrl.text);
    if (evaluated == null || evaluated <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter an amount.')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final db = ref.read(appDatabaseProvider);
      final code = ref.read(currencyCodeProvider);
      final noteText = _noteCtrl.text.trim().isNotEmpty
          ? _noteCtrl.text.trim()
          : (_type == 'income' ? _incomeSource : '');

      int txId;
      final existing = widget.existing;
      if (existing == null) {
        txId = await db.addTransaction(
          type: _type,
          amount: evaluated,
          currencyCode: code,
          categoryId: _type == 'expense' ? _categoryId : null,
          paymentMode: _paymentMode,
          date: _selectedDate,
          note: noteText,
        );
      } else {
        txId = existing.id;
        await (db.update(db.transactions)..where((t) => t.id.equals(txId)))
            .write(
          TransactionsCompanion(
            type: Value(_type),
            amount: Value(evaluated),
            categoryId: Value(_type == 'expense' ? _categoryId : null),
            paymentMode: Value(_paymentMode),
            date: Value(_selectedDate),
            note: Value(noteText),
          ),
        );
      }

      for (final item in _attachments) {
        final savedPath =
            await _saveIntoPrivateVault(item.sourcePath, item.fileName);
        await db.addAttachment(
          ownerType: 'transaction',
          ownerId: txId,
          localPath: savedPath,
          fileName: item.fileName,
          mimeType: item.mimeType,
          sizeBytes: item.sizeBytes,
        );
      }

      if (mounted) {
        HapticFeedback.lightImpact();
        Navigator.of(context).pop();
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _formatDate(DateTime d) {
    final now = DateTime.now();
    if (d.year == now.year && d.month == now.month && d.day == now.day) {
      return 'Today';
    }
    return '${d.day}/${d.month}/${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    final symbol = ref.watch(currencySymbolProvider);
    final categories =
        ref.watch(activeCategoriesProvider).valueOrNull ?? const [];
    if (_categoryId == null && categories.isNotEmpty) {
      _categoryId = categories.first.id;
    }
    final evaluated = evaluateAmountExpression(_amountCtrl.text);
    final isEdit = widget.existing != null;

    return SlideUpFormScaffold(
      title: isEdit ? 'Edit Entry' : 'Add Entry',
      subtitle: 'Fast entry — note & receipt are optional',
      bottomBar: SizedBox(
        width: double.infinity,
        child: FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: t.inkStrong,
            foregroundColor: t.onInk,
            padding: const EdgeInsets.symmetric(vertical: 15),
            shape: const StadiumBorder(),
          ),
          onPressed: _saving ? null : _save,
          child: Text(
            _saving
                ? 'Saving...'
                : isEdit
                    ? 'Save Changes'
                    : _type == 'income'
                        ? 'Save Got Money'
                        : 'Save Spent',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          QuickAddTypeToggle(
            type: _type,
            onChanged: (next) => setState(() => _type = next),
          ),
          const SizedBox(height: 16),
          QuickAddAmountHero(
            type: _type,
            symbol: symbol,
            dateLabel: _formatDate(_selectedDate),
            isEdit: isEdit,
            controller: _amountCtrl,
            evaluated: evaluated,
            onPickDate: _pickDate,
            onChanged: () => setState(() {}),
            onQuickAdd: (v) {
              HapticFeedback.selectionClick();
              setState(() => addQuickAmountToController(_amountCtrl, v));
            },
          ),
          const SizedBox(height: 18),
          Text(
            _type == 'expense' ? 'Category (optional)' : 'Where did it come from?',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: t.textMuted,
            ),
          ),
          const SizedBox(height: 8),
          if (_type == 'expense') ...[
            if (categories.isEmpty)
              Text(
                'No categories yet — you can save without one or add your own in Plan → Budgets.',
                style: TextStyle(fontSize: 12.5, color: t.textMuted),
              )
            else
              QuickAddPillWrap<Category>(
                items: categories,
                labelOf: (c) => c.name,
                isSelected: (c) => c.id == _categoryId,
                onSelect: (c) => setState(() => _categoryId = c.id),
              ),
          ] else
            QuickAddPillWrap<String>(
              items: kIncomeSources,
              labelOf: (s) => s,
              isSelected: (s) => s == _incomeSource,
              onSelect: (s) => setState(() => _incomeSource = s),
            ),
          const SizedBox(height: 18),
          Text(
            'Paid With',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: t.textMuted,
            ),
          ),
          const SizedBox(height: 8),
          QuickAddPaymentModes(
            selected: _paymentMode,
            onSelect: (m) => setState(() => _paymentMode = m),
          ),
          const SizedBox(height: 16),
          InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: () => setState(() => _showDetails = !_showDetails),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: const Color(0xFF0F172A).withValues(alpha: 0.12),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _showDetails ? Icons.expand_less_rounded : Icons.add_rounded,
                    size: 17,
                    color: t.textPrimary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _showDetails
                        ? 'Hide note & receipt'
                        : 'Add note or receipt',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: t.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_showDetails || _attachments.isNotEmpty) ...[
            const SizedBox(height: 14),
            TextField(
              controller: _noteCtrl,
              decoration: InputDecoration(
                labelText: 'Note (optional)',
                hintText: 'e.g. Fuel, tea, lunch',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Receipt Photo / PDF (optional)',
              style: TextStyle(fontSize: 12.5, color: t.textMuted),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _pickPhoto(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt_outlined, size: 17),
                  label: const Text('Camera'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _pickPhoto(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined, size: 17),
                  label: const Text('Gallery'),
                ),
                OutlinedButton.icon(
                  onPressed: _pickPdfOrFile,
                  icon: const Icon(Icons.picture_as_pdf_outlined, size: 17),
                  label: const Text('PDF'),
                ),
              ],
            ),
            if (_attachments.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: _attachments.asMap().entries.map((entry) {
                  return Chip(
                    label: Text(
                      entry.value.fileName,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onDeleted: () =>
                        setState(() => _attachments.removeAt(entry.key)),
                  );
                }).toList(),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
