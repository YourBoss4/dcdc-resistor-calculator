/// 测试公共挂载：固定简体中文 + 桌面视口。
/// 应用已支持 zh/en，既有 40 项用例以中文文案断言，统一走这里锁定 locale。
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dcdc_designer/main.dart';

/// 预置语言偏好为简体中文（否则 flutter test 默认 en，中文断言会失败）。
void mockZhLocale() =>
    SharedPreferences.setMockInitialValues({kLocalePrefKey: 'zh'});

/// 桌面视口（1440×1080）+ 简体中文挂载 DcdcApp。
Future<void> pumpAppInZh(WidgetTester tester) async {
  mockZhLocale();
  tester.view.physicalSize = const Size(1440, 1080);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const DcdcApp());
  await tester.pumpAndSettle();
}

/// 滚回顶部（点预设胶囊前调用，胶囊在输入区上方）。
Future<void> scrollToTop(WidgetTester tester, {Finder? scrollable}) async {
  final sv = scrollable ?? find.byType(Scrollable).hitTestable().first;
  final pos = tester.state<ScrollableState>(sv).position;
  if (pos.hasContentDimensions && pos.pixels > 0) {
    await tester.drag(sv, Offset(0, pos.pixels));
    await tester.pumpAndSettle();
  }
}

/// 滚动 [scrollable] 直到 [finder] 可见（ListView 懒构建，视口外子项不 build）。
/// 移动端结果卡在输入区下方，断言前需先滚到目标；找不到则抛 TestFailure。
Future<void> scrollUntilVisible(
  WidgetTester tester,
  FinderBase<Element> finder, {
  Finder? scrollable,
  double delta = -300,
  int maxSteps = 12,
}) async {
  final sv = scrollable ?? find.byType(Scrollable).hitTestable().first;
  for (var i = 0; i < maxSteps; i++) {
    if (finder.evaluate().isNotEmpty) {
      await tester.pumpAndSettle();
      return;
    }
    await tester.drag(sv, Offset(0, delta));
    await tester.pumpAndSettle();
  }
  // 最后一屏仍找不到 → 走标准断言路径报错
  expect(finder, findsOneWidget);
}
