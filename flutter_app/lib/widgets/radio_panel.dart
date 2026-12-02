/// 复古收音机面板组件库（全局统一复用）
///
/// 视觉语言：胡桃木机壳 + 拉丝金属面板 + 奶黄透光刻度窗 + 指示灯 + 琴键。
/// 所有页面共用这三个元素，保证整体协调：
///   RadioPanel  → 木壳包金属面板的容器（替代普通 Card）
///   DialWindow  → 奶黄透光读数窗（大号等宽读数，像收音机频率窗）
///   PilotLamp   → 指示灯（电源/状态）
library;

import 'package:flutter/material.dart';
import '../theme.dart';

/// 木壳包金属面板容器：外层胡桃木纹边，内层金属面板，上沿高光、下沿暗影。
/// 比普通 Card 更有「实体机箱」感，所有页面的分区都用它。
class RadioPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  /// 模块色（用于面板左上角小指示条）
  final Color accentColor;
  final String? badge;

  const RadioPanel({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.accentColor = DcdcTheme.accent,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      padding: const EdgeInsets.all(3), // 木壳厚度
      decoration: BoxDecoration(
        // 胡桃木机壳：竖向木纹渐变
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF3A2A1A), Color(0xFF2A1E12), Color(0xFF1A120A)],
        ),
        borderRadius: BorderRadius.circular(DcdcTheme.radius + 2),
        boxShadow: const [
          BoxShadow(color: Color(0x88000000), offset: Offset(0, 4), blurRadius: 10),
          BoxShadow(color: Color(0x1AFFFFFF), offset: Offset(0, -1), blurRadius: 0),
        ],
      ),
      child: Container(
        padding: padding ?? const EdgeInsets.all(16),
        decoration: BoxDecoration(
          // 金属面板：上亮下暗拉丝
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF2A241C), DcdcTheme.panel, Color(0xFF1A1510)],
            stops: [0.0, 0.25, 1.0],
          ),
          borderRadius: BorderRadius.circular(DcdcTheme.radius),
          border: Border.all(color: DcdcTheme.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (badge != null) ...[
              _NamePlate(badge!, accentColor),
              const SizedBox(height: 12),
            ],
            child,
          ],
        ),
      ),
    );
  }
}

/// 金属铭牌：奶黄底 + 深字 + 模块色指示条（面板标题）
class _NamePlate extends StatelessWidget {
  final String text;
  final Color accentColor;
  const _NamePlate(this.text, this.accentColor);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [DcdcTheme.dialBg, Color(0xFFD9C99A)],
        ),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: const Color(0xFF6B5A3A)),
        boxShadow: const [
          BoxShadow(color: Color(0x55000000), offset: Offset(0, 1), blurRadius: 2),
        ],
      ),
      child: Row(children: [
        Container(
          width: 4, height: 14,
          decoration: BoxDecoration(color: accentColor, borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: DcdcTheme.dialInk,
              letterSpacing: 0.8,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ]),
    );
  }
}

/// 奶黄透光读数窗：像收音机频率窗，大号等宽数值 + 可选单位/标签。
/// 用于展示「当前选中方案」的关键读数，替代普通 Text。
class DialWindow extends StatelessWidget {
  final String value;
  final String? label;
  final String? unit;
  final Color? valueColor;
  final double fontSize;

  const DialWindow({
    super.key,
    required this.value,
    this.label,
    this.unit,
    this.valueColor,
    this.fontSize = 32,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 7, 10, 7),
      decoration: BoxDecoration(
        // 奶黄透光底 + 上亮下暗模拟背光
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [DcdcTheme.dialBg, DcdcTheme.dialBg, Color(0xFFD9C99A)],
          stops: [0.0, 0.75, 1.0],
        ),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xFF2C241A), width: 2),
        boxShadow: const [
          BoxShadow(color: Color(0xAA000000), offset: Offset(0, 2), blurRadius: 4),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (label != null) ...[
            Text(
              label!,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Color(0xFF4A3E28),
                letterSpacing: 0.6,
              ),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                value,
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontSize: fontSize,
                  fontWeight: FontWeight.w800,
                  color: valueColor ?? DcdcTheme.dialInk,
                  fontFamily: 'SF Mono',
                  letterSpacing: 1.0,
                  height: 1.0,
                ),
                maxLines: 1,
              ),
            ),
          ),
          if (unit != null) ...[
            const SizedBox(width: 8),
            Text(
              unit!,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xFF4A3E28),
                fontFamily: 'SF Mono',
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// 指示灯：发光圆点，像收音机电源灯。替代各页面的小圆点装饰。
class PilotLamp extends StatelessWidget {
  final Color color;
  final double size;
  final bool on;

  const PilotLamp({
    super.key,
    this.color = DcdcTheme.accent,
    this.size = 8,
    this.on = true,
  });

  @override
  Widget build(BuildContext context) {
    final c = on ? color : DcdcTheme.border;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        // 灯泡：中心亮、边缘暗
        gradient: RadialGradient(
          center: const Alignment(-0.3, -0.3),
          colors: [c.withValues(alpha: 1.0), c.withValues(alpha: 0.6)],
        ),
        border: Border.all(color: const Color(0xFF0A0806), width: 1),
        boxShadow: on
            ? [BoxShadow(color: c.withValues(alpha: 0.7), blurRadius: size, spreadRadius: 1)]
            : null,
      ),
    );
  }
}

