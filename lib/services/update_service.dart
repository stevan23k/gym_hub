import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';

class UpdateInfo {
  const UpdateInfo({
    required this.latestVersion,
    required this.url,
    required this.notes,
  });

  final String latestVersion;
  final String url;
  final String notes;
}

class UpdateService {
  static const _repo = 'stevan23k/gym_hub';
  static const releasesUrl =
      'https://api.github.com/repos/$_repo/releases?per_page=10';

  /// Comprueba si hay una versión más nueva en GitHub Releases.
  /// Devuelve null si no hay actualización o si falla la comprobación.
  static Future<UpdateInfo?> checkForUpdate() async {
    try {
      final info = await PackageInfo.fromPlatform();
      final currentName = info.version; // ej. "1.2.0"
      final currentBuild = int.tryParse(info.buildNumber) ?? 0;

      final res = await http
          .get(
            Uri.parse(releasesUrl),
            headers: const {
              'Accept': 'application/vnd.github+json',
              'X-GitHub-Api-Version': '2022-11-28',
            },
          )
          .timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return null;

      final list = (jsonDecode(res.body) as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .where((r) => r['draft'] != true && r['prerelease'] != true)
          .toList();

      // Releases más nuevas que la instalada.
      final newer = <Map<String, dynamic>>[];
      for (final r in list) {
        final tag = (r['tag_name'] as String? ?? '').trim();
        if (_isNewer(tag, currentName, currentBuild)) newer.add(r);
      }
      if (newer.isEmpty) return null;

      // Ordenar de más antigua a más nueva para mostrar el paquete de cambios.
      newer.sort(
        (a, b) => _cmpTag(
          (a['tag_name'] as String? ?? ''),
          (b['tag_name'] as String? ?? ''),
        ),
      );

      final latest = newer.last;
      final latestTag = (latest['tag_name'] as String? ?? '').trim();
      final url =
          (latest['html_url'] as String?) ??
          'https://github.com/$_repo/releases/latest';

      final notes = newer
          .map((r) {
            final body = (r['body'] as String? ?? '').trim();
            return body;
          })
          .where((body) => body.isNotEmpty)
          .join('\n\n');

      return UpdateInfo(latestVersion: latestTag, url: url, notes: notes);
    } catch (e) {
      debugPrint('No se pudo comprobar actualizaciones: $e');
      return null;
    }
  }

  static bool _isNewer(String tag, String currentVersion, int currentBuild) {
    final parsed = _parseVersion(tag);
    if (parsed == null) return false;
    final current = (v: _parseNums(currentVersion), build: currentBuild);
    return _cmp(parsed, current) > 0;
  }

  static int _cmpTag(String a, String b) {
    final pa = _parseVersion(a) ?? (v: const [0, 0, 0], build: 0);
    final pb = _parseVersion(b) ?? (v: const [0, 0, 0], build: 0);
    return _cmp(pa, pb);
  }

  static ({List<int> v, int build})? _parseVersion(String raw) {
    var s = raw.trim();
    if (s.startsWith('v') || s.startsWith('V')) s = s.substring(1);
    final parts = s.split('+');
    final name = parts[0];
    final build = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    final nums = _parseNums(name);
    if (nums.isEmpty) return null;
    return (v: nums, build: build);
  }

  static List<int> _parseNums(String name) {
    return name
        .split('.')
        .map((e) => int.tryParse(e.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0)
        .toList();
  }

  static int _cmp(({List<int> v, int build}) a, ({List<int> v, int build}) b) {
    for (var i = 0; i < 3; i++) {
      final ai = i < a.v.length ? a.v[i] : 0;
      final bi = i < b.v.length ? b.v[i] : 0;
      if (ai != bi) return ai.compareTo(bi);
    }
    return a.build.compareTo(b.build);
  }
}
