import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../l10n/language.dart';
import 'floor_plan_api.dart';

/// The paper sizes of the floor plan PDF; the server turns the page to
/// landscape for wide plans.
const floorPlanPapers = ['A4', 'A3', 'A2'];

/// "Export PDF" for the floor plan (change export-floor-plan-pdf, design D6):
/// asks for the paper size, downloads the saved plan, and shows the saved
/// file name or the error in a snack bar. [saveFirst] disables it with the
/// hint to save the plan first (admin editor with unsaved changes).
class FloorPlanExportButton extends StatelessWidget {
  const FloorPlanExportButton({super.key = const Key('plan-export'), required this.api, this.saveFirst = false});

  final FloorPlanApi api;
  final bool saveFirst;

  Future<void> _export(BuildContext context) async {
    final paper = await showDialog<String>(context: context, builder: (_) => const _PaperDialog());
    if (paper == null || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    try {
      final name = await api.downloadPdf(paper);
      messenger.showSnackBar(SnackBar(content: Text(l10n.invoiceSaved(name))));
    } on ApiError catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return IconButton(
      tooltip: saveFirst ? l10n.floorPlanExportSaveFirst : l10n.floorPlanExport,
      onPressed: saveFirst ? null : () => _export(context),
      icon: const Icon(Icons.picture_as_pdf),
    );
  }
}

/// A4, A3, or A2 with A4 preselected; pops the chosen size or null.
class _PaperDialog extends StatefulWidget {
  const _PaperDialog();

  @override
  State<_PaperDialog> createState() => _PaperDialogState();
}

class _PaperDialogState extends State<_PaperDialog> {
  String _paper = floorPlanPapers.first;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.floorPlanExportTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.floorPlanExportPaper, style: Theme.of(context).textTheme.labelLarge),
          RadioGroup<String>(
            groupValue: _paper,
            onChanged: (p) => setState(() => _paper = p ?? _paper),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final p in floorPlanPapers)
                  RadioListTile<String>(
                    key: Key('plan-export-${p.toLowerCase()}'),
                    value: p,
                    title: Text(p),
                    contentPadding: EdgeInsets.zero,
                  ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.commonCancel)),
        FilledButton(
          key: const Key('plan-export-confirm'),
          onPressed: () => Navigator.pop(context, _paper),
          child: Text(l10n.floorPlanExportConfirm),
        ),
      ],
    );
  }
}
