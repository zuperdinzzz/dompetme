import 'dart:convert';
import 'dart:io';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_router/shelf_router.dart' as shelf_router;
import 'package:uuid/uuid.dart';
import '../database/db_helper.dart';
import '../models/finance_models.dart';
import '../utils/quick_parser.dart';

class SelfHostServer {
  SelfHostServer._();
  static final SelfHostServer instance = SelfHostServer._();

  HttpServer? _server;
  String _token = '';
  int _port = 8088;

  bool get isRunning => _server != null;
  int get port => _port;
  String get token => _token;

  Future<List<String>> getLocalIps() async {
    final ips = <String>[];
    try {
      for (final iface in await NetworkInterface.list(type: InternetAddressType.IPv4, includeLoopback: false)) {
        for (final addr in iface.addresses) {
          ips.add(addr.address);
        }
      }
    } catch (_) {}
    return ips;
  }

  Future<void> start({int port = 8088, String? token}) async {
    if (_server != null) return;
    _port = port;
    _token = (token != null && token.trim().isNotEmpty)
        ? token.trim()
        : await DbHelper.instance.getOrCreateSelfHostToken();
    final router = shelf_router.Router();

    router.get('/', (Request req) async {
      final wallets = await DbHelper.instance.getWallets();
      final gold = await DbHelper.instance.getGoldHoldings();
      final debts = await DbHelper.instance.getDebts();
      final txs = await DbHelper.instance.getTransactions();

      final wTotal = wallets.fold<double>(0, (s, w) => s + w.currentBalance);
      final gTotal = gold.fold<double>(0, (s, g) => s + g.currentValue);
      final rTotal = debts.where((d) => d.kind == 'receivable').fold<double>(0, (s, d) => s + d.remaining);
      final dTotal = debts.where((d) => d.kind == 'debt').fold<double>(0, (s, d) => s + d.remaining);
      final netWorth = wTotal + gTotal + rTotal - dTotal;

      final wRows = wallets.map((w) => '<li><b>${w.name}</b> (${w.type}): Rp ${w.currentBalance.toStringAsFixed(0)}</li>').join('');
      final txRows = txs.take(25).map((t) => '<tr><td>${t.date.substring(0, 10)}</td><td>${t.type}</td><td>${t.note}</td><td>Rp ${t.amount.toStringAsFixed(0)}</td></tr>').join('');

      return Response.ok('''<!DOCTYPE html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>DompetMe Self-Host</title>
<style>body{font-family:system-ui,sans-serif;max-width:780px;margin:24px auto;padding:0 16px;background:#0f172a;color:#e2e8f0}.card{background:#1e293b;padding:16px;border-radius:12px;margin-bottom:16px}table{width:100%;border-collapse:collapse}td,th{padding:8px;border-bottom:1px solid #334155;text-align:left}a{color:#2dd4bf}</style></head>
<body><h2>DompetMe Self-Hosted Server</h2><p>GitHub: <a href="https://github.com/zuperdinzzz/dompetme">github.com/zuperdinzzz/dompetme</a></p>
<div class="card"><h3>Net Worth: Rp ${netWorth.toStringAsFixed(0)}</h3><p>Dompet: Rp ${wTotal.toStringAsFixed(0)} | Emas: Rp ${gTotal.toStringAsFixed(0)}</p><ul>$wRows</ul></div>
<div class="card"><h3>25 Transaksi Terbaru</h3><table><tr><th>Tanggal</th><th>Tipe</th><th>Catatan</th><th>Nominal</th></tr>$txRows</table></div></body></html>''',
          headers: {'content-type': 'text/html; charset=utf-8'});
    });

    router.get('/api/ping', (Request req) => Response.ok(jsonEncode({'status': 'ok', 'app': 'DompetMe', 'repo': 'https://github.com/zuperdinzzz/dompetme'}), headers: {'content-type': 'application/json'}));

    router.post('/api/quick', (Request req) async {
      if (!_ok(req)) return Response.forbidden('Token tidak valid');
      final body = jsonDecode(await req.readAsString()) as Map<String, dynamic>;
      final wallets = await DbHelper.instance.getWallets();
      final parsed = QuickParser.parse((body['text'] ?? '').toString(), await DbHelper.instance.getCategories());
      if (parsed == null || wallets.isEmpty) return Response.badRequest(body: 'Format tidak dikenali');
      final now = DateTime.now().toUtc().toIso8601String();
      await DbHelper.instance.upsertTransaction(TransactionItem(id: const Uuid().v4(), walletId: wallets.first.id, categoryId: parsed.categoryId, type: parsed.type, amount: parsed.amount, note: parsed.note, date: now, updatedAt: now));
      return Response.ok(jsonEncode({'saved': true, 'amount': parsed.amount}), headers: {'content-type': 'application/json'});
    });

    router.get('/api/sync', (Request req) async => _ok(req) ? Response.ok(jsonEncode(await DbHelper.instance.exportAllForSync()), headers: {'content-type': 'application/json'}) : Response.forbidden('Token tidak valid'));
    router.post('/api/sync', (Request req) async {
      if (!_ok(req)) return Response.forbidden('Token tidak valid');
      await DbHelper.instance.mergeSyncData(jsonDecode(await req.readAsString()) as Map<String, dynamic>);
      return Response.ok(jsonEncode(await DbHelper.instance.exportAllForSync()), headers: {'content-type': 'application/json'});
    });

    _server = await shelf_io.serve(const Pipeline().addMiddleware(logRequests()).addHandler(router.call), InternetAddress.anyIPv4, _port);
  }

  bool _ok(Request req) => _token.isNotEmpty && req.headers['x-dompetme-token'] == _token;
  Future<void> stop() async { await _server?.close(force: true); _server = null; }
}
