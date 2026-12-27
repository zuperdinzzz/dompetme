import 'dart:convert';
import 'package:http/http.dart' as http;
import '../database/db_helper.dart';

class SyncClient {
  static Future<String> syncWithAndroidHost({
    required String hostAddress,
    required String token,
  }) async {
    final cleanHost = hostAddress.replaceAll('http://', '').replaceAll('/', '');
    final uri = Uri.parse('http://$cleanHost/api/sync');
    final localData = await DbHelper.instance.exportAllForSync();

    final response = await http
        .post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'x-dompetme-token': token,
          },
          body: jsonEncode(localData),
        )
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      throw Exception('Gagal sync (${response.statusCode}): ${response.body}');
    }

    final mergedFromHost = jsonDecode(response.body) as Map<String, dynamic>;
    await DbHelper.instance.mergeSyncData(mergedFromHost);
    return 'Sinkronisasi 2 arah berhasil!';
  }
}
