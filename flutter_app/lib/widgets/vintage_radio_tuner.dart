/// 复古收音机 / 黑白电视调谐波段滑块 (Vintage Radio / TV Tuner Band Slider)
///
/// 硬件工程师调台仪式感：
/// - 预设档位卡槽：全部/自动 (Auto), 4.7k, 10k, 20k, 22k, 47k, 49.9k, 100k
/// - 刻度面板：复古收音机调谐频段标尺、主刻度与副刻度、琥珀金透光游标
/// - 智能适配：针对小 Vout (K < 1) 场景，高亮提示 47k (高阻降功耗) 与 4.7k (低压抗噪)
/// - 交互：支持点按档位直达、平滑拖拽游标吸附档位
library;

import 'package:flutter/material.dart';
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
    final currentGear = VintageRadioTuner.gears[_targetIndex];

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0F151C), // 仪器机壳底
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: DcdcTheme.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x66000000),
            offset: Offset(0, 3),
            blurRadius: 6,
          ),
          BoxShadow(
            color: Color(0x22FFFFFF),
            offset: Offset(0, 0.5),
            blurRadius: 0,
          ),
        ],
      ),
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── 顶部仪表头：复古调谐标牌 + 当前波段指示灯 ──
          Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: DcdcTheme.accent,
                  boxShadow: [
                    BoxShadow(
                      color: DcdcTheme.accent.withValues(alpha: 0.8),
                      blurRadius: 5,
                      spreadRadius: 1,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'RB TUNER BAND',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: DcdcTheme.accent,
                    letterSpacing: 1.0,
                    fontFamily: 'SF Mono',
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (widget.isLowK)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2C2210),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: DcdcTheme.accent.withValues(alpha: 0.6)),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.bolt, size: 10, color: DcdcTheme.accent),
                      SizedBox(width: 2),
                      Text(
                        'K<1 低压优选',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          color: DcdcTheme.accent,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),

          // ── 核心标尺窗体：刻度线 + 游标吸附 ──
          LayoutBuilder(
            builder: (context, constraints) {
              final totalGears = VintageRadioTuner.gears.length;
              final width = constraints.maxWidth;
              // 游标位置计算
              final stepWidth = (width - 24) / (totalGears - 1);
              final needleX = 12 + _targetIndex * stepWidth;

              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragUpdate: (details) {
                  final localX = (details.localPosition.dx - 12).clamp(0.0, width - 24);
                  final nearestIndex = (localX / stepWidth).round().clamp(0, totalGears - 1);
                  if (nearestIndex != _targetIndex) {
                    _onGearSelected(nearestIndex);
                  }
                },
                child: Container(
                  height: 52,
                  decoration: BoxDecoration(
                    color: const Color(0xFF090D12), // 调谐窗口透光底
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0xFF1E2833)),
                  ),
                  child: Stack(
                    children: [
                      // 背景刻度标尺（CustomPaint 绘制复古仪器刻度）
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _RetroScalePainter(
                            totalGears: totalGears,
                            selectedIndex: _targetIndex,
                            isLowK: widget.isLowK,
                          ),
                        ),
                      ),

                      // 游标指示器（亮铜/琥珀发光游标）
                      AnimatedPositioned(
                        duration: const Duration(milliseconds: 160),
                        curve: Curves.easeOutCubic,
                        left: needleX - 1.5,
                        top: 0,
                        bottom: 0,
                        child: Container(
                          width: 3,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFF9500),
                            borderRadius: BorderRadius.circular(1.5),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFFF9500).withValues(alpha: 0.9),
                                blurRadius: 6,
                                spreadRadius: 1,
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                width: 7,
                                height: 5,
                                decoration: const BoxDecoration(
                                  color: Color(0xFFFFB340),
                                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(2)),
                                ),
                              ),
                              Container(
                                width: 7,
                                height: 5,
                                decoration: const BoxDecoration(
                                  color: Color(0xFFFFB340),
                                  borderRadius: BorderRadius.vertical(top: Radius.circular(2)),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // 可点击档位区域（对齐文字标签并捕获点击）
                      Positioned.fill(
                        child: Row(
                          children: List.generate(totalGears, (i) {
                            return Expanded(
                              child: InkWell(
                                onTap: () => _onGearSelected(i),
                                splashColor: Colors.transparent,
                                hoverColor: DcdcTheme.accent.withValues(alpha: 0.05),
                                child: const SizedBox.expand(),
                              ),
                            );
                          }),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 6),

          // ── 档位快捷标签行：方便直接点按且保留文本选择（兼容测试与无障碍） ──
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: List.generate(VintageRadioTuner.gears.length, (i) {
              final g = VintageRadioTuner.gears[i];
              final isSel = _targetIndex == i;
              final highlightLowK = widget.isLowK && g.isSpecialLowK;

              return InkWell(
                onTap: () => _onGearSelected(i),
                borderRadius: BorderRadius.circular(4),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  decoration: BoxDecoration(
                    color: isSel
                        ? DcdcTheme.accentDim
                        : (highlightLowK
                            ? const Color(0xFF2A2012)
                            : const Color(0xFF131A22)),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                      color: isSel
                          ? DcdcTheme.accent
                          : (highlightLowK
                              ? DcdcTheme.accent.withValues(alpha: 0.5)
                              : DcdcTheme.border),
                      width: isSel ? 1.2 : 1.0,
                    ),
                  ),
                  child: Text(
                    g.label,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
                      color: isSel
                          ? DcdcTheme.accent
                          : (highlightLowK ? const Color(0xFFFFD166) : DcdcTheme.text),
                      fontFamily: 'SF Mono',
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 8),

          // ── 底部液晶/调谐说明条（说明当前档位在硬件工程中的定位） ──
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFF070B0E),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: const Color(0xFF19222C)),
            ),
            child: Row(
              children: [
                Text(
                  'TUNED: [ ${currentGear.label} ]',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: DcdcTheme.accent,
                    fontFamily: 'SF Mono',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    currentGear.hint,
                    style: TextStyle(
                      fontSize: 11,
                      color: DcdcTheme.muted.withValues(alpha: 0.85),
                      height: 1.2,
                    ),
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

/// 绘制收音机波段仪表面板刻度（主刻度、副刻度、底栏导轨）
class _RetroScalePainter extends CustomPainter {
  final int totalGears;
  final int selectedIndex;
  final bool isLowK;

  const _RetroScalePainter({
    required this.totalGears,
    required this.selectedIndex,
    required this.isLowK,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = const Color(0xFF263545)
      ..strokeWidth = 1.0;

    final subTickPaint = Paint()
      ..color = const Color(0xFF1A2430)
      ..strokeWidth = 0.8;

    final majorTickPaint = Paint()
      ..color = const Color(0xFF5A728A)
      ..strokeWidth = 1.2;

    final goldTickPaint = Paint()
      ..color = const Color(0xFFE5A133)
      ..strokeWidth = 1.4;

    // 绘制中轨槽线
    final railY = size.height * 0.48;
    canvas.drawLine(
      Offset(10, railY),
      Offset(size.width - 10, railY),
      linePaint,
    );

    final stepWidth = (size.width - 24) / (totalGears - 1);

    for (int i = 0; i < totalGears; i++) {
      final x = 12 + i * stepWidth;
      final isSel = i == selectedIndex;
      final isSpecial = isLowK && (i == 1 || i == 5); // 4.7k 与 47k

      // 绘制主刻度线
      final paint = (isSel || isSpecial) ? goldTickPaint : majorTickPaint;
      canvas.drawLine(
        Offset(x, 6),
        Offset(x, 20),
        paint,
      );
      canvas.drawLine(
        Offset(x, size.height - 20),
        Offset(x, size.height - 6),
        paint,
      );

      // 绘制相邻档位之间的细分副刻度（收音机频率微调刻度感）
      if (i < totalGears - 1) {
        final subStep = stepWidth / 3;
        for (int s = 1; s <= 2; s++) {
          final subX = x + s * subStep;
          canvas.drawLine(
            Offset(subX, 10),
            Offset(subX, 16),
            subTickPaint,
          );
          canvas.drawLine(
            Offset(subX, size.height - 16),
            Offset(subX, size.height - 10),
            subTickPaint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _RetroScalePainter oldDelegate) {
    return oldDelegate.totalGears != totalGears ||
        oldDelegate.selectedIndex != selectedIndex ||
        oldDelegate.isLowK != isLowK;
  }
}
