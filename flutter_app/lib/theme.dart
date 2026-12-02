import 'package:flutter/material.dart';

import 'l10n/l10n_x.dart';

/// 复古收音机风设计系统（Vintage Radio / 1960s Tabletop Receiver）
///
/// 视觉语言：胡桃木机壳 + 金属面板 + 奶黄透光刻度窗 + 实体旋钮 + 琴键按钮。
/// 全局统一复古元素；四个功能模块各用一套复古色系区分：
///   DCDC 分压 → 琥珀金（经典收音机刻度盘色）
///   元器件拆解 → 墨绿（军规仪器 / 老式示波器）
///   K 比例设计 → 棕褐（咖啡机 / 木质旋钮）
///   使用说明 → 奶白（说明书纸张）
/// 误差冷暖语义色（绿=零误差、琥珀→红=过压、蓝=欠压）保持不变。
class DcdcTheme {
  // ── 全局：木机壳 + 金属面板 ──
  static const Color canvas = Color(0xFF0E0B08);      // 胡桃木机壳最底层
  static const Color bg = canvas;                     // 兼容别名
  static const Color surface = Color(0xFF18140F);     // 面板底（木壳内嵌）
  static const Color panel = Color(0xFF1F1A14);       // 卡片（金属面板）
  static const Color panelHi = Color(0xFF2A231B);     // 卡片悬浮/KV
  static const Color border = Color(0xFF3A3024);      // 细线框（暗金属）
  static const Color chrome = Color(0xFFC9B896);      // 金属铭牌高光
  static const Color chromeDark = Color(0xFF8A7A5C);  // 金属铭牌暗部
  static const Color dialBg = Color(0xFFF3E9C6);      // 奶黄透光刻度窗
  static const Color dialInk = Color(0xFF1C1A16);     // 刻度窗印刷黑
  static const Color needle = Color(0xFFD42B1F);     // 红针

  // ── DCDC 分压：琥珀金 ──
  static const Color accent = Color(0xFFE5A133);      // 主色（走线/按钮/铭牌字）
  static const Color accentDim = Color(0xFF5A3F14);
  static const Color woodDcdc = Color(0xFF1A1612);

  // ── 元器件拆解：墨绿 ──
  static const Color green = Color(0xFF5B8C5A);
  static const Color greenDim = Color(0xFF1E3320);
  static const Color woodGreen = Color(0xFF121A14);
  static const Color dialGreen = Color(0xFFE8F0D8);

  // ── K 比例：棕褐 ──
  static const Color brown = Color(0xFFB8763E);
  static const Color brownDim = Color(0xFF3A2414);
  static const Color woodBrown = Color(0xFF1C1410);
  static const Color dialBrown = Color(0xFFF5E6CC);

  // ── 误差语义色（不变）──
  static const Color signal = Color(0xFF7ED957);      // 信号绿（零误差/节点/正常）
  static const Color signalBg = Color(0xFF1E3320);
  static const Color warn = Color(0xFFF5A623);        // 过压=琥珀（可接受裕量）
  static const Color warnBg = Color(0xFF332813);
  static const Color danger = Color(0xFFFF6B6B);      // 欠压=红（最差）
  static const Color dangerBg = Color(0xFF3A1E22);
  static const Color frostBlue = Color(0xFF64B5F6);  // 冰霜冷蓝（欠压起点）
  static const Color deepBlue = Color(0xFF1E88E5);   // 深海冷蓝（严重欠压）
  static const Color frostBg = Color(0xFF142436);    // 冷蓝背景
  static const Color text = Color(0xFFF2EAD8);        // 暖白主文字（微黄，像老纸）
  static const Color muted = Color(0xFFA89878);       // 次要文字（暖灰）
  static const Color wire = accent;                   // 电路走线
  static const Color gridLine = Color(0xFF2A231A);    // 画布网格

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
        colorScheme: ColorScheme.dark(primary: accent, onPrimary: dialInk,
            surface: panel, onSurface: text, error: danger),
        scaffoldBackgroundColor: canvas,
        fontFamily: 'SF Mono', // 仪器风：数值等宽；中文自动回退系统中文字体
        cardTheme: CardThemeData(color: panel, elevation: 0,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(radius),
                side: const BorderSide(color: border))),
        inputDecorationTheme: InputDecorationTheme(
            // 透光窗：深底 + 内凹边框 + 暖白文字
            filled: true, fillColor: const Color(0xFF0C0906),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            labelStyle: const TextStyle(color: muted, fontSize: 13),
            hintStyle: TextStyle(color: muted.withOpacity(0.6), fontSize: 13),
            border: _inputBorder(border),
            enabledBorder: _inputBorder(border),
            focusedBorder: _inputBorder(accent, width: 1.5)),
        // 主按钮：琥珀琴键（上亮下暗，按下感）
        elevatedButtonTheme: ElevatedButtonThemeData(style: ElevatedButton.styleFrom(
            backgroundColor: accent, foregroundColor: dialInk,
            minimumSize: const Size(0, 44),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusSm)),
            textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700,
                letterSpacing: 0.5))),
        // 次按钮：暗金属琴键
        outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(
            foregroundColor: chrome,
            side: const BorderSide(color: chromeDark),
            minimumSize: const Size(0, 36),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusSm)),
            textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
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

