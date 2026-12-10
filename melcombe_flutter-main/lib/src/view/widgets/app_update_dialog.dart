import 'package:flutter/material.dart';
import 'package:melcombe/src/service/remote_config/remote_config_service.dart';
import 'package:url_launcher/url_launcher.dart';

// Replace with your actual store URLs
const _androidStoreUrl = 'https://play.google.com/store/apps/details?id=com.streamit.app/';
const _iosStoreUrl = 'https://apps.apple.com/gb/app/melcombe/id6759825587/';

Future<void> showAppUpdateDialog(
  BuildContext context,
  AppUpdateInfo info,
) async {
  final isCritical = info.state == UpdateState.critical;

  await showDialog<void>(
    context: context,
    barrierDismissible: !isCritical,
    builder: (_) => _AppUpdateDialog(info: info, isCritical: isCritical),
  );
}

class _AppUpdateDialog extends StatelessWidget {
  final AppUpdateInfo info;
  final bool isCritical;

  const _AppUpdateDialog({required this.info, required this.isCritical});

  Future<void> _openStore(BuildContext context) async {
    final isIos = Theme.of(context).platform == TargetPlatform.iOS;
    final uri = Uri.parse(isIos ? _iosStoreUrl : _androidStoreUrl);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final actionColor =
        isCritical ? colorScheme.error : colorScheme.primary;
    final onActionColor =
        isCritical ? colorScheme.onError : colorScheme.onPrimary;

    return PopScope(
      canPop: !isCritical,
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 320),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(
                    isCritical
                        ? Icons.system_update_alt
                        : Icons.update_outlined,
                    color: actionColor,
                    size: 28,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      isCritical ? 'Update Required' : 'Update Available',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                isCritical
                    ? 'A critical update (v${info.remoteVersion}) is required to continue using this app. Please update now.'
                    : 'A new version (v${info.remoteVersion}) is available. We recommend updating for the best experience.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 24),
              Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton(
                      onPressed: () => _openStore(context),
                      style: FilledButton.styleFrom(
                        backgroundColor: actionColor,
                        foregroundColor: onActionColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        'Update Now',
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  if (!isCritical) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: colorScheme.onSurfaceVariant,
                          side: BorderSide(color: colorScheme.outline),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          'Later',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
