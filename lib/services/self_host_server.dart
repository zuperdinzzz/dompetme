import 'dart:convert';
import 'dart:io';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_router/shelf_router.dart' as shelf_router;
import '../database/db_helper.dart';

class SelfHostServer {
  SelfHostServer._();
  static final SelfHostServer instance = SelfHostServer._();

  HttpServer? _server;
  String _token = 'dompetme123';
  int _port = 8088;

  bool get isRunning => _server != null;
  int get port => _port;
  String get token => _token;

  Future<List<String>> getLocalIps() async {
    final ips = <String>[];
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
      );
      for (final iface in interfaces) {
        for (final addr in iface.addresses) {
          ips.add(addr.address);
        }
      }
    } catch (_) {}
    return ips;
  }

  Future<void> start({int port = 8088, String token = 'dompetme123'}) async {
    if (_server != null) return;
    _port = port;
    _token = token;

    final router = shelf_router.Router();

    router.get('/', (Request req) async {
      final wallets = await DbHelper.instance.getWallets();
      final txs = await DbHelper.instance.getTransactions();
      final total = wallets.fold<double>(0, (s, w) => s + w.currentBalance);

      final walletRows = wallets
          .map((w) => '<li><b>${w.name}</b> (${w.type}): Rp ${w.currentBalance.toStringAsFixed(0)}</li>')
          .join('');
      final txRows = txs.take(20).map((t) {
        final sign = t.type == 'income' ? '+' : (t.type == 'expense' ? '-' : '⇄');
        return '<tr><td>${t.date.substring(0, 10)}</td><td>${t.type}</td><td>${t.note}</td><td>$sign Rp ${t.amount.toStringAsFixed(0)}</td></tr>';
      }).join('');

      final html = '''
<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
  <title>DompetMe Self-Host</title>
  <style>
    body{font-family:system-ui,sans-serif;max-width:720px;margin:24px auto;padding:0 16px;background:#0f172a;color:#e2e8f0}
    .card{background:#1e293b;padding:16px;border-radius:12px;margin-bottom:16px}
    table{width:100%;border-collapse:collapse} td,th{padding:8px;border-bottom:1px solid #334155;text-align:left}
  </style>
</head>
<body>
  <h2>DompetMe Self-Hosted Server</h2>
  <div class="card"><h3>Total Saldo: Rp ${total.toStringAsFixed(0)}</h3><ul>$walletRows</ul></div>
  <div class="card"><h3>20 Transaksi Terbaru</h3><table><tr><th>Tanggal</th><th>Tipe</th><th>Catatan</th><th>Nominal</th></tr>$txRows</table></div>
</body>
</html>''';
      return Response.ok(html, headers: {'content-type': 'text/html; charset=utf-8'});
    });

    router.get('/api/ping', (Request req) {
      return Response.ok(
        jsonEncode({'status': 'ok', 'app': 'DompetMe Self-Host'}),
        headers: {'content-type': 'application/json'},
      );
    });

    router.get('/api/sync', (Request req) async {
      if (!_isAuthorized(req)) return Response.forbidden('Token tidak valid');
      final data = await DbHelper.instance.exportAllForSync();
      return Response.ok(jsonEncode(data), headers: {'content-type': 'application/json'});
    });

    router.post('/api/sync', (Request req) async {
      if (!_isAuthorized(req)) return Response.forbidden('Token tidak valid');
      final body = await req.readAsString();
      final remoteData = jsonDecode(body) as Map<String, dynamic>;
      await DbHelper.instance.mergeSyncData(remoteData);
      final merged = await DbHelper.instance.exportAllForSync();
      return Response.ok(jsonEncode(merged), headers: {'content-type': 'application/json'});
    });

    final handler = const Pipeline().addMiddleware(logRequests()).addHandler(router.call);
    _server = await shelf_io.serve(handler, InternetAddress.anyIPv4, _port);
  }

  bool _isAuthorized(Request req) {
    if (_token.isEmpty) return true;
    return req.headers['x-dompetme-token'] == _token;
  }

  Future<void> stop() async {
    await _server?.close(force: true);
    _server = null;
  }
}
