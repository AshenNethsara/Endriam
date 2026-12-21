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

class _AppUpdateCardState extends State<AppUpdateCard> with WidgetsBindingObserver {
  DeviceAppInfo? _info;
  UpdateCheckResult? _result;
  PendingApkUpdate? _pendingApk;
  bool _checking = false;
  bool _downloading = false;
  bool _waitingForInstallPermission = false;
  bool _hasInstallPermission = true;
  double _progress = 0;
  String? _statusMessage;
  bool _isError = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadInitialState();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _handleReturnFromSettings();
    }
  }

  Future<void> _loadInitialState() async {
    final info = await widget.service.getDeviceAppInfo();
    final canInstall = await widget.service.canInstallPackages();
    final pending = await widget.service.loadPendingVerifiedApk(info.versionName);
    if (!mounted) return;
    setState(() {
      _info = info;
      _hasInstallPermission = canInstall;
      _pendingApk = pending;
      if (pending != null) {
        _statusMessage = 'Downloaded & verified (${pending.apkName}). Tap Install Ready Update.';
      }
    });
  }

  Future<void> _handleReturnFromSettings() async {
    final canInstall = await widget.service.canInstallPackages();
    if (!mounted) return;
    setState(() => _hasInstallPermission = canInstall);

    if (_waitingForInstallPermission && canInstall) {
      _waitingForInstallPermission = false;
      if (_pendingApk != null) {
        await _triggerInstall(_pendingApk!.filePath);
      } else if (_result != null && _result!.hasUpdate && _result!.apkAsset != null) {
        await _downloadAndInstall();
      }
    }
  }

  Future<void> _check() async {
    setState(() {
      _checking = true;
      _isError = false;
      _statusMessage = 'Checking GitHub Releases...';
    });
    try {
      final res = await widget.service.checkForUpdate();
      final canInstall = await widget.service.canInstallPackages();
      final pending = await widget.service.loadPendingVerifiedApk(
        res.currentVersion,
        expectedApkName: res.apkAsset?.name,
      );
      if (!mounted) return;
      setState(() {
        _result = res;
        _hasInstallPermission = canInstall;
        _pendingApk = pending;
        _checking = false;
        if (!res.hasUpdate) {
          _statusMessage = 'You are on the latest version (v${res.currentVersion}).';
        } else if (pending != null &&
            pending.tag == res.latestTag &&
            (res.apkAsset == null || pending.apkName == res.apkAsset!.name)) {
          _statusMessage = '${res.latestTag} (${pending.apkName}) is already verified. Tap Install now.';
        } else if (!canInstall) {
          _statusMessage = 'Update ${res.latestTag} found. Allow "Install unknown apps" first.';
        } else {
          _statusMessage = 'Update available: ${res.latestTag} (${res.apkAsset?.name ?? res.primaryAbi})';
        }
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

  Future<void> _requestPermissionFirst() async {
    _waitingForInstallPermission = true;
    setState(() {
      _isError = false;
      _statusMessage = 'Turn ON "Allow from this source", then come back to Endriam.';
    });
    await widget.service.openInstallPermissionSettings();
  }

  Future<void> _downloadAndInstall() async {
    final res = _result;
    final apk = res?.apkAsset;
    if (res == null || apk == null) return;

    final canInstall = await widget.service.canInstallPackages();
    if (!canInstall) {
      if (mounted) setState(() => _hasInstallPermission = false);
      await _requestPermissionFirst();
      return;
    }

    if (_pendingApk != null &&
        _pendingApk!.tag == res.latestTag &&
        _pendingApk!.apkName == apk.name) {
      await _triggerInstall(_pendingApk!.filePath);
      return;
    }

    setState(() {
      _downloading = true;
      _isError = false;
      _progress = 0;
      _statusMessage = 'Starting download (${apk.name})...';
    });
    try {
      final path = await widget.service.downloadAndVerifyApk(
        releaseTag: res.latestTag,
        apkAsset: apk,
        checksumAsset: res.checksumAsset,
        onProgress: (p, msg) {
          if (mounted) {
            setState(() {
              _progress = p;
              _statusMessage = msg;
            });
          }
        },
      );
      final pending = await widget.service.loadPendingVerifiedApk(
        res.currentVersion,
        expectedApkName: apk.name,
      );
      if (!mounted) return;
      setState(() {
        _pendingApk = pending ??
            PendingApkUpdate(
              tag: res.latestTag,
              apkName: apk.name,
              filePath: path,
              sizeBytes: apk.sizeBytes,
            );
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
        _waitingForInstallPermission = true;
        setState(() {
          _hasInstallPermission = false;
          _statusMessage = 'Allow "Install unknown apps" for Endriam — your downloaded APK is saved.';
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
    final pending = _pendingApk;
    final hasReadyApk = pending != null &&
        (res == null ||
            !res.hasUpdate ||
            (pending.tag == res.latestTag &&
                (res.apkAsset == null || pending.apkName == res.apkAsset!.name)));
    final showUpdateAction = hasReadyApk || (res != null && res.hasUpdate && res.apkAsset != null);

    String primaryActionLabel() {
      if (hasReadyApk) {
        return _hasInstallPermission ? 'Install ${pending.tag}' : 'Allow Install First';
      }
      if (!_hasInstallPermission) {
        return 'Allow Install First';
      }
      return 'Download & Install';
    }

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
            'Checks official AshenNethsara/Endriam releases on demand, selects the matching CPU architecture APK (arm64-v8a / armeabi-v7a), and verifies SHA-256 before installing.',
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
                  const SizedBox(height: 2),
                  Text(
                    'Package: ${res.apkAsset!.name}',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: ec.accent),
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
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  ),
                  onPressed: (_checking || _downloading) ? null : _check,
                  child: Text(
                    _checking ? 'Checking...' : 'Check Updates',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              if (showUpdateAction) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    key: const Key('btn_download_install_update'),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                    ),
                    onPressed: _downloading
                        ? null
                        : () {
                            if (!_hasInstallPermission) {
                              _requestPermissionFirst();
                            } else if (hasReadyApk) {
                              _triggerInstall(pending.filePath);
                            } else {
                              _downloadAndInstall();
                            }
                          },
                    child: Text(
                      primaryActionLabel(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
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
