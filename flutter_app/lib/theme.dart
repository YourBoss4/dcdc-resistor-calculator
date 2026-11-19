import 'package:flutter/material.dart';

/// 深色精密仪器风设计系统
/// 石墨底 + 琥珀金 + 信号绿 + 冷白等宽数值 —— 示波器/电源仪表面板质感。
/// 信息架构沿用 V4_mobile.html（结果卡片/电路示意），但视觉语言完全重做，
/// 彻底避开烂大街的紫蓝渐变。遵循 Apple Design：craft / clarity / 克制动效。
class DcdcTheme {
  // 色板
  static const Color canvas = Color(0xFF0B1015);      // 石墨底（最外层）
  static const Color bg = canvas;                     // 兼容别名（各页面用 bg 指画布底）
  static const Color surface = Color(0xFF141C24);     // 面板底
  static const Color panel = Color(0xFF1A242E);       // 卡片
  static const Color panelHi = Color(0xFF202C38);     // 卡片悬浮/KV
  static const Color border = Color(0xFF2A3947);      // 细线框
  static const Color accent = Color(0xFFF5A623);      // 琥珀金（主色/走线/按钮）
  static const Color accentDim = Color(0xFF6B4E1E);   // 琥珀暗（按下态）
  static const Color signal = Color(0xFF7ED957);      // 信号绿（零误差/节点/正常）
  static const Color signalBg = Color(0xFF1E3320);
  static const Color warn = Color(0xFFF5A623);        // 过压=琥珀（可接受裕量）
  static const Color warnBg = Color(0xFF332813);
  static const Color danger = Color(0xFFFF6B6B);      // 欠压=红（最差）
  static const Color dangerBg = Color(0xFF3A1E22);
  static const Color frostBlue = Color(0xFF64B5F6);  // 冰霜冷蓝（欠压起点）
  static const Color deepBlue = Color(0xFF1E88E5);   // 深海冷蓝（严重欠压）
  static const Color frostBg = Color(0xFF142436);    // 冷蓝背景
  static const Color text = Color(0xFFE8EDF2);        // 冷白主文字
  static const Color muted = Color(0xFF8FA0B0);       // 次要文字
  static const Color wire = Color(0xFFF5A623);        // 电路走线
  static const Color gridLine = Color(0xFF1E2A35);    // 画布网格

  /// 结果冷暖物理渐变色彩系统：
  /// - 零/近零极优 (|err| <= 0.15%): 信号绿 (翡翠绿 #7ED957)
  /// - 超压 (err > 0, 暖色): 从琥珀暖橙 (#F5A623) 平滑渐变至危险红 (#FF453A)
  /// - 欠压 (err < 0, 冷色): 从冰霜浅蓝 (#64B5F6) 平滑渐变至深海冷蓝 (#1E88E5)
  static Color errorColor(double errPercent) {
    final absErr = errPercent.abs();
    if (absErr <= 0.15) {
      return signal; // 翡翠绿 0误差/极优
    }
    if (errPercent > 0) {
      // 超压 (暖色): 0.15% -> 3.0% 渐变从琥珀橙到红
      final t = ((errPercent - 0.15) / 2.85).clamp(0.0, 1.0);
      return Color.lerp(const Color(0xFFF5A623), const Color(0xFFFF453A), t)!;
    } else {
      // 欠压 (冷色): -0.15% -> -3.0% 渐变从冰霜蓝到冷海蓝
      final t = ((-errPercent - 0.15) / 2.85).clamp(0.0, 1.0);
      return Color.lerp(frostBlue, deepBlue, t)!;
    }
  }

  static Color errorBg(double errPercent) {
    return errorColor(errPercent).withValues(alpha: 0.16);
  }

  static const double radius = 14;
  static const double radiusSm = 9;

  // 克制、分层的阴影（仪器面板的悬浮感，不用大模糊）
  static List<BoxShadow> get shadow => [
        const BoxShadow(color: Color(0x99000000), blurRadius: 18,
            offset: Offset(0, 6)),
        const BoxShadow(color: Color(0x33000000), blurRadius: 4,
            offset: Offset(0, 1)),
      ];

  // 弹簧式按压反馈由 AnimatedScale 在组件内实现（见 CardBox/ResultCard）

