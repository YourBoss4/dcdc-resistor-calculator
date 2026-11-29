/// DCDC 电阻设计器 — Flutter 桌面版入口
/// 深色精密仪器风 · 4 功能页 · 侧边 NavigationRail（逆推降本已合并进拆解页成本优先视角）
/// slogan：让天下没有难做的设计
import 'package:flutter/material.dart';
import 'theme.dart';
import 'mobile_shell.dart';
import 'widgets/radio_panel.dart';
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

  // 每个模块对应一套复古色：DCDC 琥珀 / 拆解 墨绿 / K 比例 棕褐 / 说明 奶白
  static const _nav = [
    (Icons.tune_rounded, 'DCDC 分压', DcdcTheme.accent),
    (Icons.call_split_rounded, '元器件拆解', DcdcTheme.green),
    (Icons.percent_rounded, 'K 比例设计', DcdcTheme.brown),
    (Icons.help_outline_rounded, '使用说明', DcdcTheme.chrome),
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
                const Text('让天下没有\n难做的设计',
                    softWrap: true,
                    style: TextStyle(fontSize: 14,
                    fontWeight: FontWeight.w700, color: DcdcTheme.text,
                    letterSpacing: 0.2, height: 1.3)),
                const SizedBox(height: 4),
                const Text('工程师随身工具 · 桌面版', style: TextStyle(fontSize: 11,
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
            for (int i = 0; i < _nav.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: _NavItem(icon: _nav[i].$1, label: _nav[i].$2,
                    color: _nav[i].$3,
                    selected: i == _index, onTap: () => setState(() => _index = i)),
              ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                const PilotLamp(color: DcdcTheme.signal, size: 6),
                const SizedBox(width: 8),
                Expanded(child: Text('纯本地运行 · 不上传数据',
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
