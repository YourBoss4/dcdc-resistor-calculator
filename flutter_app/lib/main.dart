/// DCDC 电阻设计器 — Flutter 桌面版入口
/// 深色精密仪器风 · 4 功能页 · 侧边 NavigationRail（逆推降本已合并进拆解页成本优先视角）
/// slogan：让天下没有难做的设计
import 'package:flutter/material.dart';
import 'theme.dart';
import 'mobile_shell.dart';
import 'desktop/dcdc_page.dart';
import 'desktop/disassemble_page.dart';
import 'desktop/k_ratio_page.dart';
import 'desktop/help_page.dart';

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

class DcdcApp extends StatelessWidget {
  const DcdcApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'DCDC 电阻设计器',
      theme: DcdcTheme.theme,
      // 屏宽/高自适应：手机（窄 <600dp）或矮屏（高 <600dp，横屏手机 800×360dp）
      // 一律走单列移动界面；桌面/macOS（1440×900/1080）保持原双栏布局。
      // 关键：横屏手机宽度 800dp 会误入桌面分支，必须用高度兜底，否则右侧面板溢出。
      home: LayoutBuilder(builder: (context, constraints) {
        final isPhoneLike = constraints.maxWidth < 600 || constraints.maxHeight < 600;
        return isPhoneLike ? const MobileShell() : const DesktopShell();
      }),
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

  static const _nav = [
    (Icons.tune_rounded, 'DCDC 分压'),
    (Icons.call_split_rounded, '元器件拆解'),
    (Icons.percent_rounded, 'K 比例设计'),
    (Icons.help_outline_rounded, '使用说明'),
  ];

  static const _pages = [
    DcdcPage(),
    DisassemblePage(),
    KRatioPage(),
    HelpPage(),
  ];

  Widget _page() => IndexedStack(index: _index, children: _pages);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(children: [
        // 侧边导航栏（仪器面板左侧条）
        Container(
          width: 210,
          decoration: const BoxDecoration(
              color: DcdcTheme.surface,
              border: Border(right: BorderSide(color: DcdcTheme.border))),
          child: Column(children: [
            // 顶部 Logo / slogan
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(width: 10, height: 10,
                      decoration: BoxDecoration(color: DcdcTheme.signal,
                          shape: BoxShape.circle,
                          boxShadow: [BoxShadow(color: DcdcTheme.signal.withOpacity(0.5),
                              blurRadius: 8)])),
                  const SizedBox(width: 8),
                  const Expanded(child: Text('DCDC DESIGNER',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11,
                          fontWeight: FontWeight.w700, color: DcdcTheme.accent,
                          letterSpacing: 0.5))),
                ]),
                const SizedBox(height: 12),
                const Text('让天下没有难做的设计', style: TextStyle(fontSize: 15,
                    fontWeight: FontWeight.w700, color: DcdcTheme.text,
                    letterSpacing: 0.3)),
                const SizedBox(height: 4),
                const Text('工程师随身工具 · 桌面版', style: TextStyle(fontSize: 11,
                    color: DcdcTheme.muted)),
              ]),
            ),
            const Divider(color: DcdcTheme.border, height: 1),
            const SizedBox(height: 12),
            // 导航项
            for (int i = 0; i < _nav.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                child: _NavItem(icon: _nav[i].$1, label: _nav[i].$2,
                    selected: i == _index, onTap: () => setState(() => _index = i)),
              ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text('纯本地运行 · 不上传数据', style: TextStyle(fontSize: 10,
                  color: DcdcTheme.muted.withOpacity(0.7))),
            ),
          ]),
        ),
        // 主内容区（浅灰画布 + 页面）
        Expanded(
          child: Container(color: DcdcTheme.bg, child: _page()),
        ),
      ]),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _NavItem({required this.icon, required this.label,
      required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    // 用 Material + InkWell 直接承载 decoration，避免 ListTile 的
    // background/shape 与外层 DecoratedBox 冲突（Flutter 会报断言）。
    return Material(
      color: Colors.transparent,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
            color: selected ? DcdcTheme.accentDim : Colors.transparent,
            borderRadius: BorderRadius.circular(DcdcTheme.radiusSm),
            border: selected
                ? Border.all(color: DcdcTheme.accent.withOpacity(0.5))
                : null),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(DcdcTheme.radiusSm),
          child: SizedBox(
            height: 44,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(children: [
                Icon(icon, size: 20,
                    color: selected ? DcdcTheme.accent : DcdcTheme.muted),
                const SizedBox(width: 12),
                Expanded(child: Text(label, overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                        color: selected ? DcdcTheme.accent : DcdcTheme.text))),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
