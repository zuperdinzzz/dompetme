import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import '../database/db_helper.dart';
import '../utils/app_strings.dart';

class UpdateInfo {
  final String version;
  final String notes;
  final String downloadUrl;
  final String pageUrl;

  UpdateInfo({
    required this.version,
    required this.notes,
    required this.downloadUrl,
    required this.pageUrl,
  });
}

class UpdateService {
  static const String currentVersion = '1.4.4';
  static const String _repo = 'zuperdinzzz/dompetme';
  static const String _apiUrl = "https:" "//api.github.com/repos/$_repo/releases/latest";
  static const String releasesPage = "https:" "//github.com/$_repo/releases/latest";

  static String _normalize(String v) => v.trim().replaceFirst(RegExp(r'^[vV]'), '').split('-').first;

  static bool isNewer(String remoteTag, String localVersion) {
    final rParts = _normalize(remoteTag).split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final lParts = _normalize(localVersion).split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final maxLen = rParts.length > lParts.length ? rParts.length : lParts.length;
    for (int i = 0; i < maxLen; i++) {
      final r = i < rParts.length ? rParts[i] : 0;
      final l = i < lParts.length ? lParts[i] : 0;
      if (r != l) return r > l;
    }
    return false;
  }

  static Future<UpdateInfo?> checkForUpdate() async {
    try {
      final res = await http.get(
        Uri.parse(_apiUrl),
        headers: {
          'Accept': 'application/vnd.github+json',
          'User-Agent': 'DompetMe-App/$currentVersion',
        },
      ).timeout(const Duration(seconds: 8));

      if (res.statusCode != 200) return null;
      final json = jsonDecode(res.body) as Map<String, dynamic>;
      final tag = (json['tag_name'] ?? '').toString();
      if (tag.isEmpty || !isNewer(tag, currentVersion)) return null;

      final pageUrl = (json['html_url'] ?? releasesPage).toString();
      final notes = (json['body'] ?? '').toString().trim();
      String downloadUrl = pageUrl;

      final assets = (json['assets'] as List? ?? []);
      for (final raw in assets) {
        final a = Map<String, dynamic>.from(raw as Map);
        final name = (a['name'] ?? '').toString().toLowerCase();
        final url = (a['browser_download_url'] ?? '').toString();
        if (url.isEmpty) continue;
        if (Platform.isAndroid && name.endsWith('.apk')) {
          downloadUrl = url;
          break;
        } else if (Platform.isWindows && name.contains('windows') && name.endsWith('.zip')) {
          downloadUrl = url;
          break;
        } else if (Platform.isLinux && name.contains('linux') && name.endsWith('.tar.gz')) {
          downloadUrl = url;
          break;
        }
      }

      return UpdateInfo(
        version: _normalize(tag),
        notes: notes,
        downloadUrl: downloadUrl,
        pageUrl: pageUrl,
      );
    } catch (_) {
      return null;
    }
  }

  static Future<void> showUpdateDialog(BuildContext context, String lang, UpdateInfo info) async {
    final t = (String k) => L10n.t(lang, k);
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(children: [
          Icon(Icons.system_update_alt, color: Theme.of(ctx).colorScheme.primary),
          const SizedBox(width: 10),
          Expanded(child: Text(t('update_available'))),
        ]),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Theme.of(ctx).colorScheme.primaryContainer.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'v$currentVersion  →  v${info.version}',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontFamily: 'monospace'),
                  textAlign: TextAlign.center,
                ),
              ),
              if (info.notes.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(info.notes.length > 320 ? '${info.notes.substring(0, 320)}...' : info.notes,
                    style: const TextStyle(fontSize: 13)),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await DbHelper.instance.setSetting('skipped_update_version', info.version);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(t('skip_version')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(t('later')),
          ),
          FilledButton.icon(
            onPressed: () async {
              Navigator.pop(ctx);
              await launchUrl(Uri.parse(info.downloadUrl), mode: LaunchMode.externalApplication);
            },
            icon: const Icon(Icons.download, size: 18),
            label: Text(t('download_update')),
          ),
        ],
      ),
    );
  }
}
