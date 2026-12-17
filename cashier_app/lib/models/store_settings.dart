import 'package:cloud_firestore/cloud_firestore.dart';

/// Identitas toko ATK yang tampil di Beranda dan Struk Digital.
class StoreSettings {
  final String storeName;
  final String address;
  final String phone;
  final String receiptFooter;

  const StoreSettings({
    this.storeName = 'Toko ATK',
    this.address = '',
    this.phone = '',
    this.receiptFooter = 'Terima kasih telah berbelanja',
  });

  factory StoreSettings.fromMap(Map<String, dynamic>? data) {
    if (data == null) return const StoreSettings();
    final name = (data['storeName'] as String?)?.trim();
    final footer = (data['receiptFooter'] as String?)?.trim();
    return StoreSettings(
      storeName: (name == null || name.isEmpty) ? 'Toko ATK' : name,
      address: (data['address'] as String? ?? '').trim(),
      phone: (data['phone'] as String? ?? '').trim(),
      receiptFooter: (footer == null || footer.isEmpty)
          ? 'Terima kasih telah berbelanja'
          : footer,
    );
  }

  factory StoreSettings.fromFirestore(DocumentSnapshot doc) {
    return StoreSettings.fromMap(doc.data() as Map<String, dynamic>?);
  }

  Map<String, dynamic> toFirestore() {
    return {
      'storeName': storeName.trim().isEmpty ? 'Toko ATK' : storeName.trim(),
      'address': address.trim(),
      'phone': phone.trim(),
      'receiptFooter': receiptFooter.trim().isEmpty
          ? 'Terima kasih telah berbelanja'
          : receiptFooter.trim(),
    };
  }

  StoreSettings copyWith({
    String? storeName,
    String? address,
    String? phone,
    String? receiptFooter,
  }) {
    return StoreSettings(
      storeName: storeName ?? this.storeName,
      address: address ?? this.address,
      phone: phone ?? this.phone,
      receiptFooter: receiptFooter ?? this.receiptFooter,
    );
  }
}
