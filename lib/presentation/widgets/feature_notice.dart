import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/services/remote_config_service.dart';

Future<void> showFeatureNotice(BuildContext context, String title, String key) {
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      scrollable: true,
      icon: Icon(Icons.block, color: Theme.of(context).colorScheme.error),
      title: AppText(title),
      content: AppText(
        context.watch<RemoteConfigService>().featureNotice(key) ??
            'This feature is temporarily unavailable. Please try again later.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const AppText('Close'),
        ),
      ],
    ),
  );
}

class RemoteFeatureGate extends StatelessWidget {
  const RemoteFeatureGate({
    super.key,
    required this.feature,
    required this.child,
  });

  final String feature;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final config = context.watch<RemoteConfigService>();
    if (!config.isFeatureDisabled(feature)) return child;
    return Scaffold(
      appBar: AppBar(title: const AppText('Feature unavailable')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: AppText(
            config.featureNotice(feature) ??
                'This feature is temporarily unavailable. Please try again later.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
