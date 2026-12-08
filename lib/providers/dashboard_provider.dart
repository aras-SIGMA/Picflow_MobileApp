import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/dashboard_model.dart';
import '../services/user_service.dart';

final dashboardProvider = FutureProvider.family<DashboardModel, String>((
  ref,
  period,
) async {
  final userService = ref.watch(userServiceProvider);
  return userService.getDashboard(period: period);
});
