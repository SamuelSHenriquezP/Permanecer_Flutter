import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/models.dart';
import '../core/theme.dart';

/// Visual metadata for [CharacterKind].
extension CharacterKindVisual on CharacterKind {
  IconData get icon => switch (this) {
    CharacterKind.correction => Icons.error_outline_rounded,
    CharacterKind.phrase => Icons.format_quote_rounded,
    CharacterKind.reflection => Icons.notes_rounded,
    CharacterKind.purpose => Icons.flag_outlined,
    CharacterKind.gratitude => Icons.wb_sunny_outlined,
    CharacterKind.prayer => Icons.bookmark_border_rounded,
    CharacterKind.scripture => Icons.menu_book_outlined,
    CharacterKind.custom => Icons.label_outline_rounded,
  };

  Color get accent => switch (this) {
    CharacterKind.correction => P.clay,
    CharacterKind.phrase => P.green,
    CharacterKind.scripture || CharacterKind.gratitude => P.gold,
    _ => P.root,
  };

  Color get softBg => switch (this) {
    CharacterKind.correction => P.claySoft,
    CharacterKind.phrase => P.soft,
    CharacterKind.scripture || CharacterKind.gratitude => P.goldSoft,
    _ => P.rootSoft,
  };

  String get shortLabel => switch (this) {
    CharacterKind.correction => 'Error',
    CharacterKind.phrase => 'Frase',
    _ => label,
  };

  String get subtitle => switch (this) {
    CharacterKind.correction => 'Qué pasó y cómo evitarlo',
    CharacterKind.phrase => 'Algo breve para recordar cada día',
    _ => label,
  };
}

/// Visual metadata for [EventKind].
extension EventKindVisual on EventKind {
  IconData get icon => switch (this) {
    EventKind.fall => Icons.close_rounded,
    EventKind.sustained => Icons.check_rounded,
    EventKind.reflection => Icons.notes_rounded,
    EventKind.damage => Icons.warning_amber_outlined,
    EventKind.repair => Icons.handshake_outlined,
    EventKind.word => Icons.menu_book_outlined,
    EventKind.fruit => Icons.eco_outlined,
    EventKind.prune => Icons.content_cut_rounded,
    EventKind.reopen => Icons.refresh_rounded,
    EventKind.principle => Icons.rule_rounded,
  };

  Color get accent => switch (this) {
    EventKind.fall || EventKind.damage => P.clay,
    EventKind.fruit || EventKind.principle => P.gold,
    EventKind.prune || EventKind.reflection => P.root,
    _ => P.green,
  };

  Color get softBg => switch (this) {
    EventKind.fall || EventKind.damage => P.claySoft,
    EventKind.fruit || EventKind.principle => P.goldSoft,
    EventKind.prune || EventKind.reflection => P.rootSoft,
    _ => P.soft,
  };
}

/// The botanical Permanecer emblem matching `assets/icon/permanecer.svg`.
class PermanecerEmblem extends StatelessWidget {
  final double size;
  final bool onDark;
  final double progress;
  const PermanecerEmblem({
    super.key,
    this.size = 36,
    this.onDark = false,
    this.progress = 1,
  });

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: CustomPaint(
      painter: _EmblemPainter(onDark: onDark, progress: progress),
    ),
  );
}

