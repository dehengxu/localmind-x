import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../l10n/app_localizations.dart';
import '../data/open_source_licenses.dart';
import 'components/open_source_license_tile.dart';

/// The attribution page required by App Review 5.2.1 and by the MIT licence
/// of the upstream project: it names every component the app is built on and
/// links to its licence text.
class OpenSourceLicensesScreen extends StatelessWidget {
  const OpenSourceLicensesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: const OpenSourceLicensesBackButton(),
        title: Text(l10n.open_source_licenses),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            l10n.open_source_licenses_intro,
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          for (final license in openSourceLicenses) ...[
            OpenSourceLicenseTile(license: license),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

/// Back control of the licence page — the app shell keeps its own back
/// policy, so the button pops the nested navigator.
class OpenSourceLicensesBackButton extends StatelessWidget {
  const OpenSourceLicensesBackButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: MaterialLocalizations.of(context).backButtonTooltip,
    onPressed: () => Navigator.maybePop(context),
    icon: const HugeIcon(icon: HugeIcons.strokeRoundedArrowLeft01),
  );
}
