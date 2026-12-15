import 'package:flutter_local_notifications/flutter_local_notifications.dart';

abstract class LocalNotificationService {
  static const String loginSuccessTitle = 'Control de Acceso';
  static const String loginSuccessBody =
      'Inicio de sesión exitoso. Bienvenido a la aplicación';

  Future<void> initialize();
  Future<void> requestPermission();
  Future<bool> showLoginSuccessNotification();
}

class FlutterLocalNotificationService implements LocalNotificationService {
  FlutterLocalNotificationService({
    FlutterLocalNotificationsPlugin? plugin,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  static const String _channelId = 'control_acceso_sesion_v2';
  static const String _channelName = 'Inicio de sesión';
  static const String _channelDescription =
      'Notificaciones locales de acceso exitoso.';

  @override
  Future<void> initialize() async {
    if (_initialized) return;
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('ic_stat_lock'),
    );
    await _plugin.initialize(settings: settings);

    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        _channelId,
        _channelName,
        description: _channelDescription,
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
      ),
    );
    _initialized = true;
  }

  @override
  Future<void> requestPermission() async {
    try {
      await initialize();
      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await androidPlugin?.requestNotificationsPermission();
    } catch (_) {
      // En entornos sin Android (pruebas) no se requiere permiso nativo.
    }
  }

  @override
  Future<bool> showLoginSuccessNotification() async {
    try {
      await initialize();
      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final enabled = await androidPlugin?.areNotificationsEnabled();
      if (enabled == false) {
        await androidPlugin?.requestNotificationsPermission();
      }

      await _plugin.show(
        id: 1001,
        title: LocalNotificationService.loginSuccessTitle,
        body: LocalNotificationService.loginSuccessBody,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            _channelName,
            channelDescription: _channelDescription,
            importance: Importance.max,
            priority: Priority.max,
            visibility: NotificationVisibility.public,
            ticker: LocalNotificationService.loginSuccessTitle,
            icon: 'ic_stat_lock',
            playSound: true,
            enableVibration: true,
          ),
        ),
      );
      return true;
    } catch (_) {
      return false;
    }
  }
}
