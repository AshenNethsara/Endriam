import 'package:flutter/material.dart';
import '../../core/services/github_updater_service.dart';
import '../../core/theme/endriam_theme.dart';
import '../../domain/calculators/app_update_calculator.dart';

class AppUpdateCard extends StatefulWidget {
  final GitHubUpdaterService service;
  const AppUpdateCard({super.key, this.service = const GitHubUpdaterService()});

  @override
  State<AppUpdateCard> createState() => _AppUpdateCardState();
}

class _AppUpdateCardState extends State<AppUpdateCard> {
  DeviceAppInfo? _info;
  UpdateCheckResult? _result;
  bool _checking = false;
  bool _downloading = false;
  double _progress = 0;
  String? _statusMessage;
  String? _downloadedPath;
  bool _isError = false;

  @override
  void initState() {
    super.initState();
    _loadDeviceInfo();
  }

  Future<void> _loadDeviceInfo() async {
    final info = await widget.service.getDeviceAppInfo();
    if (mounted) setState(() => _info = info);
  }

  Future<void> _check() async {
    setState(() {
      _checking = true;
      _isError = false;
      _statusMessage = 'Checking GitHub Releases...';
    });
    try {
      final res = await widget.service.checkForUpdate();
      if (!mounted) return;
      setState(() {
        _result = res;
        _checking = false;
        _statusMessage = res.hasUpdate
            ? 'Update available: ${res.latestTag}'
            : 'You are on the latest version (v${res.currentVersion}).';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _checking = false;
        _isError = true;
        _statusMessage = 'Could not check updates. Make sure internet is on ($e)';
      });
    }
  }

  Future<void> _downloadAndInstall() async {
    final apk = _result?.apkAsset;
    if (apk == null) return;
    setState(() {
      _downloading = true;
      _isError = false;
      _progress = 0;
      _statusMessage = 'Starting download...';
    });
    try {
      final path = await widget.service.downloadAndVerifyApk(
        apkAsset: apk,
        checksumAsset: _result?.checksumAsset,
        onProgress: (p, msg) {
          if (mounted) {
            setState(() {
              _progress = p;
              _statusMessage = msg;
            });
          }
        },
      );
      if (!mounted) return;
      setState(() {
        _downloadedPath = path;
        _downloading = false;
      });
      await _triggerInstall(path);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _isError = true;
        _statusMessage = 'Update failed: $e';
      });
    }
  }

  Future<void> _triggerInstall(String path) async {
    try {
      final outcome = await widget.service.installApk(path);
      if (!mounted) return;
      if (outcome == 'needs_permission') {
        setState(() {
          _statusMessage = 'Allow "Install unknown apps" for Endriam, then tap Install Again.';
        });
      } else {
        setState(() {
          _statusMessage = 'Android installer opened.';
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isError = true;
        _statusMessage = 'Could not launch installer: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ec = context.ec;
    final info = _info;
    final res = _result;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ec.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ec.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'In-App Updates (GitHub)',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: ec.textPrimary),
                ),
              ),
              if (info != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: ec.surfaceSoft,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: ec.border),
                  ),
                  child: Text(
                    'v${info.versionName} · ${info.primaryAbi}',
                    style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: ec.textMuted),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Checks official AshenNethsara/Endriam releases only when you tap below. Automatically picks the smallest APK for your device and verifies SHA-256.',
            style: TextStyle(fontSize: 12, color: ec.textMuted, height: 1.35),
          ),
          if (_statusMessage != null) ...[
            const SizedBox(height: 10),
            Text(
              _statusMessage!,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: _isError ? Theme.of(context).colorScheme.error : ec.accent,
              ),
            ),
          ],
          if (_downloading) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: _progress > 0 ? _progress : null,
                minHeight: 6,
                backgroundColor: ec.surfaceSoft,
                valueColor: AlwaysStoppedAnimation(ec.accent),
              ),
            ),
          ],
          if (res != null && res.hasUpdate && res.apkAsset != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: ec.surfaceSoft,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: ec.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${res.releaseTitle} (${AppUpdateCalculator.formatMegabytes(res.apkAsset!.sizeBytes)})',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: ec.textPrimary),
                  ),
                  if (res.releaseNotes.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      res.releaseNotes,
                      maxLines: 5,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11.5, color: ec.textMuted, height: 1.35),
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  key: const Key('btn_check_updates'),
                  onPressed: (_checking || _downloading) ? null : _check,
                  child: Text(_checking ? 'Checking...' : 'Check for Updates'),
                ),
              ),
              if (res != null && res.hasUpdate && res.apkAsset != null) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    key: const Key('btn_download_install_update'),
                    onPressed: _downloading
                        ? null
                        : () {
                            if (_downloadedPath != null) {
                              _triggerInstall(_downloadedPath!);
                            } else {
                              _downloadAndInstall();
                            }
                          },
                    child: Text(_downloadedPath != null ? 'Install Again' : 'Download & Install'),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
