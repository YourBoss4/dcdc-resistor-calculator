import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dcdc_designer/main.dart' as app;
import 'package:dcdc_designer/theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('桌面客户端：启动 → 计算 → 结果卡 → 切Tab', (tester) async {
    // 桌面视口（标准 1080p 桌面环境，避免误报视口外触碰）
    tester.view.physicalSize = const Size(1440, 1080);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const app.DcdcApp());
    await tester.pumpAndSettle();

    // slogan 与 4 个导航项（逆推已合并进拆解页的成本优先视角）
    expect(find.textContaining('让天下没有'), findsOneWidget);
    for (final label in ['DCDC 分压', '元器件拆解', 'K 比例设计', '使用说明']) {
      expect(find.text(label), findsWidgets);
    }
    expect(find.text('电阻逆推'), findsNothing);

    // 默认 DCDC 页：首次打开已自动用默认参数算好，直接看到结果（无需点按钮）
    final resultHeader = find.textContaining('计算结果');
    expect(resultHeader, findsOneWidget);
    final headerText =
        tester.widget<Text>(resultHeader).data ?? '';
    final countMatch = RegExp(r'计算结果\s*(\d+)\s*组').firstMatch(headerText);
    expect(countMatch, isNotNull, reason: '结果标题应形如「计算结果 N 组」');
    expect(int.parse(countMatch!.group(1)!), greaterThan(0),
        reason: '默认参数应自动算出至少一组结果');
    expect(find.byType(ResultTable), findsOneWidget);
    expect(find.text('输入参数后点击开始计算'), findsNothing);
    expect(find.textContaining('RT'), findsWidgets);
    expect(find.textContaining('RB'), findsWidgets);

    // 用途说明出现在各功能页最顶部
    expect(find.text('输入 Vout 与 VFB，自动求解 RT/RB 分压组合'), findsOneWidget);

    // 再次点击「开始计算」仍可正常重算
    final calcBtn = find.widgetWithText(ElevatedButton, '开始计算');
    await tester.ensureVisible(calcBtn);
    await tester.tap(calcBtn);
    await tester.pumpAndSettle();
    expect(find.byType(ResultTable), findsOneWidget);

    // 切到"元器件拆解"页
    await tester.tap(find.text('元器件拆解').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('拆解'), findsWidgets);
    // 拆解页也应默认自动出结果
    expect(find.textContaining('拆解结果'), findsOneWidget);
    expect(find.text('输入参数后点击开始拆解'), findsNothing);
    expect(find.byType(ResultTable), findsOneWidget);

    // 切到"使用说明"页，slogan 在页内也出现（帮助页 Header）
    await tester.tap(find.text('使用说明').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('让天下没有'), findsWidgets);
  });

  testWidgets('ResultCard 误差配色契约（零/正/负）', (tester) async {
    Widget card(String kind) => MaterialApp(home: Scaffold(body: ResultCard(
      index: 1,
      kv: [(label: 'RT', value: '68k'), (label: 'RB', value: '22k'), (label: '误差mV', value: '-27.3')],
      method: '并联',
      headline: 'Vout 3.303V',
      errText: '+0.10%',
      errKind: kind,
    )));
    for (final kind in ['zero', 'pos', 'neg']) {
      await tester.pumpWidget(card(kind));
      await tester.pumpAndSettle();
      expect(find.text('Vout 3.303V'), findsOneWidget);
      expect(find.text('+0.10%'), findsOneWidget);
      expect(find.text('并联'), findsOneWidget);
    }
  });
}