  static ThemeData get theme => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.dark(primary: accent, onPrimary: canvas,
            surface: panel, onSurface: text, error: danger),
        scaffoldBackgroundColor: canvas,
        fontFamily: 'SF Mono', // 仪器风：数值等宽；中文自动回退系统中文字体
        cardTheme: CardThemeData(color: panel, elevation: 0,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(radius),
                side: const BorderSide(color: border))),
        inputDecorationTheme: InputDecorationTheme(
            filled: true, fillColor: surface,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            labelStyle: const TextStyle(color: muted, fontSize: 13),
            hintStyle: TextStyle(color: muted.withOpacity(0.6), fontSize: 13),
            border: _inputBorder(border),
            enabledBorder: _inputBorder(border),
            focusedBorder: _inputBorder(accent, width: 1.5)),
        elevatedButtonTheme: ElevatedButtonThemeData(style: ElevatedButton.styleFrom(
            backgroundColor: accent, foregroundColor: canvas,
            minimumSize: const Size(0, 44),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusSm)),
            textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700,
                letterSpacing: 0.5))),
        segmentedButtonTheme: SegmentedButtonThemeData(style: SegmentedButton.styleFrom(
            selectedBackgroundColor: accentDim, selectedForegroundColor: accent,
            side: const BorderSide(color: border))),
      );

  static OutlineInputBorder _inputBorder(Color c, {double width = 1}) =>
      OutlineInputBorder(borderRadius: BorderRadius.circular(radiusSm),
          borderSide: BorderSide(color: c, width: width));

  /// 数值风格：等宽、稍大字距（仪器读数）
  static const TextStyle valueStyle = TextStyle(fontSize: 14,
      fontWeight: FontWeight.w600, color: text, letterSpacing: 0.3);
  static const TextStyle labelStyle = TextStyle(fontSize: 10,
      color: muted, letterSpacing: 0.5);
}

/// 仪器面板卡片：白底改深色面板 + 细边框 + 分层阴影 + 按压微反馈
class CardBox extends StatefulWidget {
  final String? title;
  final Widget child;
  final EdgeInsetsGeometry? padding;
  const CardBox({super.key, this.title, required this.child, this.padding});

  @override
  State<CardBox> createState() => _CardBoxState();
}

class _CardBoxState extends State<CardBox> {
  double _scale = 1.0;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(scale: _scale, duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut, // 临界阻尼式克制反馈，无回弹
      child: Listener(
        onPointerDown: (_) => setState(() => _scale = 0.995),
        onPointerUp: (_) => setState(() => _scale = 1.0),
        onPointerCancel: (_) => setState(() => _scale = 1.0),
        child: Container(
          decoration: BoxDecoration(color: DcdcTheme.panel,
              borderRadius: BorderRadius.circular(DcdcTheme.radius),
              border: Border.all(color: DcdcTheme.border),
              boxShadow: DcdcTheme.shadow),
          padding: widget.padding ?? const EdgeInsets.all(20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min, children: [
            if (widget.title != null) ...[
              Row(children: [
                Container(width: 3, height: 14,
                    decoration: BoxDecoration(color: DcdcTheme.accent,
                        borderRadius: BorderRadius.circular(2))),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.title!,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: DcdcTheme.text,
                      letterSpacing: 0.6,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ]),
              const SizedBox(height: 16),
            ],
            widget.child,
          ]),
        ),
      ),
    );
  }
}

/// 结果卡：V4 信息架构（序号/强调值/误差胶囊/KV网格/方法徽章）+ 仪器配色
/// 误差色遵循刻意设计：零=信号绿, 过压=琥珀(可接受裕量), 欠压=红(最差)。
class ResultCard extends StatelessWidget {
  final int index;
  final List<({String label, String value})> kv;
  final String method;
  final String? headline;
  final String? errText;
  final String? errKind;   // pos / neg / zero
  final double? errorPercent;
  const ResultCard({super.key, required this.index, required this.kv,
      required this.method, this.headline, this.errText, this.errKind, this.errorPercent});

  (Color, Color) _methodStyle() {
    switch (method) {
      case '单颗': case '单个电阻':
        return (DcdcTheme.signal, DcdcTheme.signalBg);         // 单颗最优=绿
      case '串联':
        return (const Color(0xFFC9A227), DcdcTheme.warnBg);    // 需改板=黄
      default:
        return (DcdcTheme.accent, DcdcTheme.warnBg);           // 并联=琥珀(无伤优化)
    }
  }

  (Color, Color) _errStyle() {
    if (errorPercent != null) {
      return (DcdcTheme.errorColor(errorPercent!), DcdcTheme.errorBg(errorPercent!));
    }
    if (errKind == 'pos') return (DcdcTheme.warn, DcdcTheme.warnBg);
    if (errKind == 'neg') return (DcdcTheme.danger, DcdcTheme.dangerBg);
    return (DcdcTheme.signal, DcdcTheme.signalBg);
  }

