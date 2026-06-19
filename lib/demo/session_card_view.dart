import 'package:flutter/material.dart';

import 'agenda_validation.dart';

/// Pure visual for one agenda session. No GenUI dependency, so it can be used
/// both by the SessionCard catalog item and by the deterministic fallback.
class SessionCardView extends StatelessWidget {
  const SessionCardView({
    super.key,
    required this.time,
    required this.title,
    required this.speaker,
    required this.room,
    required this.track,
    this.recommended = false,
    this.reason,
    this.validation,
  });

  final String time;
  final String title;
  final String speaker;
  final String room;
  final String track;
  final bool recommended;
  final String? reason;

  /// Result of checking this card against the real agenda. When the card was
  /// invented or altered by the model, a warning banner is shown ("detect,
  /// don't touch": the card still renders its original data). Null = no check.
  final CardValidation? validation;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final v = validation;
    final bool isInvented = v != null && !v.existsInAgenda;
    final bool isAltered =
        v != null && v.existsInAgenda && v.mismatches.isNotEmpty;

    final Color? warningColor = isInvented
        ? theme.colorScheme.error
        : (isAltered ? Colors.orange.shade800 : null);

    return Card(
      elevation: recommended ? 3 : 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: warningColor != null
            ? BorderSide(color: warningColor, width: 1.5)
            : (recommended
                ? BorderSide(color: theme.colorScheme.primary, width: 1.5)
                : BorderSide.none),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (warningColor != null) ...[
              _AgendaWarning(
                color: warningColor,
                message: isInvented
                    ? '⚠️ No está en la agenda (inventada por la IA)'
                    : '⚠️ Datos alterados: ${v!.mismatches.join('; ')}',
              ),
              const SizedBox(height: 8),
            ],
            Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 56,
              child: Text(
                time,
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (recommended) ...[
                        const Text('⭐ '),
                      ],
                      Expanded(
                        child: Text(
                          title,
                          style: theme.textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Text(
                        speaker,
                        style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant),
                      ),
                      Text(
                        ' · ',
                        style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant),
                      ),
                      Expanded(
                        child: Text(
                          room,
                          style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Chip(
                        label: Text(track),
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize:
                            MaterialTapTargetSize.shrinkWrap,
                      ),
                    ],
                  ),
                  if (reason != null && reason!.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      reason!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontStyle: FontStyle.italic,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Small inline banner shown on a [SessionCardView] when the model invented or
/// altered the session relative to the real agenda.
class _AgendaWarning extends StatelessWidget {
  const _AgendaWarning({required this.color, required this.message});

  final Color color;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color, width: 1),
      ),
      child: Text(
        message,
        style: Theme.of(context)
            .textTheme
            .bodySmall
            ?.copyWith(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}
