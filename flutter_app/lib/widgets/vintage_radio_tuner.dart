/// 复古收音机 / 黑白电视调谐波段滑块 (Vintage Radio / TV Tuner Band Slider)
///
/// 硬件工程师调台仪式感：
/// - 预设档位卡槽：全部/自动 (Auto), 4.7k, 10k, 20k, 22k, 47k, 49.9k, 100k
/// - 刻度面板：复古收音机调谐频段标尺、主刻度与副刻度、琥珀金透光游标
/// - 智能适配：针对小 Vout (K < 1) 场景，高亮提示 47k (高阻降功耗) 与 4.7k (低压抗噪)
/// - 交互：支持点按档位直达、平滑拖拽游标吸附档位
library;

import 'dart:math' as Math;

import 'package:flutter/material.dart';
import '../l10n/l10n_x.dart';
import '../theme.dart';

class RbGearDef {
  final double? value;
  final String label;
  final String code;
  final String hint;
  final bool isSpecialLowK; // 是否为应对小 Vout (K < 1) 的特性推荐档位

  const RbGearDef({
    required this.value,
    required this.label,
    required this.code,
    required this.hint,
    this.isSpecialLowK = false,
  });
}

class VintageRadioTuner extends StatefulWidget {
  final double? selectedRb;
  final ValueChanged<double?> onRbChanged;
  final bool isLowK; // 目标 Vout / VFB 使得 K < 1

  const VintageRadioTuner({
    super.key,
    required this.selectedRb,
    required this.onRbChanged,
    this.isLowK = false,
  });

  static const List<RbGearDef> gears = [
    RbGearDef(
      value: null,
      label: '全部推荐',
      code: 'Auto',
      hint: '全系列自动搜寻最优解',
    ),
    RbGearDef(
      value: 4.7,
      label: '4.7k',
      code: '4.7k',
      hint: '低压大动态·抗噪佳',
      isSpecialLowK: true,
    ),
    RbGearDef(
      value: 10.0,
      label: '10k',
      code: '10k',
      hint: '经典通用·最常用料',
    ),
    RbGearDef(
      value: 20.0,
      label: '20k',
      code: '20k',
      hint: '工业标准阻值',
    ),
    RbGearDef(
      value: 22.0,
      label: '22k',
      code: '22k',
      hint: '低静态电流·省电',
    ),
    RbGearDef(
      value: 47.0,
      label: '47k',
      code: '47k',
      hint: '小Vout/K<1·高阻省电',
      isSpecialLowK: true,
    ),
    RbGearDef(
      value: 49.9,
      label: '49.9k',
      code: '49.9k',
      hint: '1%精密标准料',
    ),
    RbGearDef(
      value: 100.0,
      label: '100k',
      code: '100k',
      hint: '微功耗·超低漏电',
    ),
  ];

  @override
  State<VintageRadioTuner> createState() => _VintageRadioTunerState();
}

class _VintageRadioTunerState extends State<VintageRadioTuner> {
  int _targetIndex = 0;

  /// 档位说明按当前语言取值（gears 里的 hint 是中文占位，不直接显示）。
  static String _gearHint(S s, String code) => switch (code) {
        'Auto' => s.tunerAllDesc,
        '4.7k' => s.tunerGear1,
        '10k' => s.tunerGear2,
        '20k' => s.tunerGear3,
        '22k' => s.tunerGear4,
        '47k' => s.tunerGear5,
        '49.9k' => s.tunerGear6,
        '100k' => s.tunerGear7,
        _ => '',
      };

  static String _gearLabel(S s, String code, String fallback) =>
      code == 'Auto' ? s.tunerAll : fallback;

  @override
  void initState() {
    super.initState();
    _targetIndex = _findCurrentIndex(widget.selectedRb);
  }

