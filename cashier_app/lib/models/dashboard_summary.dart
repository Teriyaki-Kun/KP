class Summary {
  const Summary({this.total = 0, this.transaksi = 0});

  final int total;
  final int transaksi;

  factory Summary.fromMap(Map<String, dynamic>? m) => Summary(
        total: (m?['totalPenjualan'] as num?)?.toInt() ?? 0,
        transaksi: (m?['jumlahTransaksi'] as num?)?.toInt() ?? 0,
      );
}
