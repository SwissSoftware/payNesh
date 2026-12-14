import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../customers/customer_models.dart';
import '../l10n/language.dart';
import '../orders/text_dialog.dart';
import '../settings/currency_scope.dart';
import 'invoice_api.dart';
import 'invoice_models.dart';
import '../ui/phone_theme.dart';
import 'invoices_screen.dart';

/// Opens an invoice on its own page.
Future<void> openInvoice(
  BuildContext context,
  InvoiceApi api,
  int id, {
  required bool isAdmin,
}) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (_) => CurrencyScope.wrap(
      context,
      InvoiceScreen(api: api, invoiceId: id, isAdmin: isAdmin),
    ),
  ),
);

/// An invoice with its receipt status and actions (spec invoicing): print a
/// copy, download the PDF, mark it paid; admins also cancel and undo payments.
class InvoiceScreen extends StatefulWidget {
  const InvoiceScreen({
    super.key,
    required this.api,
    required this.invoiceId,
    required this.isAdmin,
    this.now,
  });

  final InvoiceApi api;
  final int invoiceId;
  final bool isAdmin;

  /// Today; tests pass a fixed date.
  final DateTime Function()? now;

  @override
  State<InvoiceScreen> createState() => _InvoiceScreenState();
}

class _InvoiceScreenState extends State<InvoiceScreen> {
  InvoiceData? _invoice;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final i = await widget.api.get(widget.invoiceId);
      if (mounted) {
        setState(() {
          _invoice = i;
          _error = null;
        });
      }
    } on ApiError catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _run(Future<String?> Function() action) async {
    setState(() => _busy = true);
    try {
      final done = await action();
      if (done != null && mounted) _message(done);
    } on ApiError catch (e) {
      if (mounted) _message(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    await _load();
  }

  Future<String?> _reason(String title, String action) => showDialog<String>(
    context: context,
    builder: (_) => TextDialog(
      title: title,
      label: context.l10n.invoiceReason,
      action: action,
      required: true,
    ),
  );

  Future<void> _pay(InvoiceData invoice) async {
    final today = (widget.now ?? DateTime.now)();
    final result = await showDialog<(PaymentMethod, DateTime)>(
      context: context,
      builder: (_) => _PaymentDialog(
        today: DateTime(today.year, today.month, today.day),
        invoiceDate: DateTime.parse(invoice.date),
      ),
    );
    if (result == null) return;
    await _run(() async {
      await widget.api.pay(invoice.id, result.$1, result.$2);
      return mounted ? context.l10n.invoiceMarkedPaid : null;
    });
  }

  Future<void> _cancel(InvoiceData invoice) async {
    final reason = await _reason(
      context.l10n.invoiceCancelTitle(invoice.number),
      context.l10n.invoiceCancelAction,
    );
    if (reason == null) return;
    await _run(() async {
      await widget.api.cancel(invoice.id, reason);
      return mounted ? context.l10n.invoiceCancelled : null;
    });
  }

  Future<void> _undo(InvoiceData invoice) async {
    final reason = await _reason(
      context.l10n.invoiceUndoTitle(invoice.number),
      context.l10n.invoiceUndoPayment,
    );
    if (reason == null) return;
    await _run(() async {
      await widget.api.undoPayment(invoice.id, reason);
      return mounted ? context.l10n.invoicePaymentRemoved : null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final i = _invoice;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          i == null
              ? context.l10n.invoiceTitle
              : context.l10n.invoiceTitleNumber(i.number),
        ),
      ),
      body: _error != null && i == null
          ? Center(child: Text(_error!))
          : i == null
          ? const Center(child: CircularProgressIndicator())
          : _content(context, i),
    );
  }

  Widget _content(BuildContext context, InvoiceData i) {
    final text = Theme.of(context).textTheme;
    final error = Theme.of(context).colorScheme.error;
    final currency = CurrencyScope.of(context);
    final l10n = context.l10n;
    final receipts = i.receipts;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${i.number} · ${swissDate(i.date)}',
                style: text.titleLarge,
              ),
            ),
            InvoiceStatusChip(i.status),
          ],
        ),
        if (i.status == InvoiceStatus.cancelled)
          Text(
            i.cancelledBy == null
                ? l10n.invoiceCancelledReason('${i.cancelReason}')
                : l10n.invoiceCancelledBy(i.cancelledBy!, '${i.cancelReason}'),
            style: TextStyle(color: error),
          ),
        const SizedBox(height: 8),
        if (i.hasCustomer) ...[
          Text(
            l10n.customerNumberLine('${i.customerNumber}'),
            style: text.labelLarge,
          ),
          Text(i.customerLabel(l10n)),
          for (final line in i.customerAddress) Text(line),
        ] else
          Text(
            i.customerLabel(l10n),
            key: const Key('invoice-without-customer'),
            style: text.labelLarge,
          ),
        const Divider(height: 24),
        for (final l in i.lines)
          ListTile(
            contentPadding: EdgeInsets.zero,
            dense: !isPhone(context),
            title: Text('${l.qty} × ${l.name}'),
            subtitle: l.note == null ? null : Text(l.note!),
            trailing: Text(l.amount),
          ),
        const Divider(),
        Row(
          children: [
            Text(l10n.invoiceTotal(currency), style: text.titleMedium),
            const Spacer(),
            Text(
              i.total,
              key: const Key('invoice-total'),
              style: text.titleMedium,
            ),
          ],
        ),
        if (i.vatEnabled) ...[
          const SizedBox(height: 8),
          Text(l10n.invoiceVatNumber('${i.vatUid}'), style: text.bodySmall),
          for (final v in i.vat)
            Text(
              l10n.invoiceVatRow(v.rate, v.vat, v.net),
              style: text.bodySmall,
            ),
        ],
        const SizedBox(height: 16),
        if (i.payment != null)
          Text(
            l10n.invoicePaidOn(
              swissDate(i.payment!.paidOn),
              i.payment!.method.labelIn(l10n),
              i.payment!.recordedBy,
            ),
            key: const Key('invoice-payment'),
          ),
        for (final p in i.paymentHistory.where((p) => p.removed))
          Text(
            l10n.invoiceRemovedPayment(
              p.method.labelIn(l10n),
              swissDate(p.paidOn),
              '${p.removeReason}',
              '${p.removedBy}',
            ),
            style: text.bodySmall,
          ),
        if (receipts.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              l10n.invoiceNoReceipt,
              key: const Key('invoice-receipt-none'),
            ),
          ),
        for (final (n, receipt) in receipts.indexed)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              receipt.textOn(l10n, withPrinter: receipts.length > 1),
              key: Key(
                n == 0 ? 'invoice-receipt-status' : 'invoice-receipt-status-$n',
              ),
              style: receipt.needsAttention ? TextStyle(color: error) : null,
            ),
          ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              key: const Key('invoice-print-copy'),
              onPressed: _busy || receipts.any((r) => r.inProgress)
                  ? null
                  : () => _run(() async {
                      await widget.api.printCopy(i.id);
                      return l10n.invoiceCopySent;
                    }),
              icon: const Icon(Icons.print),
              label: Text(l10n.invoicePrintCopy),
            ),
            OutlinedButton.icon(
              key: const Key('invoice-pdf'),
              onPressed: _busy
                  ? null
                  : () => _run(
                      () async =>
                          l10n.invoiceSaved(await widget.api.downloadPdf(i)),
                    ),
              icon: const Icon(Icons.picture_as_pdf),
              label: Text(l10n.invoiceDownloadPdf),
            ),
            if (i.status == InvoiceStatus.open)
              FilledButton.icon(
                key: const Key('invoice-pay'),
                onPressed: _busy ? null : () => _pay(i),
                icon: const Icon(Icons.payments),
                label: Text(l10n.invoiceMarkPaid),
              ),
            if (widget.isAdmin && i.status == InvoiceStatus.paid)
              TextButton(
                key: const Key('invoice-undo-payment'),
                onPressed: _busy ? null : () => _undo(i),
                child: Text(l10n.invoiceUndoPayment),
              ),
            if (widget.isAdmin && i.status == InvoiceStatus.open)
              TextButton(
                key: const Key('invoice-cancel'),
                onPressed: _busy ? null : () => _cancel(i),
                style: TextButton.styleFrom(foregroundColor: error),
                child: Text(l10n.invoiceCancelAction),
              ),
          ],
        ),
      ],
    );
  }
}

