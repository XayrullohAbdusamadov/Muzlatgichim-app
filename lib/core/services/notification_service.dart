import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../../data/models/ingredient_model.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static bool _initialized = false;

  static Future<void> init() async {
    if (_initialized || kIsWeb) return;

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    try {
      await _notificationsPlugin.initialize(settings: initSettings);
      _initialized = true;
    } catch (e) {
      debugPrint("NotificationService init error: $e");
    }
  }

  static Future<void> checkAndNotifyExpiringItems(List<IngredientModel> items) async {
    if (kIsWeb) return;
    if (!_initialized) await init();

    final urgentItems = items.where((e) => e.freshnessStatus == FreshnessStatus.urgent).toList();
    final useSoonItems = items.where((e) => e.freshnessStatus == FreshnessStatus.useSoon).toList();

    if (urgentItems.isNotEmpty) {
      final names = urgentItems.map((e) => e.name).join(', ');
      await showNotification(
        id: 101,
        title: '🚨 Muddati tugayotgan mahsulotlar!',
        body: '$names mahsulotlarining saqlash muddati bugun tugaydi. Ularni darhol taomda ishlatishingiz kerak!',
      );
    } else if (useSoonItems.isNotEmpty) {
      final names = useSoonItems.map((e) => e.name).join(', ');
      await showNotification(
        id: 102,
        title: '⚠️ Tez orada ishlatish tavsiya etiladi',
        body: '$names saqlash muddati tugashiga 2 kun qoldi.',
      );
    }
  }

  static Future<void> showNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    if (kIsWeb) return;
    try {
      const androidDetails = AndroidNotificationDetails(
        'pantry_pulse_expiration',
        'Expiration Radar Ogohlantirishlari',
        channelDescription: 'Mahsulotlar saqlash muddati haqida bildirishnomalar',
        importance: Importance.high,
        priority: Priority.high,
      );

      const iosDetails = DarwinNotificationDetails();

      const details = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      await _notificationsPlugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: details,
      );
    } catch (e) {
      debugPrint("NotificationService showNotification error: $e");
    }
  }
}
