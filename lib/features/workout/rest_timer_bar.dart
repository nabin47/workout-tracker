import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/providers.dart';
import '../../domain/duration_format.dart';
import 'rest_timer_controller.dart';

/// Countdown shown at the bottom of the live workout while resting.
class RestTimerBar extends ConsumerStatefulWidget {
  const RestTimerBar({super.key});

  @override
  ConsumerState<RestTimerBar> createState() => _RestTimerBarState();
}

class _RestTimerBarState extends ConsumerState<RestTimerBar> {
  Timer? _ticker;

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _syncTicker(bool running) {
    if (running && _ticker == null) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    } else if (!running && _ticker != null) {
      _ticker!.cancel();
      _ticker = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final rest = ref.watch(restTimerProvider);
    _syncTicker(rest != null);
    if (rest == null) return const SizedBox.shrink();

    final now = ref.read(clockProvider)().toUtc();
    final remaining = rest.remainingSeconds(now);
    final controller = ref.read(restTimerProvider.notifier);
    if (remaining == 0) {
      // The system alert handles sound; give a buzz if the app is open.
      scheduleMicrotask(() {
        HapticFeedback.heavyImpact();
        controller.expired();
      });
    }
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Material(
      color: scheme.secondaryContainer,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            LinearProgressIndicator(
              value: rest.totalSeconds == 0 ? 0 : remaining / rest.totalSeconds,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          formatMinSec(remaining),
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                            color: scheme.onSecondaryContainer,
                          ),
                        ),
                        Text(
                          rest.label.isEmpty
                              ? 'Rest'
                              : 'Rest · next: ${rest.label}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  OutlinedButton(
                    onPressed: () => controller.adjust(-15),
                    child: const Text('−15s'),
                  ),
                  const SizedBox(width: 6),
                  OutlinedButton(
                    onPressed: () => controller.adjust(15),
                    child: const Text('+15s'),
                  ),
                  const SizedBox(width: 6),
                  FilledButton(
                    onPressed: controller.stop,
                    child: const Text('Skip'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
