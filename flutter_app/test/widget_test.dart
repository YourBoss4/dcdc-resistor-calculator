// 真实应用冒烟测试（替换损坏的 Flutter 模板 counter 测试）。
// 验证 DcdcApp 能正常启动、渲染侧边导航与 slogan。

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dcdc_designer/main.dart';
import 'test_helpers.dart';

void main() {
  testWidgets('DcdcApp 启动冒烟测试', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    mockZhLocale();
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const DcdcApp());
    await tester.pumpAndSettle();

    // appBar/title、侧边导航与 slogan 均渲染
    expect(find.text('DCDC DESIGNER'), findsOneWidget);
    expect(find.textContaining('让天下没有'), findsWidgets);
    expect(find.text('DCDC 分压'), findsOneWidget);
    expect(find.text('使用说明'), findsOneWidget);
  });
}