  @override
  void didUpdateWidget(covariant VintageRadioTuner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedRb != widget.selectedRb) {
      _targetIndex = _findCurrentIndex(widget.selectedRb);
    }
  }

  int _findCurrentIndex(double? rb) {
    if (rb == null) return 0;
    for (int i = 0; i < VintageRadioTuner.gears.length; i++) {
      final g = VintageRadioTuner.gears[i];
      if (g.value != null && (g.value! - rb).abs() < 0.05) {
        return i;
      }
    }
    return 0;
  }

  void _onGearSelected(int index) {
    final idx = index.clamp(0, VintageRadioTuner.gears.length - 1);
    setState(() => _targetIndex = idx);
    widget.onRbChanged(VintageRadioTuner.gears[idx].value);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final currentGear = VintageRadioTuner.gears[_targetIndex];
    final totalGears = VintageRadioTuner.gears.length;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1A1612), // 胡桃木机壳底
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF3A2E22)),
        boxShadow: const [
          BoxShadow(color: Color(0x66000000), offset: Offset(0, 3), blurRadius: 6),
          BoxShadow(color: Color(0x22FFFFFF), offset: Offset(0, 0.5), blurRadius: 0),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── 顶部铭牌：金属标牌样式 ──
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFD9C99A), Color(0xFFB8A472)],
              ),
              borderRadius: BorderRadius.circular(3),
              border: Border.all(color: const Color(0xFF6B5A3A)),
            ),
            child: Row(
              children: [
                const Text(
                  'RB TUNER',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF2A2214),
                    letterSpacing: 1.6,
                    fontFamily: 'SF Mono',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.isLowK ? s.tunerBandPrefix(currentGear.code) : 'BAND · ${currentGear.code}',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: widget.isLowK ? _RetroScalePainter.needle : const Color(0xFF4A3E28),
                      letterSpacing: 0.8,
                      fontFamily: 'SF Mono',
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                // 电源指示灯（随 K<1 变色提示）
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: widget.isLowK ? _RetroScalePainter.needle : const Color(0xFF7ABA5A),
                    boxShadow: [
                      BoxShadow(
                        color: (widget.isLowK ? _RetroScalePainter.needle : const Color(0xFF7ABA5A))
                            .withValues(alpha: 0.8),
                        blurRadius: 5,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // ── 核心：刻度窗 + 旋钮 ──
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // 刻度窗（奶黄透光底板 + 红针）
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final width = constraints.maxWidth;
                    final stepWidth = (width - 24) / (totalGears - 1);
                    final needleX = 12 + _targetIndex * stepWidth;

                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onHorizontalDragUpdate: (details) {
                        final localX = (details.localPosition.dx - 12).clamp(0.0, width - 24);
                        final nearestIndex = (localX / stepWidth).round().clamp(0, totalGears - 1);
                        if (nearestIndex != _targetIndex) _onGearSelected(nearestIndex);
                      },
                      onTapUp: (details) {
                        final localX = (details.localPosition.dx - 12).clamp(0.0, width - 24);
                        final nearestIndex = (localX / stepWidth).round().clamp(0, totalGears - 1);
                        _onGearSelected(nearestIndex);
                      },
                      child: Container(
                        height: 58,
                        decoration: BoxDecoration(
                          color: const Color(0xFF0A0806),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: const Color(0xFF2C241A), width: 2),
                          // 刻度窗内凹感：用深色粗边框 + 上沿暗影模拟
                          boxShadow: const [
                            BoxShadow(color: Color(0xAA000000), offset: Offset(0, 1), blurRadius: 0, spreadRadius: 1),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: Stack(
                            children: [
                              Positioned.fill(
                                child: CustomPaint(
                                  painter: _RetroScalePainter(
                                    totalGears: totalGears,
                                    selectedIndex: _targetIndex,
                                    isLowK: widget.isLowK,
                                    labels: VintageRadioTuner.gears.map((g) => g.code).toList(),
                                  ),
                                ),
                              ),
                              // 红针：贯穿刻度窗，带阴影
                              AnimatedPositioned(
                                duration: const Duration(milliseconds: 180),
                                curve: Curves.easeOutCubic,
                                left: needleX - 1,
                                top: 4,
                                bottom: 4,
                                child: Container(
                                  width: 2,
                                  decoration: BoxDecoration(
                                    color: _RetroScalePainter.needle,
                                    borderRadius: BorderRadius.circular(1),
                                    boxShadow: [
                                      BoxShadow(
                                        color: _RetroScalePainter.needle.withValues(alpha: 0.5),
                                        blurRadius: 3,
                                        spreadRadius: 0.5,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              // 刻度窗玻璃高光
                              Positioned.fill(
                                child: IgnorePointer(
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [
                                          Colors.white.withValues(alpha: 0.10),
                                          Colors.transparent,
                                          Colors.transparent,
                                          Colors.white.withValues(alpha: 0.04),
                                        ],
                                        stops: const [0.0, 0.25, 0.8, 1.0],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              // 透明可点击档位层：刻度盘已印标签，这里放隐形 Text
                              // 供 find.text / 无障碍定位与点击（视觉完全透明）
                              Positioned.fill(
                                child: Row(
                                  children: List.generate(totalGears, (i) {
                                    return Expanded(
                                      child: Semantics(
                                        label: _gearLabel(s, VintageRadioTuner.gears[i].code, VintageRadioTuner.gears[i].label),
                                        button: true,
                                        selected: i == _targetIndex,
                                        child: GestureDetector(
                                          behavior: HitTestBehavior.opaque,
                                          onTap: () => _onGearSelected(i),
                                          child: Center(
                                            child: Text(
                                              _gearLabel(s, VintageRadioTuner.gears[i].code, VintageRadioTuner.gears[i].label),
                                              style: const TextStyle(
                                                fontSize: 11,
                                                color: Colors.transparent,
                                                height: 1.0,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    );
                                  }),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 12),
              // 实体旋钮
              _VintageKnob(
                index: _targetIndex,
                total: totalGears,
                onChanged: _onGearSelected,
              ),
            ],
          ),
          const SizedBox(height: 8),

          // ── 底部说明条（保留文本标签供测试 find.text 与无障碍）──
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFF0D0A07),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: const Color(0xFF2A221A)),
            ),
            child: Row(
              children: [
                Text(
                  'TUNED: [ ${_gearLabel(s, currentGear.code, currentGear.label)} ]',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFF3E9C6),
                    fontFamily: 'SF Mono',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _gearHint(s, currentGear.code),
                    style: const TextStyle(fontSize: 11, color: Color(0xFFB8A472), height: 1.2),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 复古收音机刻度盘面板（奶黄透光底 + 黑色刻度 + 档位标签印字）
class _RetroScalePainter extends CustomPainter {
  final int totalGears;
  final int selectedIndex;
  final bool isLowK;
  final List<String> labels;

  _RetroScalePainter({
    required this.totalGears,
    required this.selectedIndex,
    required this.isLowK,
    required this.labels,
  });

  static const dialBg = Color(0xFFF3E9C6);     // 奶黄透光底板
  static const dialBgDark = Color(0xFFD9C99A); // 底板下沿阴影
  static const ink = Color(0xFF1C1A16);        // 印刷黑
  static const inkSoft = Color(0xFF5A5240);    // 次级印刷
  static const needle = Color(0xFFD42B1F);     // 经典红针

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;

    // 底板：奶黄透光，上亮下暗，模拟背光
    final bg = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: const [dialBg, dialBg, dialBgDark],
        stops: const [0.0, 0.75, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, w, h), const Radius.circular(4)), bg);

    // 上下印刷框线
    final frame = Paint()
      ..color = ink.withValues(alpha: 0.55)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;
    canvas.drawLine(const Offset(8, 8), Offset(w - 8, 8), frame);
    canvas.drawLine(Offset(8, h - 8), Offset(w - 8, h - 8), frame);

    final major = Paint()
      ..color = ink
      ..strokeWidth = 1.4;
    final sub = Paint()
      ..color = inkSoft
      ..strokeWidth = 0.9;
    final textPaint = TextPainter(
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    );

    final stepWidth = (w - 24) / (totalGears - 1);
    // 刻度区域：上 1/3 画主刻度，中轨线，下 1/3 画档位标签
    final tickTop = 12.0, tickBottom = 26.0;
    final railY = 30.0;
    final labelY = 36.0;

    // 中轨线
    canvas.drawLine(Offset(10, railY), Offset(w - 10, railY), major);

    for (int i = 0; i < totalGears; i++) {
      final x = 12 + i * stepWidth;
      final isSel = i == selectedIndex;
      final isSpecial = isLowK && (i == 1 || i == 5);

      // 主刻度：长竖线，选中/特殊档加粗
      canvas.drawLine(
        Offset(x, tickTop),
        Offset(x, tickBottom),
        isSel || isSpecial
            ? (Paint()
                ..color = isSel ? needle : ink
                ..strokeWidth = 2.2)
            : major,
      );

      // 细分副刻度：相邻两档之间 5 格，像收音机频率微调
      if (i < totalGears - 1) {
        final subStep = stepWidth / 6;
        for (int s = 1; s < 6; s++) {
          final subX = x + s * subStep;
          final long = s == 3;
          canvas.drawLine(
            Offset(subX, tickBottom - (long ? 9 : 5)),
            Offset(subX, tickBottom),
            sub,
          );
        }
      }

      // 档位标签：印在刻度下方，用短码（Auto/4.7k/…）避免窄盘重叠
      textPaint.text = TextSpan(
        text: labels[i],
        style: TextStyle(
          fontSize: 8.5,
          fontWeight: isSel ? FontWeight.w800 : FontWeight.w600,
          color: isSel ? needle : ink,
          fontFamily: 'SF Mono',
          letterSpacing: 0.1,
        ),
      );
      textPaint.layout();
      // 标签横向居中于刻度，首尾两个贴边对齐避免出框
      double tx;
      if (i == 0) {
        tx = 6.0;
      } else if (i == totalGears - 1) {
        tx = w - 6 - textPaint.width;
      } else {
        tx = x - textPaint.width / 2;
      }
      textPaint.paint(canvas, Offset(tx, labelY));
    }
  }

  @override
  bool shouldRepaint(covariant _RetroScalePainter oldDelegate) {
    return oldDelegate.totalGears != totalGears ||
        oldDelegate.selectedIndex != selectedIndex ||
        oldDelegate.isLowK != isLowK;
  }
}

/// 复古旋钮：金属倒角圆盘 + 齿纹外圈 + 指示刻线 + 中心帽
class _VintageKnob extends StatelessWidget {
  final int index;
  final int total;
  final ValueChanged<int> onChanged;

  const _VintageKnob({
    required this.index,
    required this.total,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    // 旋钮角度：第一档 -135°，最后一档 +135°，共 270° 行程
    final angle = -135.0 + (index / (total - 1)) * 270.0;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanUpdate: (d) {
        // 拖拽：按水平位移换算档位
        final delta = d.delta.dx;
        if (delta.abs() < 2) return;
        final next = (index + (delta > 0 ? 1 : -1)).clamp(0, total - 1);
        if (next != index) onChanged(next);
      },
      onTapUp: (d) {
        // 点旋钮右半边进一档，左半边退一档
        final next = (index + (d.localPosition.dx > 32 ? 1 : -1)).clamp(0, total - 1);
        onChanged(next);
      },
      child: SizedBox(
        width: 64,
        height: 64,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // 旋钮周围的固定刻度点（面板上印的小圆点，指示档位位置）
            ...List.generate(total, (i) {
              final a = (-135.0 + (i / (total - 1)) * 270.0) * 3.14159 / 180;
              final r = 30.0;
              final isCur = i == index;
              return Positioned(
                left: 32 + r * Math.cos(a) - 2,
                top: 32 + r * Math.sin(a) - 2,
                child: Container(
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isCur ? _RetroScalePainter.needle : DcdcTheme.border,
                  ),
                ),
              );
            }),
            // 旋钮本体
            Transform.rotate(
              angle: angle * 3.14159 / 180,
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const RadialGradient(
                    center: Alignment(-0.3, -0.35),
                    radius: 0.9,
                    colors: [Color(0xFF4A4F58), Color(0xFF1E2228), Color(0xFF0C0E12)],
                    stops: [0.0, 0.55, 1.0],
                  ),
                  boxShadow: const [
                    BoxShadow(color: Color(0xAA000000), offset: Offset(0, 3), blurRadius: 5),
                    BoxShadow(color: Color(0x33FFFFFF), offset: Offset(0, -1), blurRadius: 1),
                  ],
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // 外圈齿纹
                    CustomPaint(size: const Size(52, 52), painter: _KnobRidgesPainter()),
                    // 指示刻线（从中心指向 12 点）
                    Positioned(
                      top: 5,
                      child: Container(
                        width: 3,
                        height: 14,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3E9C6),
                          borderRadius: BorderRadius.circular(1.5),
                          boxShadow: [
                            BoxShadow(color: const Color(0xFFF3E9C6).withValues(alpha: 0.6), blurRadius: 3),
                          ],
                        ),
                      ),
                    ),
                    // 中心帽
                    Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const RadialGradient(
                          colors: [Color(0xFF8A9099), Color(0xFF2A2E34)],
                        ),
                        border: Border.all(color: const Color(0xFF121418), width: 1),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 旋钮外圈齿纹（滚花效果）
class _KnobRidgesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 1.5;
    final p = Paint()
      ..color = const Color(0x55FFFFFF)
      ..strokeWidth = 1.0;
    for (int i = 0; i < 36; i++) {
      final a = i * 3.14159 * 2 / 36;
      canvas.drawLine(
        Offset(c.dx + (r - 3) * Math.cos(a), c.dy + (r - 3) * Math.sin(a)),
        Offset(c.dx + r * Math.cos(a), c.dy + r * Math.sin(a)),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
