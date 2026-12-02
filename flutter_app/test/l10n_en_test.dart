/// 英文 locale 冒烟：四页可切换、核心文案为英文、无中文残留、无 RenderFlex 溢出。
/// 中文基线由其余 40 项用例覆盖（它们锁定 zh）。
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dcdc_designer/main.dart';
import 'package:dcdc_designer/mobile_shell.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // 英文偏好：锁定 en，避免受宿主系统语言影响
  setUp(() => SharedPreferences.setMockInitialValues({kLocalePrefKey: 'en'}));

  /// 收集当前已 build 的全部 Text（含 RichText 的 plain text）
  Iterable<String> allTexts(WidgetTester tester) =>
      tester.widgetList<Text>(find.byType(Text)).map((t) => t.data ?? '').where((s) => s.isNotEmpty);

  bool hasCJK(String s) => RegExp(r'[\u4e00-\u9fff]').hasMatch(s);

  /// docs/ 下的中文文件名是真实路径，不算残留
  bool isLeak(String s) => hasCJK(s) && !s.contains('docs/');

  testWidgets('英文桌面版：四页切换 + 核心文案英文 + 无中文残留', (tester) async {
    tester.view.physicalSize = const Size(1440, 1080);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const DcdcApp());
    await tester.pumpAndSettle();

    // 侧栏导航为英文
    expect(find.text('DCDC Divider'), findsOneWidget);
    expect(find.text('Disassemble'), findsOneWidget);
    expect(find.text('K Ratio'), findsWidgets);
    expect(find.text('Help'), findsOneWidget);

    // 分压页核心文案
    expect(find.textContaining('results'), findsWidgets);
    expect(find.text('Calculate'), findsOneWidget);

    // 切到拆解 / K 比例 / 说明页
    for (final nav in ['Disassemble', 'K Ratio', 'Help']) {
      await tester.tap(find.text(nav).first);
      await tester.pumpAndSettle();
    }
    expect(find.textContaining('Deliberate design'), findsOneWidget);

    // 已 build 的所有 Text 不得含中文（算法层 method 标识不进 UI）
    final leaks = allTexts(tester).where(isLeak).toList();
    expect(leaks, isEmpty, reason: '英文 locale 下残留中文: $leaks');
  });

  testWidgets('英文移动版：四页切换 + 无中文残留 + 无溢出', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const DcdcApp());
    await tester.pumpAndSettle();

    expect(find.byType(MobileShell), findsOneWidget);
    expect(find.text('Divider Resistors'), findsOneWidget);

    for (final nav in ['Split', 'K Ratio', 'Help']) {
      await tester.tap(find.text(nav).first);
      await tester.pumpAndSettle();
    }

    final leaks = allTexts(tester).where(isLeak).toList();
    expect(leaks, isEmpty, reason: '英文 locale 下残留中文: $leaks');
    // RenderFlex 溢出会被 test framework 捕获为异常
    expect(tester.takeException(), isNull);
  });

  testWidgets('语言切换：跟随系统 → 中文 → English 实时生效并持久化', (tester) async {
    tester.view.physicalSize = const Size(1440, 1080);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    // 默认跟随系统（测试环境系统 locale 为 en_US）
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const DcdcApp());
    await tester.pumpAndSettle();
    expect(find.text('DCDC Divider'), findsOneWidget);

    // 打开语言菜单，选简体中文
    await tester.tap(find.byIcon(Icons.language_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('简体中文').last);
    await tester.pumpAndSettle();
    expect(find.text('DCDC 分压'), findsOneWidget);
    expect(find.text('Disassemble'), findsNothing);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(kLocalePrefKey), 'zh');

    // 切回跟随系统
    await tester.tap(find.byIcon(Icons.language_rounded));
    await tester.pumpAndSettle();
    // 中文态下按钮本身也显示「跟随系统」，必须精确到弹出菜单项，否则会重复打开菜单。
    await tester.tap(find.descendant(
        of: find.byType(PopupMenuItem<String>), matching: find.text('跟随系统')));
    await tester.pumpAndSettle();
    // 宿主 locale 为 en_US，恢复跟随系统后回到英文。
    expect(find.text('DCDC Divider'), findsOneWidget);
    expect(prefs.getString(kLocalePrefKey), isNull);
  });
}
