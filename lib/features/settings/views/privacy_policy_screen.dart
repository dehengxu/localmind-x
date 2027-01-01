import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../l10n/app_localizations.dart';

/// The in-app privacy policy.
///
/// App Review 5.1.1 wants a privacy policy the user can reach without a
/// network connection, and 5.1.2(i) wants the third parties a prompt can be
/// shared with to be named. The hosted policy that goes into the App Store
/// Connect metadata is published separately; this page mirrors the parts a
/// reviewer checks inside the app.
class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final sections = <(String, String)>[
      (l10n.privacy_policy_storage_title, l10n.privacy_policy_storage_body),
      (l10n.privacy_policy_providers_title, l10n.privacy_policy_providers_body),
      (
        l10n.privacy_policy_no_tracking_title,
        l10n.privacy_policy_no_tracking_body,
      ),
      (
        l10n.privacy_policy_permissions_title,
        l10n.privacy_policy_permissions_body,
      ),
      (l10n.privacy_policy_network_title, l10n.privacy_policy_network_body),
      (l10n.privacy_policy_children_title, l10n.privacy_policy_children_body),
      (l10n.privacy_policy_hosted_title, l10n.privacy_policy_hosted_body),
    ];

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: const PrivacyPolicyBackButton(),
        title: Text(l10n.privacy_policy),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            l10n.privacy_policy_page_intro,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          for (final (title, body) in sections) ...[
            PrivacyPolicySection(title: title, body: body),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

/// One titled paragraph of the privacy policy.
class PrivacyPolicySection extends StatelessWidget {
  const PrivacyPolicySection({
    super.key,
    required this.title,
    required this.body,
  });

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = ShadTheme.of(context).colorScheme;
    final primary = theme.colorScheme.primary;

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
              HugeIcon(
                icon: HugeIcons.strokeRoundedShield01,
                size: 18,
                color: primary,
              ),
              const SizedBox(width: 8),
              Expanded(child: Text(title, style: theme.textTheme.titleSmall)),
            ],
          ),
          const SizedBox(height: 8),
          Text(body, style: theme.textTheme.bodySmall?.copyWith(height: 1.45)),
        ],
      ),
    );
  }
}

/// Back control of the privacy policy page — the app shell keeps its own
/// back policy, so the button pops the nested navigator.
class PrivacyPolicyBackButton extends StatelessWidget {
  const PrivacyPolicyBackButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: MaterialLocalizations.of(context).backButtonTooltip,
    onPressed: () => Navigator.maybePop(context),
    icon: const HugeIcon(icon: HugeIcons.strokeRoundedArrowLeft01),
  );
}