/// Payment method and date; the date lies between the invoice date and today.
class _PaymentDialog extends StatefulWidget {
  const _PaymentDialog({required this.today, required this.invoiceDate});

  final DateTime today;
  final DateTime invoiceDate;

  @override
  State<_PaymentDialog> createState() => _PaymentDialogState();
}

class _PaymentDialogState extends State<_PaymentDialog> {
  PaymentMethod? _method;
  late DateTime _date = widget.today;

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: widget.invoiceDate,
      lastDate: widget.today,
    );
    if (picked != null) setState(() => _date = picked);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.l10n.invoiceMarkPaid),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final m in PaymentMethod.values)
                ChoiceChip(
                  key: Key('payment-${m.json}'),
                  label: Text(m.labelIn(context.l10n)),
                  selected: _method == m,
                  onSelected: (_) => setState(() => _method = m),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextButton.icon(
            key: const Key('payment-date'),
            onPressed: _pickDate,
            icon: const Icon(Icons.event),
            label: Text(swissDate(isoDate(_date))),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.l10n.commonCancel),
        ),
        FilledButton(
          key: const Key('payment-save'),
          onPressed: _method == null
              ? null
              : () => Navigator.pop(context, (_method!, _date)),
          child: Text(context.l10n.commonSave),
        ),
      ],
    );
  }
}
