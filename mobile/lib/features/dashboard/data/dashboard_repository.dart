import 'dashboard_models.dart';

/// Read-only summary contract for the team dashboard.
/// Replace the demo implementation with a FastAPI dashboard endpoint later.
abstract class DashboardRepository {
  Future<DashboardSummary> getSummary();
}
