import 'package:dio/dio.dart';

/// Semantic version comparison for OpenKoin releases (e.g. "1.2.0" vs "1.1.9").
bool isVersionNewer({
  required String currentVersion,
  required int currentBuild,
  required String latestVersion,
  int latestBuild = 0,
}) {
  List<int> parse(String v) => v
      .replaceFirst(RegExp(r'^v'), '')
      .split('+')
      .first
      .split('.')
      .map((s) => int.tryParse(s) ?? 0)
      .toList();

  final cur = parse(currentVersion);
  final lat = parse(latestVersion);
  for (var i = 0; i < 3; i++) {
    final c = i < cur.length ? cur[i] : 0;
    final l = i < lat.length ? lat[i] : 0;
    if (l != c) return l > c;
  }
  return latestBuild > currentBuild;
}

class ReleaseInfo {
  const ReleaseInfo({
    required this.version,
    required this.buildNumber,
    required this.apkUrl,
    required this.notes,
  });

  final String version;
  final int buildNumber;
  final String apkUrl;
  final String notes;
}

/// Optional, user-triggered release client powered by `dio`.
/// Core app stays 100% offline — this only runs when the user taps "Check for Updates".
class ReleaseUpdateClient {
  ReleaseUpdateClient({Dio? dio}) : _dio = dio ?? Dio();

  final Dio _dio;

  Future<ReleaseInfo?> fetchLatestFromGitHub({
    required String owner,
    required String repo,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      'https://api.github.com/repos/$owner/$repo/releases/latest',
      options: Options(headers: {'Accept': 'application/vnd.github+json'}),
    );
    final data = response.data;
    if (data == null) return null;

    final tag = (data['tag_name'] as String? ?? '').replaceFirst('v', '');
    final body = data['body'] as String? ?? '';
    final assets = (data['assets'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>();
    final apk = assets.firstWhere(
      (a) => (a['name'] as String? ?? '').endsWith('.apk'),
      orElse: () => <String, dynamic>{},
    );
    final apkUrl = apk['browser_download_url'] as String? ?? '';
    final name = apk['name'] as String? ?? '';
    final buildMatch = RegExp(r'\+(\d+)').firstMatch(name);
    final buildNum =
        buildMatch != null ? (int.tryParse(buildMatch.group(1)!) ?? 0) : 0;

    if (tag.isEmpty || apkUrl.isEmpty) return null;
    return ReleaseInfo(
      version: tag,
      buildNumber: buildNum,
      apkUrl: apkUrl,
      notes: body,
    );
  }

  Future<void> downloadApk({
    required String url,
    required String savePath,
    required CancelToken cancelToken,
    required void Function(int received, int total) onProgress,
  }) async {
    await _dio.download(
      url,
      savePath,
      cancelToken: cancelToken,
      onReceiveProgress: onProgress,
    );
  }
}
