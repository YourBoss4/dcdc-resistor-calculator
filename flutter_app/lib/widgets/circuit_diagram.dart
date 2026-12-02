/// BUCK 反馈分压电路示意图（重画版）
/// 清晰纵向结构：Vout 横线 → RT → VFB 节点 → RB → GND 三横线。
/// VFB 引线从中心节点水平向左引出，末端小端子标注，绝不穿过电阻矩形。
/// 支持 RT/RB 多颗串并联的可视化：
///   - 单颗：一个竖排大矩形
///   - 串联（method 含"串"）：多颗小矩形竖向堆叠，用竖线相连
///   - 并联（method 含"并"）：多颗小矩形横向并排，上下横线相连
/// 视觉保持深色仪器风：琥珀金走线、信号绿节点发光、冷白等宽文字。
import 'package:flutter/material.dart';
import '../l10n/l10n_x.dart';
import '../theme.dart';

class CircuitDiagram extends StatelessWidget {
  final double? rt;
  final double? rb;
  final double? vout;
  final double? vfb;
  final String? method;
  /// 多颗实现时的各颗阻值（可选；为空/单颗则画单个大矩形）。
  final List<double>? rtParts;
  final List<double>? rbParts;
  /// 多颗实现方式字符串（含"串"按串联，含"并"按并联，否则按单颗/串联）。
  final String? rtMethod;
  final String? rbMethod;
  const CircuitDiagram({
    super.key,
    this.rt,
    this.rb,
    this.vout,
    this.vfb,
    this.method,
    this.rtParts,
    this.rbParts,
    this.rtMethod,
    this.rbMethod,
  });

  @override
  Widget build(BuildContext context) {
    // 画布按设计稿 400×250 等比缩放：高度固定，宽度随父容器但不超过等比宽。
    // 原 AspectRatio 在宽屏下会把电路图拉成 1100×690，非等比缩放导致电阻变形、
    // 且挤占下方结果表空间；改用 Align + ConstrainedBox 限制实际绘制区域。
    return LayoutBuilder(builder: (context, c) {
      // 设计稿 400×250 等比；实际显示缩小到 320×200，减少画布两侧网格留白，
      // 让示意图在右侧面板里更紧凑（分压链内容本身只占中间约 220 宽）。
      const designW = 400.0, designH = 250.0;
      const scale = 0.8;
      var w = designW * scale;
      var h = designH * scale;
      if (c.maxWidth < w) {
        w = c.maxWidth;
        h = w * designH / designW;
      }
      return Align(
        alignment: Alignment.center,
        child: SizedBox(
          width: w,
          height: h,
          child: CustomPaint(
            painter: _CircuitPainter(
              rt: rt,
              rb: rb,
              vout: vout,
              vfb: vfb,
              method: method,
              rtParts: rtParts,
              rbParts: rbParts,
              rtMethod: rtMethod,
              rbMethod: rbMethod,
              // 文案由父级按当前语言解析后传入（painter 无 context）
              tapLabel: context.l10n.cirTapNode,
              rtImplLabel: context.l10n.cirRtImpl(''),
              seriesSuffix: context.l10n.cirSeriesSuffix(''),
            ),
          ),
        ),
      );
    });
  }
}

class _CircuitPainter extends CustomPainter {
  final double? rt, rb, vout, vfb;
  final String? method;
  final List<double>? rtParts, rbParts;
  final String? rtMethod, rbMethod;
  /// 由父级按语言解析后的文案
  final String tapLabel;
  final String rtImplLabel;
  final String seriesSuffix;
  _CircuitPainter({
    this.rt,
    this.rb,
    this.vout,
    this.vfb,
    this.method,
    this.rtParts,
    this.rbParts,
    this.rtMethod,
    this.rbMethod,
    required this.tapLabel,
    required this.rtImplLabel,
    required this.seriesSuffix,
  });

  static const vw = 400.0, vh = 250.0;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / vw, sy = size.height / vh;
    canvas.save();
    canvas.scale(sx, sy);

