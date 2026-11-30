import '../models/plot_model.dart';

class PlotInventoryService {
  /// Prepared for future API integration: fetches plot inventory and status matrix.
  static Future<List<PlotModel>> fetchPlotInventory({
    String? site,
    String? sector,
    String? block,
    String? status,
  }) async {
    // Returns local demo plot inventory prepared for future API calls
    return PlotModel.samplePlots;
  }
}