/// 面板卡片：木壳内嵌金属面板 + 上沿高光/下沿暗影 + 金属铭牌标题 + 按压微反馈
class CardBox extends StatefulWidget {
  final String? title;
  final Widget child;
  final EdgeInsetsGeometry? padding;
  /// 模块色：铭牌文字色与标题左侧指示条，默认琥珀
  final Color? accentColor;
  const CardBox({super.key, this.title, required this.child, this.padding, this.accentColor});

  @override
  State<CardBox> createState() => _CardBoxState();
}

class _CardBoxState extends State<CardBox> {
  double _scale = 1.0;

  @override
  Widget build(BuildContext context) {
    final ac = widget.accentColor ?? DcdcTheme.accent;
    return AnimatedScale(scale: _scale, duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      child: Listener(
        onPointerDown: (_) => setState(() => _scale = 0.995),
        onPointerUp: (_) => setState(() => _scale = 1.0),
        onPointerCancel: (_) => setState(() => _scale = 1.0),
        child: Container(
          // 金属面板：上亮下暗渐变 + 内嵌感
          decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF241E17), DcdcTheme.panel, Color(0xFF1A1510)],
                stops: [0.0, 0.3, 1.0],
              ),
              borderRadius: BorderRadius.circular(DcdcTheme.radius),
              border: Border.all(color: DcdcTheme.border),
              boxShadow: const [
                BoxShadow(color: Color(0x66000000), offset: Offset(0, 3), blurRadius: 8),
                BoxShadow(color: Color(0x1AFFFFFF), offset: Offset(0, -1), blurRadius: 0),
              ]),
          padding: widget.padding ?? const EdgeInsets.all(20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min, children: [
            if (widget.title != null) ...[
              // 金属铭牌：奶黄底 + 深字 + 模块色指示条
              Container(
                padding: const EdgeInsets.fromLTRB(10, 5, 10, 5),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [DcdcTheme.dialBg, Color(0xFFD9C99A)],
                  ),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: const Color(0xFF6B5A3A)),
                ),
                child: Row(children: [
                  Container(width: 3, height: 12,
                      decoration: BoxDecoration(color: ac,
                          borderRadius: BorderRadius.circular(2))),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.title!,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: DcdcTheme.dialInk,
                        letterSpacing: 0.6,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ]),
              ),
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

/// 结果表格：复古收音机仪器风，一行一个结果，支持点击表头单列排序。
///
/// - 表头：琥珀色小字 + 底部分隔线（DcdcTheme.border），可点击排序（再次点击反序）
/// - 行：暖白等宽数值，行分隔线 DcdcTheme.border，斑马纹极淡
/// - [errorColumn]：误差列索引；配套的 [rowErrorKinds] 用 'zero'/'pos'/'neg'
///   给该列着色（信号绿 / 琥珀 / 红），其余列保持暖白。
/// - [sortKeys]：每行每列的数值排序键（与 headers 对齐），null/NaN 表示该列不可排序。
///   排序是稳定的（List.sort 在 Dart 为插入排序，天然稳定），# 列点击恢复原始顺序。
/// 外层横向 SingleChildScrollView，宽表格可完整滚动，不截断。
class ResultTable extends StatefulWidget {
  final List<String> headers;
  final List<List<String>> rows;
  final int? errorColumn;
  final List<String>? rowErrorKinds;
  final List<double>? rowErrorPercents;
  final List<List<double?>>? sortKeys;
  final int? selectedIndex;
  final ValueChanged<int>? onRowSelected;
  const ResultTable({
    super.key,
    required this.headers,
    required this.rows,
    this.errorColumn,
    this.rowErrorKinds,
    this.rowErrorPercents,
    this.sortKeys,
    this.selectedIndex,
    this.onRowSelected,
  });

