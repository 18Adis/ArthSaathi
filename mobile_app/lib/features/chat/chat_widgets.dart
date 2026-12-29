import 'package:material_ui/material_ui.dart';

import '../../core/services/api_service.dart';
import '../../core/widgets/saathi_widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../l10n/chat_copy.dart';
import '../../l10n/batch_copy.dart';
import '../../l10n/plus_copy.dart';

/// Displays plain answers and basic **bold** formatting without interpreting
/// HTML, injecting links, or changing the model's actual financial content.
List<TextSpan> answerSpans(String text) {
  final matches = RegExp(r'\*\*([^*\n]+)\*\*').allMatches(text);
  final spans = <TextSpan>[];
  var start = 0;
  for (final match in matches) {
    if (match.start > start) {
      spans.add(TextSpan(text: text.substring(start, match.start)));
    }
    spans.add(
      TextSpan(
        text: match.group(1),
        style: const TextStyle(fontWeight: FontWeight.w800),
      ),
    );
    start = match.end;
  }
  if (start < text.length) spans.add(TextSpan(text: text.substring(start)));
  return spans;
}

class SaathiChatBubble extends StatelessWidget {
  const SaathiChatBubble({
    super.key,
    required this.text,
    required this.isUser,
    this.createdAt,
    this.sources = const [],
    this.isError = false,
    this.isSpeaking = false,
    this.listenEnabled = true,
    this.onListen,
    this.onOpenSource,
    this.onRetry,
    this.toolLabel,
    this.onTool,
  });

  final String text;
  final bool isUser, isError, isSpeaking, listenEnabled;
  final DateTime? createdAt;
  final List<ChatSource> sources;
  final VoidCallback? onListen, onRetry, onTool;
  final String? toolLabel;
  final ValueChanged<ChatSource>? onOpenSource;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final l = AppLocalizations.of(context);
    final copy = ChatCopy.of(context);
    final time = createdAt == null
        ? null
        : MaterialLocalizations.of(context)
              .formatTimeOfDay(TimeOfDay.fromDateTime(createdAt!.toLocal()));
    final background = isUser
        ? c.primaryContainer
        : isError
        ? c.errorContainer
        : c.surface;
    final foreground = isUser
        ? c.onPrimaryContainer
        : isError
        ? c.onErrorContainer
        : c.onSurface;

    return LayoutBuilder(
      builder: (context, bounds) {
        final compact =
            bounds.maxWidth < 340 ||
            MediaQuery.textScalerOf(context).scale(16) > 22;
        final avatarSize = compact ? 0.0 : 35.0;
        final maxBubble = isUser
            ? bounds.maxWidth * .86
            : bounds.maxWidth - (avatarSize == 0 ? 0 : avatarSize + 8);
        final bubble = ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxBubble),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: background,
              border: Border.all(color: isError ? c.error : c.outline),
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(18),
                topRight: const Radius.circular(18),
                bottomLeft: Radius.circular(isUser ? 18 : 6),
                bottomRight: Radius.circular(isUser ? 6 : 18),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isUser)
                  SelectableText(
                    text,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: foreground,
                      height: 1.45,
                    ),
                  )
                else
                  SelectableText.rich(
                    TextSpan(children: answerSpans(text)),
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: foreground,
                      height: 1.5,
                    ),
                  ),
                if (sources.isNotEmpty && !isError) ...[
                  const SizedBox(height: 15),
                  Text(
                    l.officialSources,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: c.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...sources.map(
                    (source) => Padding(
                      padding: const EdgeInsets.only(bottom: 7),
                      child: SaathiSourceCard(
                        source: source,
                        onTap: onOpenSource == null
                            ? null
                            : () => onOpenSource!(source),
                      ),
                    ),
                  ),
                ],
                if (!isUser && !isError && toolLabel != null) ...[
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: onTool,
                    icon: const Icon(Icons.arrow_forward),
                    label: Text(toolLabel!),
                  ),
                ],
                if (!isUser && !isError && onListen != null) ...[
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: listenEnabled ? onListen : null,
                    icon: Icon(
                      isSpeaking
                          ? Icons.stop_circle_outlined
                          : Icons.play_arrow_rounded,
                      size: 20,
                    ),
                    label: Text(isSpeaking ? l.stopAudio : l.listen),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(48, 44),
                      foregroundColor: c.primary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                    ),
                  ),
                ],
                if (isError && onRetry != null) ...[
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh),
                    label: Text(copy.draftRetry),
                  ),
                ],
                if (time != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 7),
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        time,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: foreground,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: isUser
                ? MainAxisAlignment.end
                : MainAxisAlignment.start,
            children: [
              if (!isUser && !compact) ...[
                Container(
                  width: avatarSize,
                  height: avatarSize,
                  decoration: BoxDecoration(
                    color: c.primary,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: SaathiMark(size: 23, color: c.onPrimary),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Flexible(child: bubble),
            ],
          ),
        );
      },
    );
  }
}

class SaathiSourceCard extends StatelessWidget {
  const SaathiSourceCard({super.key, required this.source, this.onTap});
  final ChatSource source;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final l = AppLocalizations.of(context);
    return Material(
      color: c.primaryContainer,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              CircleAvatar(
                radius: 17,
                backgroundColor: c.surface,
                foregroundColor: c.onPrimaryContainer,
                child: const Icon(Icons.account_balance_outlined, size: 20),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      source.source,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: c.onPrimaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      source.page == 0
                          ? '[${source.id}] - ${BatchCopy.of(context)['webSource']}'
                          : '[${source.id}] - ${l.pageLabel} ${source.page}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: c.onPrimaryContainer,
                      ),
                    ),
                    if (source.reviewedOn != null)
                      Text(
                        '${PlusCopy.of(context)['review']}: ${source.reviewedOn}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: c.onPrimaryContainer,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 5),
              Icon(Icons.open_in_new, color: c.onPrimaryContainer, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}

class SaathiSuggestionList extends StatelessWidget {
  const SaathiSuggestionList({
    super.key,
    required this.label,
    required this.questions,
    required this.onSelect,
    this.enabled = true,
  });
  final String label;
  final List<String> questions;
  final ValueChanged<String> onSelect;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 2, bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: c.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          ...questions.map(
            (question) => Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: Material(
                color: c.primaryContainer,
                borderRadius: BorderRadius.circular(22),
                child: InkWell(
                  onTap: enabled ? () => onSelect(question) : null,
                  borderRadius: BorderRadius.circular(22),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            question,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: c.onPrimaryContainer,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          Icons.chevron_right,
                          size: 19,
                          color: c.onPrimaryContainer,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SaathiChatStatus extends StatelessWidget {
  const SaathiChatStatus({
    super.key,
    required this.text,
    this.recording = false,
  });
  final String text;
  final bool recording;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
        decoration: BoxDecoration(
          color: recording ? c.errorContainer : c.primaryContainer,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            if (recording)
              Icon(Icons.mic, color: c.onErrorContainer, size: 20)
            else
              SizedBox.square(
                dimension: 17,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: c.onPrimaryContainer,
                ),
              ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  color: recording ? c.onErrorContainer : c.onPrimaryContainer,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
