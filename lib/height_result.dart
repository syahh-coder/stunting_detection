import 'dart:convert';

class HeightResult {
  final double heightCm;
  final String status;

  const HeightResult({
    required this.heightCm,
    required this.status,
  });

  /// Buat dari Map (hasil jsonDecode)
  factory HeightResult.fromMap(Map<String, dynamic> m) {
    return HeightResult(
      heightCm: (m['height_cm'] as num).toDouble(),
      status: (m['status'] as String?) ?? 'Unknown',
    );
  }

  /// Opsional: buat langsung dari string JSON
  factory HeightResult.fromJson(String source) =>
      HeightResult.fromMap(jsonDecode(source) as Map<String, dynamic>);
}