  @override
  Widget build(BuildContext context) {
    final (mc, mbg) = _methodStyle();
    final (ec, ebg) = _errStyle();
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: DcdcTheme.surface,
          borderRadius: BorderRadius.circular(DcdcTheme.radiusSm),
          border: Border.all(color: DcdcTheme.border)),
      child: Column(children: [
        Row(children: [
          Container(width: 26, height: 26,
            decoration: BoxDecoration(color: DcdcTheme.accentDim,
                borderRadius: BorderRadius.circular(7)),
            child: Center(child: Text('$index',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700,
                    color: DcdcTheme.accent)))),
          const SizedBox(width: 10),
          if (headline != null) Text(headline!,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700,
                  color: DcdcTheme.accent, letterSpacing: 0.3)),
          const Spacer(),
          if (errText != null) Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(color: ebg,
                borderRadius: BorderRadius.circular(999)),
            child: Text(errText!, style: TextStyle(fontSize: 12,
                fontWeight: FontWeight.w700, color: ec))),
        ]),
        const SizedBox(height: 10),
        GridView.count(crossAxisCount: 3, shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8, crossAxisSpacing: 8, childAspectRatio: 2.7,
            children: kv.map((item) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(color: DcdcTheme.panelHi,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: DcdcTheme.border)),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text(item.label, style: DcdcTheme.labelStyle),
                const SizedBox(height: 2),
                Text(item.value, style: DcdcTheme.valueStyle),
              ]),
            )).toList()),
        const SizedBox(height: 6),
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(color: mbg,
                borderRadius: BorderRadius.circular(999)),
            child: Text(method, style: TextStyle(fontSize: 12,
                fontWeight: FontWeight.w700, color: mc))),
        ]),
      ]),
    );
  }
}

/// 结果表格：深色仪器风，一行一个结果。
///
/// - 表头：琥珀色小字 + 底部分隔线（DcdcTheme.border）
/// - 行：冷白等宽数值，行分隔线 DcdcTheme.border，斑马纹极淡
/// - [errorColumn]：误差列索引；配套的 [rowErrorKinds] 用 'zero'/'pos'/'neg'
///   给该列着色（信号绿 / 琥珀 / 红），其余列保持冷白。
/// 外层横向 SingleChildScrollView，宽表格可完整滚动，不截断。
class ResultTable extends StatelessWidget {
  final List<String> headers;
  final List<List<String>> rows;
  final int? errorColumn;
  final List<String>? rowErrorKinds;
  final List<double>? rowErrorPercents;
  final int? selectedIndex;
  final ValueChanged<int>? onRowSelected;
  const ResultTable({
    super.key,
    required this.headers,
    required this.rows,
    this.errorColumn,
    this.rowErrorKinds,
    this.rowErrorPercents,
    this.selectedIndex,
    this.onRowSelected,
  });

  static const _cellPadding =
      EdgeInsets.symmetric(horizontal: 12, vertical: 10);

  Color _errorColor(String? kind, double? errPercent) {
    if (errPercent != null) {
      return DcdcTheme.errorColor(errPercent);
    }
    switch (kind) {
      case 'pos':
        return DcdcTheme.warn;
      case 'neg':
        return DcdcTheme.danger;
      default:
        return DcdcTheme.signal;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) {
      return const Center(
        child: Text('暂无结果', style: TextStyle(color: DcdcTheme.muted)),
      );
    }
    final heading = Row(
      children: [
        for (final h in headers)
          Container(
            padding: _cellPadding,
            child: Text(
              h,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: DcdcTheme.accent,
                letterSpacing: 0.4,
                fontFamily: 'SF Mono',
              ),
            ),
          ),
      ],
    );
    final dataRows = <TableRow>[];
    for (int i = 0; i < rows.length; i++) {
      final row = rows[i];
      final isSelected = selectedIndex == i;
      final kind = rowErrorKinds != null && i < rowErrorKinds!.length
          ? rowErrorKinds![i]
          : null;
      final errPercent = rowErrorPercents != null && i < rowErrorPercents!.length
          ? rowErrorPercents![i]
          : null;
      
      // 选中行使用深琥珀高亮底色，普通行交替深灰/石墨底
      final bgColor = isSelected
          ? const Color(0xFF38321A)
          : (i.isEven ? DcdcTheme.surface : DcdcTheme.panel);
      final borderColor = isSelected ? DcdcTheme.accent : DcdcTheme.border;

      dataRows.add(TableRow(
        decoration: BoxDecoration(
          color: bgColor,
          border: Border(
            bottom: BorderSide(
              color: borderColor,
              width: isSelected ? 1.5 : 1.0,
            ),
          ),
        ),
        children: [
          for (int c = 0; c < row.length; c++)
            InkWell(
              onTap: onRowSelected == null ? null : () => onRowSelected!(i),
              hoverColor: DcdcTheme.accent.withValues(alpha: 0.08),
              child: Container(
                padding: _cellPadding,
                child: Text(
                  row[c],
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
                    color: (errorColumn != null && c == errorColumn)
                        ? _errorColor(kind, errPercent)
                        : (isSelected ? DcdcTheme.accent : DcdcTheme.text),
                    fontFamily: 'SF Mono',
                    letterSpacing: 0.2,
                  ),
                ),
              ),
            ),
        ],
      ));
    }
    return Scrollbar(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SingleChildScrollView(
          child: Table(
            defaultColumnWidth: const IntrinsicColumnWidth(),
            border: const TableBorder(
              bottom: BorderSide(color: DcdcTheme.border),
            ),
            children: [
              TableRow(
                decoration: const BoxDecoration(
                  color: DcdcTheme.panelHi,
                  border: Border(bottom: BorderSide(color: DcdcTheme.border)),
                ),
                children: heading.children,
              ),
              ...dataRows,
            ],
          ),
        ),
      ),
    );
  }
}
