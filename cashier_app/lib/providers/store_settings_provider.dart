import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/store_settings.dart';
import '../services/store_settings_service.dart';

final storeSettingsServiceProvider = Provider<StoreSettingsService>(
  (_) => StoreSettingsService(),
);

final storeSettingsProvider = StreamProvider<StoreSettings>((ref) {
  final service = ref.watch(storeSettingsServiceProvider);
  return service.streamSettings();
});