    final wire = Paint()
      ..color = DcdcTheme.wire
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    final node = Paint()..color = DcdcTheme.signal..style = PaintingStyle.fill;
    final glow = Paint()
      ..color = DcdcTheme.signal.withOpacity(0.18)
      ..style = PaintingStyle.fill;
    final resFill = Paint()..color = DcdcTheme.panelHi..style = PaintingStyle.fill;

    // 背景细网格（仪器画布质感）
    final grid = Paint()..color = DcdcTheme.gridLine..strokeWidth = 0.6;
    for (double x = 0; x <= vw; x += 20) {
      canvas.drawLine(Offset(x, 0), Offset(x, vh), grid);
    }
    for (double y = 0; y <= vh; y += 20) {
      canvas.drawLine(Offset(0, y), Offset(vw, y), grid);
    }

    const cx = 200.0; // 主竖线 x（居中）
    const topY = 32.0;
    const fbY = 125.0; // VFB 节点 y（正中心）
    const gndY = 232.0;
    const railLeft = 90.0; // Vout 横线左端
    const railRight = 310.0;

    // ── 顶部 Vout 横线（对称）+ 标题居中 ──
    canvas.drawLine(const Offset(railLeft, topY), const Offset(railRight, topY), wire);
    _text(canvas, 'Vout${vout != null ? ' ${_fmt(vout!)} V' : ''}',
        const Offset(cx, topY - 16), DcdcTheme.text, 14,
        bold: true, center: true);
    // 中心竖线从 Vout 轨向下到 RT 顶部
    canvas.drawLine(const Offset(cx, topY), const Offset(cx, 56), wire);

    // ── RT（上偏置）：从 y=56 到 VFB 上方 y=104 ──
    _drawResistorGroup(
      canvas,
      parts: rtParts,
      total: rt,
      method: rtMethod ?? method,
      cx: cx,
      topY: 56,
      bottomY: fbY - 16, // 104
      label: 'RT',
      wire: wire,
      resFill: resFill,
      valueSide: 1, // 标注放右侧
    );

    // ── VFB 中心节点（发光圆点）+ 水平向左引线 ──
    const leadLeft = 62.0;
    canvas.drawLine(const Offset(leadLeft, fbY), const Offset(cx, fbY), wire);
    // 末端小端子（竖短条 + 小圆点）
    canvas.drawLine(
        const Offset(leadLeft, fbY - 7), const Offset(leadLeft, fbY + 7), wire);
    canvas.drawCircle(const Offset(leadLeft, fbY), 2.5, node);
    canvas.drawCircle(const Offset(cx, fbY), 12, glow);
    canvas.drawCircle(const Offset(cx, fbY), 4.5, node);
    _text(canvas, 'VFB${vfb != null ? ' ${_fmt(vfb!)} V' : ''}',
        const Offset(leadLeft - 6, fbY - 18), DcdcTheme.text, 12,
        align: TextAlign.center);
    _text(canvas, tapLabel, const Offset(leadLeft - 6, fbY + 12),
        DcdcTheme.muted, 10, align: TextAlign.center);

    // ── RB（下偏置）：从 VFB 下方 y=146 到 GND 上方 ──
    _drawResistorGroup(
      canvas,
      parts: rbParts,
      total: rb,
      method: rbMethod,
      cx: cx,
      topY: fbY + 16, // 141
      bottomY: 208,
      label: 'RB',
      wire: wire,
      resFill: resFill,
      valueSide: 1,
    );

    // ── 接地符号 ──
    canvas.drawLine(const Offset(cx, 208), const Offset(cx, gndY - 16), wire);
    canvas.drawLine(const Offset(cx - 18, gndY - 16), const Offset(cx + 18, gndY - 16), wire);
    canvas.drawLine(const Offset(cx - 12, gndY - 10), const Offset(cx + 12, gndY - 10), wire);
    canvas.drawLine(const Offset(cx - 6, gndY - 4), const Offset(cx + 6, gndY - 4), wire);
    _text(canvas, 'GND', Offset(cx + 26, gndY - 16), DcdcTheme.muted, 11);

