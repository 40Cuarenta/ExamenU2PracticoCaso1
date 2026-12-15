import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'routes/app_routes.dart';
import 'services/access_code_storage_service.dart';
import 'services/biometric_auth_service.dart';
import 'services/local_notification_service.dart';
import 'theme/app_theme.dart';
import 'viewmodels/auth_viewmodel.dart';
import 'views/access_code_view.dart';
import 'views/biometric_verification_view.dart';
import 'views/home_view.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: AppColors.background,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  final authViewModel = AuthViewModel(
    storage: SharedPreferencesAccessCodeStorage(),
    biometricService: LocalBiometricAuthService(),
    notificationService: FlutterLocalNotificationService(),
  );
  await authViewModel.initialize();

  runApp(ControlAccesoApp(authViewModel: authViewModel));
}

class ControlAccesoApp extends StatelessWidget {
  const ControlAccesoApp({super.key, required this.authViewModel});

  final AuthViewModel authViewModel;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AuthViewModel>.value(
      value: authViewModel,
      child: MaterialApp(
        title: 'Control de Acceso',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.build(),
        initialRoute: AppRoutes.code,
        onGenerateRoute: _onGenerateRoute,
      ),
    );
  }

  Route<dynamic> _onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case AppRoutes.biometric:
        final args =
            settings.arguments as BiometricRouteArgs? ??
            BiometricRouteArgs(
              codeValidatedAt: DateTime.now(),
              stepTitle: 'Verificación facial',
            );
        return MaterialPageRoute<dynamic>(
          settings: settings,
          builder: (_) => BiometricVerificationView(args: args),
        );
      case AppRoutes.home:
        final args = settings.arguments as HomeRouteArgs?;
        return MaterialPageRoute<dynamic>(
          settings: settings,
          builder: (_) => HomeView(args: args),
        );
      case AppRoutes.code:
      default:
        return MaterialPageRoute<dynamic>(
          settings: settings,
          builder: (_) => const AccessCodeView(),
        );
    }
  }
}
