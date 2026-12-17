import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/store_settings.dart';

class StoreSettingsService {
  StoreSettingsService({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> get _docRef =>
      _db.collection('settings').doc('store');

  Stream<StoreSettings> streamSettings() {
    return _docRef.snapshots().map(StoreSettings.fromFirestore);
  }

  Future<void> saveSettings(StoreSettings settings) async {
    await _docRef.set(settings.toFirestore(), SetOptions(merge: true));
  }
}
