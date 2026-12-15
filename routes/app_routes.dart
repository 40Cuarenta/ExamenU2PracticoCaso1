import '../models/auth_models.dart';

class AppRoutes {
  static const String code = '/';
  static const String biometric = '/biometric';
  static const String home = '/home';
}

class BiometricRouteArgs {
  const BiometricRouteArgs({
    required this.codeValidatedAt,
    required this.stepTitle,
  });

  final DateTime codeValidatedAt;
  final String stepTitle;
}

class HomeRouteArgs {
  const HomeRouteArgs({
    required this.sessionSummary,
  });

  final SessionSummary sessionSummary;
}
