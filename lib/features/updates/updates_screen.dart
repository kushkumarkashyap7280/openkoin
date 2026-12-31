import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../../core/theme/openkoin_theme.dart';
import '../../domain/updater_service.dart';
import '../../shared/widgets/glass_widgets.dart';

class UpdatesScreen extends StatefulWidget {
  const UpdatesScreen({super.key});

  @override
  State<UpdatesScreen> createState() => _UpdatesScreenState();
}

class _UpdatesScreenState extends State<UpdatesScreen> {
  final _client = ReleaseUpdateClient();
  String _currentVersion = '0.0.1';
  int _currentBuild = 1;
  bool _checking = false;
  bool _downloading = false;
  double _progress = 0;
  String? _status;
  bool _upToDate = false;
  ReleaseInfo? _available;
  CancelToken? _cancelToken;

  @override
  void initState() {
    super.initState();
    _loadPackageInfo();
  }

  Future<void> _loadPackageInfo() async {
    final info = await PackageInfo.fromPlatform();
    if (!mounted) return;
    setState(() {
      _currentVersion = info.version;
      _currentBuild = int.tryParse(info.buildNumber) ?? 1;
    });
  }

  Future<void> _checkUpdates() async {
    setState(() {
      _checking = true;
      _status = null;
      _available = null;
      _upToDate = false;
    });
    try {
      final info = await _client.fetchLatestFromGitHub(
        owner: 'kushkumarkashyap7280',
        repo: 'openkoin',
      );
      if (!mounted) return;
      if (info == null) {
        setState(() {
          _upToDate = true;
          _status = 'You are up to date (or no release published yet).';
        });
      } else if (isVersionNewer(
        currentVersion: _currentVersion,
        currentBuild: _currentBuild,
        latestVersion: info.version,
        latestBuild: info.buildNumber,
      )) {
        setState(() {
          _available = info;
          _status = 'OpenKoin v${info.version} is ready to download.';
        });
      } else {
        setState(() {
          _upToDate = true;
          _status = 'OpenKoin v$_currentVersion is the latest version.';
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _status =
          'No internet connection right now. The app continues working 100% offline.');
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _downloadAndInstall() async {
    final release = _available;
    if (release == null) return;
    final token = CancelToken();
    setState(() {
      _downloading = true;
      _progress = 0;
      _cancelToken = token;
      _status = 'Downloading OpenKoin v${release.version}...';
    });
    try {
      final dir = await getTemporaryDirectory();
      final savePath = p.join(
        dir.path,
        'openkoin-v${release.version}+${release.buildNumber}.apk',
      );
      await _client.downloadApk(
        url: release.apkUrl,
        savePath: savePath,
        cancelToken: token,
        onProgress: (received, total) {
          if (total > 0 && mounted) {
            setState(() => _progress = received / total);
          }
        },
      );
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _status = 'Download complete — opening Android installer...';
      });
      await OpenFilex.open(savePath);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _status =
            token.isCancelled ? 'Download cancelled.' : 'Download failed.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.koinTheme;
    final cardColor =
        (_available != null || _upToDate) ? t.pastelMint : Colors.white;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 120),
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(30),
            border: cardColor == Colors.white
                ? Border.all(color: t.glassBorder)
                : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: t.inkStrong,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.system_update_rounded,
                      color: t.onInk,
                      size: 21,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'App Updates',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'Installed: v$_currentVersion (Build $_currentBuild)',
                          style: TextStyle(
                            fontSize: 12,
                            color: t.textMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Checks GitHub Releases only when you tap the button below. Updating keeps your local database and receipts.',
                style: TextStyle(fontSize: 12.5, color: t.textMuted, height: 1.45),
              ),
              const SizedBox(height: 16),
              if (_downloading) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: _progress,
                    minHeight: 10,
                    backgroundColor: t.trackColor,
                    valueColor: AlwaysStoppedAnimation<Color>(t.inkStrong),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${(_progress * 100).round()}%',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    TextButton(
                      onPressed: () => _cancelToken?.cancel(),
                      child: Text('Cancel', style: TextStyle(color: t.negative)),
                    ),
                  ],
                ),
              ] else if (_available != null) ...[
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: t.inkStrong,
                      foregroundColor: t.onInk,
                      minimumSize: const Size(0, 50),
                      shape: const StadiumBorder(),
                    ),
                    onPressed: _downloadAndInstall,
                    icon: const Icon(Icons.download_rounded, size: 18),
                    label: Text(
                      'Download v${_available!.version}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ] else
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: t.inkStrong,
                      foregroundColor: t.onInk,
                      minimumSize: const Size(0, 50),
                      shape: const StadiumBorder(),
                    ),
                    onPressed: _checking ? null : _checkUpdates,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: Text(
                      _checking ? 'Checking...' : 'Check for Updates',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              if (_status != null) ...[
                const SizedBox(height: 12),
                Text(
                  _status!,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: t.onHero.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (_available != null && _available!.notes.trim().isNotEmpty) ...[
          const SizedBox(height: 12),
          GlassCard(
            borderRadius: 24,
            strong: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "What's New in v${_available!.version}",
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _available!.notes
                      .replaceAll(RegExp(r'^#{1,3}\s*', multiLine: true), '')
                      .replaceAll('**', '')
                      .replaceAll('`', '')
                      .trim(),
                  style: TextStyle(
                    fontSize: 12.5,
                    color: t.textMuted,
                    height: 1.48,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
