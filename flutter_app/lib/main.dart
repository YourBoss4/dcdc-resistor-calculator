/// DCDC 电阻设计器 — Flutter 桌面版入口
/// 深色精密仪器风 · 4 功能页 · 侧边 NavigationRail（逆推降本已合并进拆解页成本优先视角）
/// slogan：让天下没有难做的设计
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'l10n/l10n_x.dart';
import 'theme.dart';
import 'mobile_shell.dart';
import 'widgets/radio_panel.dart';
import 'desktop/dcdc_page.dart';
import 'desktop/disassemble_page.dart';
import 'desktop/k_ratio_page.dart';
import 'desktop/help_page.dart';

/// 语言偏好存储键；null 表示跟随系统。
const kLocalePrefKey = 'app.locale';

void main() {
  ErrorWidget.builder = (FlutterErrorDetails details) => Container(
        color: const Color(0xFF3A1E22),
        padding: const EdgeInsets.all(16),
        alignment: Alignment.center,
        child: SingleChildScrollView(
          child: Text('⚠️ ${details.exceptionAsString()}\n\n${details.stack ?? ''}',
              style: const TextStyle(color: Color(0xFFFF6B6B), fontSize: 11,
                  fontFamily: 'SF Mono')),
        ),
      );
  runApp(const DcdcApp());
}

/// 应用根：持有语言偏好（跟随系统 / 简体中文 / English），持久化到 SharedPreferences。
class DcdcApp extends StatefulWidget {
  const DcdcApp({super.key});
  @override
  State<DcdcApp> createState() => _DcdcAppState();
}

class _DcdcAppState extends State<DcdcApp> {
  /// null = 跟随系统；否则为用户手动选择的语言代码。
  String? _localeCode;

  @override
  void initState() {
    super.initState();
    _loadLocale();
  }

  Future<void> _loadLocale() async {
    try {
      final p = await SharedPreferences.getInstance();
      final code = p.getString(kLocalePrefKey);
      if (code != null && mounted) setState(() => _localeCode = code);
    } catch (_) {/* 读取失败保持跟随系统 */}
  }

  /// 切换语言并持久化；传入 null 恢复跟随系统。
  Future<void> _setLocale(String? code) async {
    if (!mounted) return;
    setState(() => _localeCode = code);
    try {
      final p = await SharedPreferences.getInstance();
      if (code == null) {
        await p.remove(kLocalePrefKey);
      } else {
        await p.setString(kLocalePrefKey, code);
      }
    } catch (_) {/* 持久化失败不影响切换 */}
  }

  @override
  Widget build(BuildContext context) {
    final locale = _localeCode == null ? null : Locale(_localeCode!);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (ctx) => S.of(ctx)!.appTitle,
      theme: DcdcTheme.theme,
      locale: locale,
      localizationsDelegates: S.localizationsDelegates,
      supportedLocales: S.supportedLocales,
      // 屏宽/高自适应：手机（窄 <600dp）或矮屏（高 <600dp，横屏手机 800×360dp）
      // 一律走单列移动界面；桌面/macOS（1440×900/1080）保持原双栏布局。
      // 关键：横屏手机宽度 800dp 会误入桌面分支，必须用高度兜底，否则右侧面板溢出。
      home: Builder(builder: (context) {
        return _LocaleScope(
          localeCode: _localeCode,
          onChanged: _setLocale,
          child: LayoutBuilder(builder: (context, constraints) {
            final isPhoneLike = constraints.maxWidth < 600 || constraints.maxHeight < 600;
            return isPhoneLike ? const MobileShell() : const DesktopShell();
          }),
        );
      }),
    );
  }
}

/// 把语言切换回调下发到整棵树（侧栏与移动端标题栏都要用）。
class _LocaleScope extends InheritedWidget {
  final String? localeCode;
  final ValueChanged<String?> onChanged;
  const _LocaleScope({required this.localeCode, required this.onChanged, required super.child});

  static _LocaleScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_LocaleScope>();

  @override
  bool updateShouldNotify(_LocaleScope old) => old.localeCode != localeCode;
}

/// 语言切换菜单（三态：跟随系统 / 简体中文 / English）。
class LanguageMenu extends StatelessWidget {
  /// compact=true 时只显示图标（移动端标题行空间紧张）
  final bool compact;
  const LanguageMenu({super.key, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final scope = _LocaleScope.maybeOf(context);
    final current = scope?.localeCode;
    // PopupMenuButton 不会为 value == null 触发 onSelected，用空串代表跟随系统。
    String label(String? code) => switch (code) {
          'zh' => s.langZh,
          'en' => s.langEn,
          _ => s.langAuto,
        };
    final entries = <(String, String)>[
      ('', s.langAuto),
      ('zh', s.langZh),
      ('en', s.langEn),
    ];
    return PopupMenuButton<String>(
      tooltip: s.langLabel,
      onSelected: (v) => scope?.onChanged(v.isEmpty ? null : v),
      itemBuilder: (_) => [
        for (final (code, name) in entries)
          PopupMenuItem<String>(value: code, child: Row(children: [
                Icon(code == current ? Icons.radio_button_checked : Icons.radio_button_off,
                    size: 16, color: DcdcTheme.accent),
                const SizedBox(width: 8),
                Text(name),
              ])),
      ],
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: compact ? 4 : 8, vertical: compact ? 2 : 6),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.language_rounded, size: 16, color: DcdcTheme.muted),
          if (!compact) ...[
            const SizedBox(width: 6),
            Text(label(current),
                style: const TextStyle(fontSize: 11, color: DcdcTheme.muted)),
          ],
          const Icon(Icons.arrow_drop_down_rounded, size: 16, color: DcdcTheme.muted),
        ]),
      ),
    );
  }
}

