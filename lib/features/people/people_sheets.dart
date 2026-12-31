import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/openkoin_theme.dart';
import '../../data/database/database_queries.dart';
import '../../data/providers/database_providers.dart';
import '../../domain/ledger_calculator.dart';
import '../../shared/widgets/slide_up_page.dart';

Future<void> pickPersonFromContacts(BuildContext context, WidgetRef ref) async {
  try {
    final granted = await FlutterContacts.requestPermission(readonly: true);
    if (!granted) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Contacts permission denied — add manually instead.'),
          ),
        );
      }
      return;
    }
    final contact = await FlutterContacts.openExternalPick();
    if (contact == null) return;
    final phone = contact.phones.isNotEmpty ? contact.phones.first.number : '';
    await ref.read(appDatabaseProvider).addPerson(
          name: contact.displayName.isNotEmpty
              ? contact.displayName
              : 'Contact',
          phone: phone,
          fromContacts: true,
        );
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open contacts: $e')),
      );
    }
  }
}

Future<void> showAddPersonSheet(BuildContext context, WidgetRef ref) async {
  final t = context.koinTheme;
  final nameCtrl = TextEditingController();
  final phoneCtrl = TextEditingController();

  await pushSlideUpPage<void>(
    context,
    Builder(
      builder: (ctx) => SlideUpFormScaffold(
        title: 'Add Person',
        subtitle: 'Pick from contacts or add manually',
        bottomBar: Row(
          children: [
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                shape: const StadiumBorder(),
              ),
              onPressed: () {
                Navigator.of(ctx).pop();
                pickPersonFromContacts(context, ref);
              },
              icon: const Icon(Icons.contacts_rounded, size: 17),
              label: const Text('Contacts'),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: t.inkStrong,
                  foregroundColor: t.onInk,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: const StadiumBorder(),
                ),
                onPressed: () async {
                  final name = nameCtrl.text.trim();
                  if (name.isEmpty) return;
                  await ref.read(appDatabaseProvider).addPerson(
                        name: name,
                        phone: phoneCtrl.text.trim(),
                      );
                  if (ctx.mounted) Navigator.of(ctx).pop();
                },
                child: const Text('Save Person'),
              ),
            ),
          ],
        ),
        child: Column(
          children: [
            TextField(
              controller: nameCtrl,
              decoration: InputDecoration(
                labelText: 'Full Name',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: 'Phone (optional)',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

Future<void> showLedgerEntrySheet(
  BuildContext context,
  WidgetRef ref,
  PersonBalance pb, {
  String initialType = 'credit',
}) async {
  final t = context.koinTheme;
  final symbol = ref.read(currencySymbolProvider);
  final code = ref.read(currencyCodeProvider);
  final amountCtrl = TextEditingController();
  final noteCtrl = TextEditingController();
  String entryType = initialType;

  await pushSlideUpPage<void>(
    context,
    StatefulBuilder(
      builder: (ctx, setModal) => SlideUpFormScaffold(
        title: pb.person.name,
        subtitle: 'Record money given, taken, or settled',
        bottomBar: SizedBox(
          width: double.infinity,
          child: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: t.inkStrong,
              foregroundColor: t.onInk,
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: const StadiumBorder(),
            ),
            onPressed: () async {
              final amount = double.tryParse(amountCtrl.text.trim());
              if (amount == null || amount <= 0) return;
              await ref.read(appDatabaseProvider).addLedgerEntry(
                    personId: pb.person.id,
                    type: entryType,
                    amount: amount,
                    currencyCode: code,
                    note: noteCtrl.text,
                  );
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('Save Entry'),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'credit', label: Text('I Gave')),
                ButtonSegment(value: 'debit', label: Text('I Took')),
                ButtonSegment(value: 'settlement', label: Text('Settled')),
              ],
              selected: {entryType},
              onSelectionChanged: (s) => setModal(() => entryType = s.first),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: amountCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Amount',
                prefixText: '$symbol ',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: noteCtrl,
              decoration: InputDecoration(
                labelText: 'Note (optional)',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
