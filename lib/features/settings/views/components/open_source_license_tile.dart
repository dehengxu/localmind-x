import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../l10n/app_localizations.dart';
import '../../data/models/open_source_license.dart';

/// One row of the open-source licence list: the component, the licence it
/// ships under, its copyright notice and links to both the repository and
/// the full licence text.
class OpenSourceLicenseTile extends StatelessWidget {
  const OpenSourceLicenseTile({super.key, required this.license});

  final OpenSourceLicense license;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = ShadTheme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: scheme.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.border.withValues(alpha: 0.9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(license.name, style: theme.textTheme.titleMedium),
              ),
              const SizedBox(width: 12),
              Text(
                license.licenseName,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: scheme.mutedForeground,
                ),
              ),
            ],
          ),
          if (license.copyright != null) ...[
            const SizedBox(height: 2),
            Text(
              license.copyright!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.mutedForeground,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 16,
            runSpacing: 4,
            children: [
              _OpenSourceLicenseLink(
                icon: HugeIcons.strokeRoundedGithub,
                label: l10n.open_source_license_repository,
                url: license.repositoryUrl,
              ),
              _OpenSourceLicenseLink(
                icon: HugeIcons.strokeRoundedFile01,
                label: l10n.open_source_license_license_text,
                url: license.licenseUrl,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A tappable link that opens a licence URL in the system browser.
class _OpenSourceLicenseLink extends StatelessWidget {
  const _OpenSourceLicenseLink({
    required this.icon,
    required this.label,
    required this.url,
  });

  final List<List<dynamic>> icon;
  final String label;
  final String url;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final uri = Uri.parse(url);

    return InkWell(
      onTap: () => launchUrl(uri, mode: LaunchMode.externalApplication),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          HugeIcon(icon: icon, size: 16, color: primary),
          const SizedBox(width: 6),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: primary,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(width: 4),
          HugeIcon(
            icon: HugeIcons.strokeRoundedArrowUpRight01,
            size: 12,
            color: primary.withValues(alpha: 0.7),
          ),
        ],
      ),
    );
  }
}