class DesktopShell extends StatefulWidget {
  const DesktopShell({super.key});
  @override
  State<DesktopShell> createState() => _DesktopShellState();
}

class _DesktopShellState extends State<DesktopShell> {
  int _index = 0;

  static const _pages = [
    DcdcPage(),
    DisassemblePage(),
    KRatioPage(),
    HelpPage(),
  ];

  Widget _page() => IndexedStack(index: _index, children: _pages);

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    // 每个模块对应一套复古色：DCDC 琥珀 / 拆解 墨绿 / K 比例 棕褐 / 说明 奶白
    final nav = [
      (Icons.tune_rounded, s.navDcdc, DcdcTheme.accent),
      (Icons.call_split_rounded, s.navDisassemble, DcdcTheme.green),
      (Icons.percent_rounded, s.navKRatio, DcdcTheme.brown),
      (Icons.help_outline_rounded, s.navHelp, DcdcTheme.chrome),
    ];

    return Scaffold(
      body: Row(children: [
        // 侧边导航栏：胡桃木机壳 + 金属铭牌 + 指示灯导航
        Container(
          width: 180,
          decoration: const BoxDecoration(
              // 竖向木纹
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF2E2216), Color(0xFF1E160E), Color(0xFF120C06)],
              ),
              border: Border(right: BorderSide(color: Color(0xFF3A2E22)))),
          child: Column(children: [
            // 顶部：品牌金属铭牌
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 20, 12, 16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                // 铭牌
                Container(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [DcdcTheme.dialBg, Color(0xFFD9C99A)],
                    ),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: const Color(0xFF6B5A3A)),
                    boxShadow: const [
                      BoxShadow(color: Color(0x66000000), offset: Offset(0, 2), blurRadius: 3),
                    ],
                  ),
                  child: Row(children: [
                    const PilotLamp(color: DcdcTheme.signal, size: 9),
                    const SizedBox(width: 10),
                    const Expanded(child: Text('DCDC DESIGNER',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12,
                            fontWeight: FontWeight.w900, color: DcdcTheme.dialInk,
                            letterSpacing: 1.0))),
                  ]),
                ),
                const SizedBox(height: 12),
                // 窄侧栏下标题换行，避免溢出
                Text(s.appName,
                    softWrap: true,
                    style: const TextStyle(fontSize: 14,
                        fontWeight: FontWeight.w700, color: DcdcTheme.text,
                        letterSpacing: 0.2, height: 1.3)),
                const SizedBox(height: 4),
                Text(s.appTagline, style: const TextStyle(fontSize: 11,
                    color: DcdcTheme.muted)),
              ]),
            ),
            // 分隔：暗金属条
            Container(height: 2, margin: const EdgeInsets.symmetric(horizontal: 16),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(colors: [Color(0xFF0A0806), Color(0xFF3A3024)]),
                )),
            const SizedBox(height: 16),
            // 导航项：琴键式，选中亮指示灯
            for (int i = 0; i < nav.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: _NavItem(icon: nav[i].$1, label: nav[i].$2,
                    color: nav[i].$3,
                    selected: i == _index, onTap: () => setState(() => _index = i)),
              ),
            const Spacer(),
            // 语言切换（跟随系统 / 中文 / English）
            const Align(alignment: Alignment.centerLeft, child: LanguageMenu()),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                const PilotLamp(color: DcdcTheme.signal, size: 6),
                const SizedBox(width: 8),
                Expanded(child: Text(s.appLocalOnly,
                    style: TextStyle(fontSize: 10, color: DcdcTheme.muted.withValues(alpha: 0.8)))),
              ]),
            ),
          ]),
        ),
        // 主内容区
        Expanded(
          child: Container(color: DcdcTheme.canvas, child: _page()),
        ),
      ]),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;
  const _NavItem({required this.icon, required this.label, required this.color,
      required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    // 琴键：选中时下沉 + 亮指示灯 + 模块色文字
    return Material(
      color: Colors.transparent,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(0, selected ? 1 : 0, 0),
        decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: selected
                  ? const [Color(0xFF2A241C), Color(0xFF1A1510)]
                  : const [Color(0xFF1E1812), Color(0xFF16110C)],
            ),
            borderRadius: BorderRadius.circular(DcdcTheme.radiusSm),
            border: Border.all(
                color: selected ? color.withValues(alpha: 0.7) : const Color(0xFF2E2519))),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(DcdcTheme.radiusSm),
          child: SizedBox(
            height: 48,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(children: [
                PilotLamp(color: color, size: 8, on: selected),
                const SizedBox(width: 12),
                Icon(icon, size: 20, color: selected ? color : DcdcTheme.muted),
                const SizedBox(width: 12),
                Expanded(child: Text(label, overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 14,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                        color: selected ? color : DcdcTheme.text))),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
