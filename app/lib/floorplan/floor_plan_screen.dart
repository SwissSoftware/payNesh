import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../l10n/language.dart';
import 'floor_plan_api.dart';
import 'floor_plan_export.dart';
import 'floor_plan_models.dart';
import 'floor_plan_view.dart';

/// The waiter's read-only "Floor plan" section (spec floor-plan, "Floor plan
/// for waiters"; design D6): loaded when opened and on refresh, no polling.
class FloorPlanScreen extends StatefulWidget {
  const FloorPlanScreen({super.key, required this.api});

  final FloorPlanApi api;

  @override
  State<FloorPlanScreen> createState() => _FloorPlanScreenState();
}

class _FloorPlanScreenState extends State<FloorPlanScreen> {
  FloorPlanData? _plan;
  String? _error;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final plan = await widget.api.waiterPlan();
      if (mounted) {
        setState(() {
          _plan = plan;
          _error = null;
        });
      }
    } on ApiError catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final plan = _plan;
    final l10n = context.l10n;
    return Column(
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Only when there is something to print (change
                // export-floor-plan-pdf).
                if (plan != null && !plan.isEmpty) FloorPlanExportButton(api: widget.api),
                IconButton(
                  key: const Key('plan-refresh'),
                  tooltip: l10n.floorPlanRefresh,
                  onPressed: _loading ? null : _load,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: _error != null && plan == null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!, key: const Key('plan-error'), textAlign: TextAlign.center),
                      TextButton(onPressed: _load, child: Text(l10n.commonRetry)),
                    ],
                  ),
                )
              : plan == null
                  ? const Center(child: CircularProgressIndicator())
                  : plan.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(l10n.floorPlanEmpty,
                                key: const Key('plan-empty'), textAlign: TextAlign.center),
                          ),
                        )
                      : FloorPlanView(plan: plan),
        ),
      ],
    );
  }
}