    // ── 公式标注（右上角）──
    _text(canvas, 'Vout = VFB × (1 + RT/RB)', const Offset(vw - 12, 16),
        DcdcTheme.muted, 11, align: TextAlign.right);
    if (method != null) {
      final m = method == '并联' ? '||' : (method == '串联' ? '+' : method!);
      _text(canvas, rtImplLabel.replaceFirst('{method}', m), const Offset(vw - 12, vh - 10),
          DcdcTheme.accent, 11, align: TextAlign.right);
    }
    canvas.restore();
  }

  /// 在 [topY]..[bottomY] 区间内画一个电阻组：
  /// - parts 为空或单颗 → 一个大矩形
  /// - method 含"并" → 横向并排多个小矩形，上下横线相连
  /// - 否则（含"串"） → 竖向堆叠多个小矩形，竖线相连
  void _drawResistorGroup(
    Canvas canvas, {
    required List<double>? parts,
    required double? total,
    required String? method,
    required double cx,
    required double topY,
    required double bottomY,
    required String label,
    required Paint wire,
    required Paint resFill,
    required int valueSide,
  }) {
    final list = parts ?? const <double>[];
    final isParallel = method != null && method.contains('并');
    final hasMulti = list.length > 1;

    if (!hasMulti) {
      // 单颗：居中一个竖向长方形（高 > 宽），上下竖线连到端点
      const boxW = 24.0;
      final h = bottomY - topY;
      canvas.drawLine(Offset(cx, topY), Offset(cx, topY + 6), wire);
      final rect = RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - boxW / 2, topY + 6, boxW, h - 12),
          const Radius.circular(3));
      canvas.drawRRect(rect, resFill);
      canvas.drawRRect(rect, wire);
      // 窄矩形内放不下文字，名称标在矩形右侧偏上、阻值偏下
      final midY = (topY + bottomY) / 2;
      _text(canvas, label, Offset(cx + boxW / 2 + 10, midY - 9), DcdcTheme.text, 13,
          bold: true);
      canvas.drawLine(Offset(cx, bottomY - 6), Offset(cx, bottomY), wire);
      _drawValue(canvas, total, cx, midY, valueSide);
      return;
    }

    if (isParallel) {
      // 并联：横向并排的支路，上下两条汇流条连接；每支路一个竖向长方形
      final n = list.length;
      const boxW = 20.0;
      const boxH = 34.0;
      const gap = 42.0;
      final totalW = (n - 1) * gap + boxW;
      final left = cx - totalW / 2;
      final midY = (topY + bottomY) / 2;
      final railTop = midY - 28;
      final railBot = midY + 28;
      // 汇流条：从最左支路中心连到最右支路中心
      final firstCx = left + boxW / 2;
      final lastCx = left + (n - 1) * gap + boxW / 2;
      canvas.drawLine(Offset(firstCx, railTop), Offset(lastCx, railTop), wire);
      canvas.drawLine(Offset(firstCx, railBot), Offset(lastCx, railBot), wire);
      // 主竖线接汇流条中点
      canvas.drawLine(Offset(cx, topY), Offset(cx, railTop), wire);
      canvas.drawLine(Offset(cx, railBot), Offset(cx, bottomY), wire);
      for (int i = 0; i < n; i++) {
        final bx = left + i * gap;
        final branchCx = bx + boxW / 2;
        canvas.drawLine(Offset(branchCx, railTop),
            Offset(branchCx, midY - boxH / 2), wire);
        canvas.drawLine(Offset(branchCx, midY + boxH / 2),
            Offset(branchCx, railBot), wire);
        final rect = RRect.fromRectAndRadius(
            Rect.fromLTWH(bx, midY - boxH / 2, boxW, boxH),
            const Radius.circular(3));
        canvas.drawRRect(rect, resFill);
        canvas.drawRRect(rect, wire);
        // 20 宽矩形内放不下阻值，标在支路正下方汇流条之上
        _text(canvas, _fmt(list[i]), Offset(branchCx, railBot + 10),
            DcdcTheme.text, 9, center: true);
      }
      // 标注放在电阻组正上方（横向居中），避免横向越界画布
      final labelX = cx;
      _text(canvas, '$label ($method)', Offset(labelX, railTop - 12),
          DcdcTheme.accent, 10, center: true);
      if (total != null) {
        _text(canvas, '= ${_fmt(total)} kΩ', Offset(labelX, railBot + 24),
            DcdcTheme.accent, 10, center: true);
      }
    } else {
      // 串联：竖向堆叠，竖线相连；每个竖向长方形
      final n = list.length;
      const boxW = 24.0;
      final avail = bottomY - topY;
      final boxH = (avail - 12 * (n - 1)) / n;
      canvas.drawLine(Offset(cx, topY), Offset(cx, topY + 4), wire);
      for (int i = 0; i < n; i++) {
        final by = topY + 4 + i * (boxH + 12);
        if (i > 0) {
          canvas.drawLine(
              Offset(cx, by - 12), Offset(cx, by), wire);
        }
        final rect = RRect.fromRectAndRadius(
            Rect.fromLTWH(cx - boxW / 2, by, boxW, boxH),
            const Radius.circular(3));
        canvas.drawRRect(rect, resFill);
        canvas.drawRRect(rect, wire);
        // 窄矩形内放不下，阻值标在矩形右侧
        _text(canvas, _fmt(list[i]), Offset(cx + boxW / 2 + 8, by + boxH / 2),
            DcdcTheme.text, 9);
        if (i == 0) {
          _text(canvas, seriesSuffix.replaceFirst('{label}', label), Offset(cx, topY - 4),
              DcdcTheme.accent, 10, center: true);
        }
      }
      canvas.drawLine(Offset(cx, bottomY - 4), Offset(cx, bottomY), wire);
      if (total != null) {
        _text(canvas, '= ${_fmt(total)} kΩ',
            Offset(cx, bottomY + 10), DcdcTheme.accent, 10, center: true);
      }
    }
  }

  void _drawValue(Canvas canvas, double? total, double cx, double y, int side) {
    if (total == null) return;
    // 紧跟名称下方，同一右侧列
    _text(canvas, '${_fmt(total)} kΩ', Offset(cx + 22, y + 2), DcdcTheme.accent, 11);
  }

  static String _fmt(double v) {
    final s = v.abs() >= 100
        ? v.toStringAsFixed(1)
        : (v.abs() >= 10 ? v.toStringAsFixed(2) : v.toStringAsFixed(3));
    return s.contains('.') ? s.replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '') : s;
  }

  void _text(
    Canvas canvas,
    String s,
    Offset p,
    Color c,
    double size, {
    bool bold = false,
    bool center = false,
    TextAlign align = TextAlign.left,
  }) {
    final tp = TextPainter(
      text: TextSpan(
          text: s,
          style: TextStyle(
              color: c,
              fontSize: size,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
              fontFamily: 'SF Mono',
              letterSpacing: 0.2)),
      textAlign: align,
      textDirection: TextDirection.ltr,
    )..layout();
    // 居中/右对齐都必须按实际文本宽度换算起点，否则会画到画布外
    Offset pos = p;
    if (center) {
      pos = Offset(p.dx - tp.width / 2, p.dy - tp.height / 2);
    } else if (align == TextAlign.right) {
      pos = Offset(p.dx - tp.width, p.dy - tp.height / 2);
    }
    tp.paint(canvas, pos);
  }

  @override
  bool shouldRepaint(covariant _CircuitPainter old) =>
      old.tapLabel != tapLabel ||
      old.rtImplLabel != rtImplLabel ||
      old.seriesSuffix != seriesSuffix ||
      old.rt != rt ||
      old.rb != rb ||
      old.vout != vout ||
      old.vfb != vfb ||
      old.method != method ||
      old.rtParts != rtParts ||
      old.rbParts != rbParts ||
      old.rtMethod != rtMethod ||
      old.rbMethod != rbMethod;
}