  @override
  State<ResultTable> createState() => _ResultTableState();
}

class _ResultTableState extends State<ResultTable> {
  int? _sortCol;   // 当前排序列，null = 原始顺序
  bool _asc = true;

  /// 当前显示顺序：每个元素是原始行索引
  late List<int> _order;

  @override
  void initState() {
    super.initState();
    _order = List.generate(widget.rows.length, (i) => i);
  }

  @override
  void didUpdateWidget(covariant ResultTable oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 结果集变化（如切换 RB 档位）时，重置为原始顺序，避免 _order 越界
    if (widget.rows.length != oldWidget.rows.length ||
        widget.rows != oldWidget.rows) {
      _sortCol = null;
      _asc = true;
      _order = List.generate(widget.rows.length, (i) => i);
    }
  }

  void _sortBy(int col) {
    setState(() {
      // # 列点击始终恢复原始顺序
      if (col == 0) {
        _sortCol = null;
        _asc = true;
        _order = List.generate(widget.rows.length, (i) => i);
        return;
      }
      if (_sortCol == col) {
        _asc = !_asc;
      } else {
        _sortCol = col;
        _asc = true;
      }
      final keys = widget.sortKeys;
      if (keys == null || col >= keys[0].length) return;
      // 稳定排序：按该列数值，null/NaN 排到最后
      _order.sort((a, b) {
        final va = keys[a][col];
        final vb = keys[b][col];
        final na = va == null || va.isNaN;
        final nb = vb == null || vb.isNaN;
        if (na && nb) return 0;
        if (na) return 1;
        if (nb) return -1;
        final cmp = va.compareTo(vb);
        return _asc ? cmp : -cmp;
      });
    });
  }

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
    final rows = widget.rows;
    if (rows.isEmpty) {
      return Center(
        child: Text(context.l10n.resultEmpty, style: const TextStyle(color: DcdcTheme.muted)),
      );
    }
    // 排序指示箭头
    Widget sortMark(int col) {
      if (_sortCol != col) return const SizedBox.shrink();
      return Text(_asc ? ' ▲' : ' ▼',
          style: const TextStyle(fontSize: 10, color: DcdcTheme.accent));
    }

    final heading = Row(
      children: [
        for (int c = 0; c < widget.headers.length; c++)
          GestureDetector(
            onTap: () => _sortBy(c),
            behavior: HitTestBehavior.opaque,
            child: Container(
              padding: _cellPadding,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.headers[c],
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: _sortCol == c ? FontWeight.w800 : FontWeight.w700,
                      color: DcdcTheme.accent,
                      letterSpacing: 0.4,
                      fontFamily: 'SF Mono',
                    ),
                  ),
                  sortMark(c),
                ],
              ),
            ),
          ),
      ],
    );
    final dataRows = <TableRow>[];
    for (int di = 0; di < _order.length; di++) {
      final i = _order[di]; // 原始行索引
      final row = rows[i];
      final isSelected = widget.selectedIndex == i;
      final kind = widget.rowErrorKinds != null && i < widget.rowErrorKinds!.length
          ? widget.rowErrorKinds![i]
          : null;
      final errPercent = widget.rowErrorPercents != null && i < widget.rowErrorPercents!.length
          ? widget.rowErrorPercents![i]
          : null;

      // 选中行使用暖琥珀高亮底色，普通行交替深灰/石墨底
      final bgColor = isSelected
          ? const Color(0xFF4A3A18)
          : (di.isEven ? DcdcTheme.surface : DcdcTheme.panel);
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
              onTap: widget.onRowSelected == null ? null : () => widget.onRowSelected!(i),
              hoverColor: DcdcTheme.accent.withValues(alpha: 0.08),
              child: Container(
                padding: _cellPadding,
                child: Text(
                  // 首列（#）排序后显示当前显示序号，其余列保持原值
                  c == 0 ? '${di + 1}' : row[c],
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
                    color: (widget.errorColumn != null && c == widget.errorColumn)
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
