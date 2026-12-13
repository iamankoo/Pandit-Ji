import 'package:flutter/material.dart';

import '../core/i18n.dart';
import '../core/models.dart';
import 'widgets.dart';

/// Statements released by the verification layer. Only a claim the backend says the verifier
/// decided is shown as verified; anything else is not rendered at all.
class VerifiedClaims extends StatelessWidget {
  const VerifiedClaims(this.claims, {super.key});

  final List<Claim> claims;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final verified = claims.where((c) => c.verifiedBy != null).toList();
    if (verified.isEmpty) return Muted(strings.t('chat.noClaims'));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final claim in verified)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SelectableText(claim.text),
                Text(
                  '✓ ${strings.t('chat.verified')}',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                if (claim.evidence.isNotEmpty)
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    title: Text(
                      strings.t('chat.evidence', {
                        'count': claim.evidence.length,
                      }),
                    ),
                    expandedCrossAxisAlignment: CrossAxisAlignment.start,
                    children: [for (final id in claim.evidence) Muted(id)],
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// One life area's result exactly as evaluated: status, reasons and verified statements.
class ReportSectionView extends StatelessWidget {
  const ReportSectionView(this.section, {super.key});

  final ReportSection section;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    String reason(String code) => strings.has('reason.$code')
        ? strings.t('reason.$code')
        : strings.t('reason.OTHER', {'code': code});
    final llmDown = section.narrationReason?.toLowerCase() == 'llm_unavailable';
    return Section(
      title: strings.term(section.domain, 'domain'),
      children: [
        Text(
          '${strings.t('domainStatus.${section.status}')} · '
          '${strings.t('support.${section.support}')}',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        for (final code in section.reasons) Muted('• ${reason(code)}'),
        const SizedBox(height: 8),
        if (section.status == 'POLICY_BLOCKED')
          Notice(strings.t('reason.POLICY_BLOCKED'), tone: Tone.warn),
        Muted(
          strings.t('life.evidenceCount', {'count': section.evidenceCount}),
        ),
        const SizedBox(height: 8),
        if (section.narrationState == 'verified') ...[
          VerifiedClaims(section.claims),
          Muted(strings.t('chat.verifiedMeaning')),
        ] else
          Muted(
            strings.t(llmDown ? 'error.llmUnavailable' : 'life.noNarration'),
          ),
      ],
    );
  }
}
