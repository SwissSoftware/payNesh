import '../api/api_client.dart';
import '../export/file_saver.dart';
import 'floor_plan_models.dart';

/// The floor plan endpoints (change add-floor-plan, design D2).
class FloorPlanApi {
  FloorPlanApi(this._api);

  final ApiClient _api;

  /// The plan for waiters: active placed tables only.
  Future<FloorPlanData> waiterPlan() async =>
      FloorPlanData.fromJson(await _api.get('/floor-plan') as Map<String, dynamic>);

  /// The plan for the editor, inactive placed tables included (admin).
  Future<FloorPlanData> adminPlan() async =>
      FloorPlanData.fromJson(await _api.get('/admin/floor-plan') as Map<String, dynamic>);

  /// Replaces the whole plan; returns it as stored. Field errors use paths
  /// such as `tables[3]`, the index into [FloorPlanData.tables].
  Future<FloorPlanData> save(FloorPlanData plan) async => FloorPlanData.fromJson(
      await _api.put('/admin/floor-plan', plan.toSaveJson()) as Map<String, dynamic>);

  /// Downloads the plan as a PDF on [paper] (`A4`, `A3`, or `A2`; landscape
  /// for wide plans) and saves it; returns the file name (change
  /// export-floor-plan-pdf, design D6).
  Future<String> downloadPdf(String paper) async {
    final file = await _api.getBytes('/floor-plan.pdf?paper=$paper');
    final name = file.filename ?? 'Floor-plan.pdf';
    await FileSaver.instance.save(name, 'application/pdf', file.bytes);
    return name;
  }
}
