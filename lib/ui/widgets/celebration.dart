import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../services/sound.dart';

const _cream = Color(0xFFF4EBDC);

/// 目标完成时的 ACE 庆祝弹窗：黑底、红角标、飘落的纸片。
/// 这是李政坤喜欢的《无畏契约》风格，但图形和音效都是原创的。
Future<void> showAceCelebration(
  BuildContext context, {
  required String title,
  String subtitle = '李政坤 这波你赢了',
}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierLabel: '目标达成',
    barrierColor: AppColors.navy.withValues(alpha: 0.62),
    transitionDuration: const Duration(milliseconds: 240),
    pageBuilder: (context, animation, secondaryAnimation) {
      return AceCelebrationDialog(title: title, subtitle: subtitle);
    },
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      return FadeTransition(opacity: animation, child: child);
    },
  );
}

class AceCelebrationDialog extends StatefulWidget {
  const AceCelebrationDialog({
    super.key,
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  State<AceCelebrationDialog> createState() => _AceCelebrationDialogState();
}

class _AceCelebrationDialogState extends State<AceCelebrationDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1900),
    )..forward();
    AppSounds.ace();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 26, vertical: 36),
      child: SizedBox(
        width: 330,
        height: 430,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final t = _controller.value;
            final entrance =
                Curves.easeOutBack.transform((t / 0.55).clamp(0.0, 1.0));
            return Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _ConfettiPainter(progress: t),
                    ),
                  ),
                ),
                Transform.scale(
                  scale: 0.86 + entrance * 0.14,
                  child: Opacity(
                    opacity: (t / 0.3).clamp(0.0, 1.0),
                    child: child,
                  ),
                ),
              ],
            );
          },
          child: _AceCard(title: widget.title, subtitle: widget.subtitle),
        ),
      ),
    );
  }
}

class _AceCard extends StatelessWidget {
  const _AceCard({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
      decoration: BoxDecoration(
        color: AppColors.navy,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.coral.withValues(alpha: 0.55)),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.4),
            blurRadius: 30,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              _corner(),
              const Spacer(),
              const Text(
                '小金库 · 战绩',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                  color: Color(0xFF8C9AA3),
                ),
              ),
              const Spacer(),
              Transform.flip(flipX: true, child: _corner()),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'ACE',
            style: TextStyle(
              fontSize: 64,
              height: 0.95,
              fontWeight: FontWeight.w900,
              letterSpacing: 7,
              color: _cream,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.coral,
              borderRadius: BorderRadius.circular(4),
            ),
            child: const Text(
              '目标达成',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 2,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            title,
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 16,
              height: 1.45,
              fontWeight: FontWeight.w700,
              color: _cream,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.5,
              color: Color(0xFFB9C4CA),
            ),
          ),
          const Spacer(),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              '存满不是终点 是你说了算',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11.5,
                color: Color(0xFFD7CEC0),
              ),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              style: FilledButton.styleFrom(
                backgroundColor: _cream,
                foregroundColor: AppColors.navy,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                textStyle: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
              child: const Text('收下这份快乐'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _corner() {
    return Container(
      width: 22,
      height: 5,
      decoration: BoxDecoration(
        color: AppColors.coral,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}

class _ConfettiPiece {
  const _ConfettiPiece({
    required this.x,
    required this.delay,
    required this.size,
    required this.phase,
    required this.color,
    required this.round,
  });

  final double x;
  final double delay;
  final double size;
  final double phase;
  final Color color;
  final bool round;
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter({required this.progress})
      : _pieces = _buildPieces();

  final double progress;
  final List<_ConfettiPiece> _pieces;

  static List<_ConfettiPiece> _buildPieces() {
    final random = math.Random(17);
    const palette = [
      AppColors.coral,
      Color(0xFFF4EBDC),
      AppColors.mint,
      AppColors.amber,
      Color(0xFF8FA9BC),
    ];
    return List.generate(52, (index) {
      return _ConfettiPiece(
        x: random.nextDouble(),
        delay: random.nextDouble() * 0.35,
        size: 4 + random.nextDouble() * 6,
        phase: random.nextDouble() * math.pi * 2,
        color: palette[random.nextInt(palette.length)],
        round: random.nextBool(),
      );
    });
  }

  @override
  void paint(Canvas canvas, Size size) {
    for (final piece in _pieces) {
      final t = ((progress - piece.delay) / (1 - piece.delay)).clamp(0.0, 1.0);
      if (t <= 0) continue;
      final x = piece.x * size.width + math.sin(t * 7 + piece.phase) * 18;
      final y = -24 + t * t * (size.height + 50);
      final paint = Paint()..color = piece.color.withValues(alpha: 1 - t * 0.35);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(t * 9 + piece.phase);
      if (piece.round) {
        canvas.drawCircle(Offset.zero, piece.size * 0.55, paint);
      } else {
        canvas.drawRect(
          Rect.fromCenter(
            center: Offset.zero,
            width: piece.size * 1.7,
            height: piece.size * 0.65,
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
