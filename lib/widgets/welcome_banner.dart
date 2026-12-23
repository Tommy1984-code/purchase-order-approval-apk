import 'package:flutter/material.dart';
import 'package:kite_ui/kite_ui.dart';

import '../core/theme/abg_palette.dart';

/// A compact greeting banner that anchors the dashboard with the soft teal
/// brand colour, a notification bell and a bulleted summary of pending and
/// released orders.
class WelcomeBanner extends StatelessWidget {
  const WelcomeBanner({
    super.key,
    required this.name,
    required this.pendingMessage,
    required this.releasedMessage,
    this.hasNotification = false,
  });

  final String name;
  final String pendingMessage;
  final String releasedMessage;

  /// Shows a small dot on the bell when something needs attention.
  final bool hasNotification;

  @override
  Widget build(BuildContext context) {
    final palette = AbgColors.of(context);
    final text = KiteText.of(context);
    final greeting = name.isEmpty ? 'Welcome back' : 'Welcome back, $name';
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [palette.tealDeep, palette.teal, palette.tealBright],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              right: -30,
              top: -46,
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: palette.emeraldBright.withValues(alpha: 0.18),
                ),
              ),
            ),
            Positioned(
              right: 56,
              bottom: -54,
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.10),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 18, 18),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          greeting,
                          style: text.large.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 6),
                        _Bullet(
                          color: const Color(0xFFFDE68A),
                          message: pendingMessage,
                        ),
                        const SizedBox(height: 4),
                        _Bullet(
                          color: const Color(0xFFA7F3D0),
                          message: releasedMessage,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: KiteSpace.md),
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.24),
                          ),
                        ),
                        child: const Icon(
                          Icons.notifications_rounded,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                      if (hasNotification)
                        Positioned(
                          top: -2,
                          right: -2,
                          child: Container(
                            width: 13,
                            height: 13,
                            decoration: BoxDecoration(
                              color: palette.amber,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white,
                                width: 2,
                              ),
                            ),
                          ),
                        ),
                    ],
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

class _Bullet extends StatelessWidget {
  const _Bullet({required this.color, required this.message});

  final Color color;
  final String message;

  @override
  Widget build(BuildContext context) {
    final text = KiteText.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            message,
            style: text.small.copyWith(
              color: Colors.white.withValues(alpha: 0.94),
              fontSize: 12.5,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
