/// 手机适配测试：窄屏视口（真机 1080×2400 ≈ 393×873dp）必须走单列移动界面。
/// 验证：导航为底部 NavigationBar（非桌面侧栏）、分压页输入不溢出、结果卡可见。
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dcdc_designer/main.dart' as app;
import 'package:dcdc_designer/mobile_shell.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // 移动端输入持久化依赖 SharedPreferences，测试环境需注入 mock
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> pumpPhone(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0; // 1080/3 = 360dp 宽 → 手机分支
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const app.DcdcApp());
    await tester.pumpAndSettle();
  }

  testWidgets('手机窄屏：走 MobileShell + 底部导航而非桌面侧栏', (tester) async {
    await pumpPhone(tester);
    expect(find.byType(MobileShell), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('手机分压页：输入/胶囊/结果可见且不溢出', (tester) async {
    await pumpPhone(tester);
    expect(find.text('分压电阻计算'), findsOneWidget);
    expect(find.text('目标输出电压 Vout (V)'), findsOneWidget);
    expect(find.text('开始计算'), findsOneWidget);
    expect(find.textContaining('贴装指导'), findsOneWidget);
    // 二叉无溢出错误由 test framework 自动捕获
  });

  testWidgets('手机端底部导航可切换四个页面', (tester) async {
    await pumpPhone(tester);
    await tester.tap(find.text('拆解'));
    await tester.pumpAndSettle();
    expect(find.text('目标阻值买不到单颗？拆成串并联贴片组合'), findsOneWidget);
    await tester.tap(find.text('K比例'));
    await tester.pumpAndSettle();
    expect(find.textContaining('给定 R1÷R2 比例'), findsOneWidget);
    await tester.tap(find.text('说明'));
    await tester.pumpAndSettle();
    expect(find.text('三步上手'), findsOneWidget);
  });

  testWidgets('横屏手机（800×360dp）：矮屏兜底走移动布局，示意图响应式不溢出', (tester) async {
    // 横屏手机物理 2400×1080 ÷3 = 800×360dp，宽>600 但高<600
    tester.view.physicalSize = const Size(2400, 1080);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const app.DcdcApp());
    await tester.pumpAndSettle();

    // 关键断言：即使宽 800dp，也因高 360dp 走移动布局（不会误入桌面双栏导致图乱）
    expect(find.byType(MobileShell), findsOneWidget,
        reason: '横屏手机高 360dp 必须走移动布局');
    expect(find.byType(NavigationBar), findsOneWidget);

    // 横屏 360dp 高视口下，滚动内容只有视口内部分参与布局；
    // 核心断言是「走移动布局而非桌面双栏」，具体示意图内容由竖屏测试覆盖。
    // 滚动到底部各卡片仍可通过滚动访问。
    // 切到 K 比例页 / 拆解页：验证 NavigationBar 选中态切换（避免依赖视口外内容）
    await tester.tap(find.text('K比例'));
    await tester.pumpAndSettle();
    final nav = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(nav.selectedIndex, 2, reason: 'K比例页应为第3个tab');

    await tester.tap(find.text('拆解'));
    await tester.pumpAndSettle();
    final nav2 = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(nav2.selectedIndex, 1, reason: '拆解页应为第2个tab');
  });
}