class _EmblemPainter extends CustomPainter {
  final bool onDark;
  final double progress;
  _EmblemPainter({required this.onDark, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 512.0;
    canvas.save();
    canvas.scale(s, s);

    final fg = onDark ? P.bg : P.green;
    final fruitColor = P.goldGlow;

    final stem = Path()
      ..moveTo(246, 376)
      ..cubicTo(240, 308, 240, 236, 272, 148);
    final stemPaint = Paint()
      ..color = fg
      ..style = PaintingStyle.stroke
      ..strokeWidth = 26
      ..strokeCap = StrokeCap.round;
    for (final m in stem.computeMetrics()) {
      canvas.drawPath(m.extractPath(0, m.length * progress), stemPaint);
    }

    if (progress > .2) {
      final lp = ((progress - .2) / .8).clamp(0.0, 1.0);
      canvas.save();
      canvas.translate(246, 298);
      canvas.scale(lp);
      canvas.translate(-246, -298);
      final leftLeaf = Path()
        ..moveTo(246, 298)
        ..cubicTo(164, 308, 120, 254, 126, 190)
        ..cubicTo(194, 187, 242, 226, 246, 298)
        ..close();
      canvas.drawPath(leftLeaf, Paint()..color = fg);
      canvas.restore();
    }

    if (progress > .4) {
      final rp = ((progress - .4) / .6).clamp(0.0, 1.0);
      canvas.save();
      canvas.translate(254, 242);
      canvas.scale(rp);
      canvas.translate(-254, -242);
      final rightLeaf = Path()
        ..moveTo(254, 242)
        ..cubicTo(252, 162, 310, 106, 386, 114)
        ..cubicTo(387, 190, 330, 244, 254, 242)
        ..close();
      canvas.drawPath(rightLeaf, Paint()..color = fg);
      canvas.restore();
    }

    if (progress > .6) {
      final fp = ((progress - .6) / .4).clamp(0.0, 1.0);
      canvas.drawCircle(
        const Offset(364, 332),
        32 * fp,
        Paint()..color = fruitColor,
      );
    }

    final soil = Path()
      ..moveTo(186, 388)
      ..quadraticBezierTo(256, 364, 322, 388);
    final soilPaint = Paint()
      ..color = fg.withValues(alpha: .65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 20
      ..strokeCap = StrokeCap.round;
    for (final m in soil.computeMetrics()) {
      canvas.drawPath(m.extractPath(0, m.length * progress), soilPaint);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _EmblemPainter old) =>
      old.onDark != onDark || old.progress != progress;
}

/// Sober botanical indicator for a single [WisdomNode].
class NodeStageIllustration extends StatelessWidget {
  final WisdomNode node;
  final double size;
  const NodeStageIllustration({
    super.key,
    required this.node,
    this.size = 64,
  });

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 420);
    return TweenAnimationBuilder<double>(
      key: ValueKey(
        '${node.id}:${node.status}:${node.timesSustained}:${node.falls}',
      ),
      tween: Tween(begin: 0, end: 1),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, progress, _) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _NodeStagePainter(node: node, progress: progress),
        ),
      ),
    );
  }
}

void _drawBotanicalLeaf(
  Canvas canvas,
  Offset base,
  Offset tip,
  double width,
  Color fill, {
  double veinStroke = 0.9,
}) {
  final mid = Offset((base.dx + tip.dx) / 2, (base.dy + tip.dy) / 2);
  final dx = tip.dx - base.dx;
  final dy = tip.dy - base.dy;
  final len = math.sqrt(dx * dx + dy * dy);
  if (len < 1) return;
  final nx = -dy / len * width;
  final ny = dx / len * width;

  final path = Path()
    ..moveTo(base.dx, base.dy)
    ..quadraticBezierTo(mid.dx + nx, mid.dy + ny, tip.dx, tip.dy)
    ..quadraticBezierTo(mid.dx - nx, mid.dy - ny, base.dx, base.dy)
    ..close();
  canvas.drawPath(path, Paint()..color = fill);
  canvas.drawLine(
    base,
    Offset.lerp(base, tip, .78)!,
    Paint()
      ..color = P.bg.withValues(alpha: .44)
      ..strokeWidth = veinStroke
      ..strokeCap = StrokeCap.round,
  );
}