/// 琴键按钮：横向长条，上亮下暗，按下时下沉。用于次级操作（复制/导出）。
class PianoKeyButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final Color accentColor;

  const PianoKeyButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.accentColor = DcdcTheme.chrome,
  });

  @override
  Widget build(BuildContext context) {
    return _PianoKeyState(label: label, icon: icon, onPressed: onPressed, accentColor: accentColor);
  }
}

class _PianoKeyState extends StatefulWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final Color accentColor;
  const _PianoKeyState({required this.label, this.icon, this.onPressed, required this.accentColor});

  @override
  State<_PianoKeyState> createState() => _PianoKeyStateState();
}

class _PianoKeyStateState extends State<_PianoKeyState> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    return GestureDetector(
      onTapDown: enabled ? (_) => setState(() => _down = true) : null,
      onTapUp: enabled ? (_) => setState(() => _down = false) : null,
      onTapCancel: enabled ? () => setState(() => _down = false) : null,
      onTap: widget.onPressed,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 80),
        transform: Matrix4.translationValues(0, _down ? 2 : 0, 0),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          // 琴键：上亮下暗
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: _down
                ? const [Color(0xFF2A241C), Color(0xFF3A3024)]
                : const [Color(0xFF3A3024), Color(0xFF2A241C)],
          ),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: enabled ? widget.accentColor.withValues(alpha: 0.6) : DcdcTheme.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.icon != null) ...[
              Icon(widget.icon, size: 15, color: widget.accentColor),
              const SizedBox(width: 6),
            ],
            Text(
              widget.label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: enabled ? widget.accentColor : DcdcTheme.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 复古录音机按键（选项 chip）：立体琴键质感。
/// 顶部高光、底部暗影、按下下沉；选中时下陷 + 顶部指示灯条发光。
/// 全局统一替代散落的平铺 chip。
class VintageKey extends StatefulWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color accentColor;
  const VintageKey({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.accentColor = DcdcTheme.accent,
  });

  @override
  State<VintageKey> createState() => _VintageKeyState();
}

class _VintageKeyState extends State<VintageKey> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final ac = widget.accentColor;
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(0, _down || widget.selected ? 1.5 : 0, 0),
        padding: const EdgeInsets.fromLTRB(12, 7, 12, 7),
        decoration: BoxDecoration(
          // 琴键立体渐变：未选中凸起（上亮下暗），选中下陷（上暗下亮反转）
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: widget.selected
                ? const [Color(0xFF241E16), Color(0xFF3A3020)]
                : const [Color(0xFF3A3228), Color(0xFF241E16)],
          ),
          borderRadius: BorderRadius.circular(5),
          border: Border.all(
            color: widget.selected ? ac : const Color(0xFF2E2519),
            width: widget.selected ? 1.5 : 1.0,
          ),
          boxShadow: widget.selected
              ? [
                  BoxShadow(color: ac.withValues(alpha: 0.35), blurRadius: 6, spreadRadius: 0.5),
                  const BoxShadow(color: Color(0x66000000), offset: Offset(0, 1), blurRadius: 2),
                ]
              : const [
                  BoxShadow(color: Color(0x66000000), offset: Offset(0, 2), blurRadius: 3),
                  BoxShadow(color: Color(0x22FFFFFF), offset: Offset(0, -1), blurRadius: 0),
                ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 顶部指示灯：选中时点亮，像录音机按键上的小灯
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.selected ? ac : const Color(0xFF1A1510),
                boxShadow: widget.selected
                    ? [BoxShadow(color: ac.withValues(alpha: 0.8), blurRadius: 4)]
                    : null,
              ),
            ),
            const SizedBox(width: 7),
            // 英文标签更长，Flexible 防止在窄盒里溢出
            Flexible(
              child: Text(
              widget.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: widget.selected ? FontWeight.w700 : FontWeight.w500,
                color: widget.selected ? ac : DcdcTheme.text,
                letterSpacing: 0.2,
              ),
            ),
            ),
          ],
        ),
      ),
    );
  }
}