class _NodeStagePainter extends CustomPainter {
  final WisdomNode node;
  final double progress;
  _NodeStagePainter({required this.node, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;

    final auraColor = node.isCracked
        ? P.claySoft
        : node.hasFruit
        ? P.goldSoft
        : node.isPruned
        ? P.rootSoft
        : P.soft;

    canvas.drawCircle(
      Offset(cx, h * .52),
      w * .44 * (.88 + .12 * progress),
      Paint()..color = auraColor,
    );

    final groundY = h * .79;
    final ground = Path()
      ..moveTo(w * .24, groundY)
      ..quadraticBezierTo(cx, groundY - h * .05, w * .76, groundY);
    canvas.drawPath(
      ground,
      Paint()
        ..color = (node.isCracked ? P.clay : P.root).withValues(alpha: .42)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.5, w * .024)
        ..strokeCap = StrokeCap.round,
    );

    if (node.isCooling) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx, groundY - h * .09),
          width: w * .17 * progress,
          height: h * .13 * progress,
        ),
        Paint()..color = P.root,
      );
      canvas.drawCircle(
        Offset(cx, h * .34),
        w * .055 * progress,
        Paint()..color = P.goldGlow.withValues(alpha: .85),
      );
      return;
    }

    final growthLevel = node.hasFruit
        ? 1.0
        : (0.48 + node.timesSustained * 0.14).clamp(0.48, 0.94);
    final topY = groundY - h * .49 * growthLevel;
    final stemColor = node.isCracked ? P.clay : P.green;

    final stem = Path()
      ..moveTo(cx, groundY - 2)
      ..cubicTo(
        cx - w * .05,
        (groundY + topY) / 2 + h * .05,
        cx + w * .05,
        (groundY + topY) / 2 - h * .05,
        cx,
        topY,
      );
    final stemPaint = Paint()
      ..color = stemColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(2.0, w * .032)
      ..strokeCap = StrokeCap.round;
    for (final m in stem.computeMetrics()) {
      canvas.drawPath(m.extractPath(0, m.length * progress), stemPaint);
    }

    if (node.isCracked) {
      if (progress > .4) {
        final lp = ((progress - .4) / .6).clamp(0.0, 1.0);
        _drawBotanicalLeaf(
          canvas,
          Offset(cx, h * .57),
          Offset(cx - w * .17 * lp, h * .42),
          w * .09 * lp,
          P.clay.withValues(alpha: .78),
          veinStroke: math.max(.8, w * .011),
        );
      }
      return;
    }

    if (progress > .28) {
      final lp = ((progress - .28) / .72).clamp(0.0, 1.0);
      _drawBotanicalLeaf(
        canvas,
        Offset(cx, groundY - h * .20),
        Offset(cx - w * .22 * lp, groundY - h * .37 * lp),
        w * .10 * lp,
        P.fruit,
        veinStroke: math.max(.8, w * .012),
      );
    }

    if (progress > .44 &&
        (node.timesSustained > 0 ||
            node.hasFruit ||
            node.kind != CharacterKind.correction)) {
      final rp = ((progress - .44) / .56).clamp(0.0, 1.0);
      _drawBotanicalLeaf(
        canvas,
        Offset(cx, groundY - h * .30),
        Offset(cx + w * .23 * rp, groundY - h * .49 * rp),
        w * .105 * rp,
        P.green,
        veinStroke: math.max(.8, w * .012),
      );
    }

    if (node.hasFruit && progress > .65) {
      final fp = ((progress - .65) / .35).clamp(0.0, 1.0);
      canvas.drawCircle(
        Offset(cx + w * .03, topY),
        w * .076 * fp,
        Paint()..color = P.goldGlow,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _NodeStagePainter old) =>
      old.progress != progress || old.node.status != node.status;
}

/// Inline rhythm dots showing recent progress moments.
class GrowthRhythmStrip extends StatelessWidget {
  final WisdomNode node;
  const GrowthRhythmStrip({super.key, required this.node});

  @override
  Widget build(BuildContext context) {
    final significant = node.events
        .where(
          (e) =>
              e.kind == EventKind.sustained ||
              e.kind == EventKind.fall ||
              e.kind == EventKind.fruit ||
              e.kind == EventKind.word,
        )
        .toList();
    if (significant.isEmpty) return const SizedBox.shrink();
    final recent = significant.length > 8
        ? significant.sublist(significant.length - 8)
        : significant;

    return Padding(
      padding: const EdgeInsets.only(top: 5),
      child: Wrap(
        spacing: 4,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (final e in recent) _MomentDot(kind: e.kind),
          if (significant.length > 8)
            Text(
              ' +${significant.length - 8}',
              style: const TextStyle(fontSize: 10, color: P.muted),
            ),
        ],
      ),
    );
  }
}

class _MomentDot extends StatelessWidget {
  final EventKind kind;
  const _MomentDot({required this.kind});

  @override
  Widget build(BuildContext context) {
    if (kind == EventKind.sustained) {
      return Container(
        width: 8,
        height: 8,
        decoration: const BoxDecoration(
          color: P.fruit,
          shape: BoxShape.circle,
        ),
      );
    }
    if (kind == EventKind.fall) {
      return Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          color: P.claySoft,
          shape: BoxShape.circle,
          border: Border.all(color: P.clay, width: 1.4),
        ),
      );
    }
    return Container(
      width: 7,
      height: 7,
      decoration: BoxDecoration(
        color: kind.accent.withValues(alpha: .75),
        shape: BoxShape.circle,
      ),
    );
  }
}
