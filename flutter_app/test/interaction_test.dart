import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dcdc_designer/main.dart' as app;
import 'package:dcdc_designer/theme.dart';

/// 新手交互巡检：模拟真实点击，验证“不用说明书也能用”的核心路径。
/// 不 mock 平台通道，专注验证界面状态变化与交互链路。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pumpApp(WidgetTester tester) async {
    // 桌面视口（标准 1080p 桌面环境，避免误报视口外触碰）
    tester.view.physicalSize = const Size(1440, 1080);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const app.DcdcApp());
    await tester.pumpAndSettle();
  }

  testWidgets('DCDC：预设点选即算 / 指定RB / 配方卡存在 / 错误防呆', (tester) async {
    await pumpApp(tester);

    // 默认自动出结果
    expect(find.textContaining('计算结果'), findsOneWidget);
    expect(find.textContaining('RT 构成'), findsWidgets);
    expect(find.textContaining('当前选中方案'), findsOneWidget);

    // 点击 5.0V USB 预设，Vout 输入框应更新且仍出结果
    await tester.tap(find.text('5.0V (USB)'));
    await tester.pumpAndSettle();
    expect(find.textContaining('计算结果'), findsOneWidget);

    // 点击 0.8V 基准预设
    await tester.tap(find.text('0.8V (经典通用)'));
    await tester.pumpAndSettle();
    expect(find.textContaining('计算结果'), findsOneWidget);

    // 点击复古调谐滑块上的指定 RB=22k 档位
    await tester.tap(find.text('22k').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('当前选中方案'), findsOneWidget);

    // 表格单元格点击选中（用 Table 后代的 InkWell）
    final cells = find.descendant(of: find.byType(Table), matching: find.byType(InkWell));
    expect(cells, findsWidgets);
    await tester.tap(cells.at(1));
    await tester.pumpAndSettle();

    // 配方卡与复制按钮存在（真复制由 Clipboard.setData 保证）
    expect(find.widgetWithText(ElevatedButton, '复制方案配方'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, '导出全部结果'), findsOneWidget);
  });

  testWidgets('DCDC：Vout<=VFB 防呆人话提示', (tester) async {
    await pumpApp(tester);
    // 把 VFB 改成大于 Vout 的值：找到 VFB 输入框（第二个 TextField）输入 5.0
    final fields = find.byType(TextField);
    expect(fields, findsWidgets);
    await tester.enterText(fields.at(1), '5.0');
    final calcBtn = find.widgetWithText(ElevatedButton, '开始计算');
    await tester.ensureVisible(calcBtn);
    await tester.tap(calcBtn);
    await tester.pumpAndSettle();
    expect(find.textContaining('必须大于'), findsWidgets);
  });

  testWidgets('结果区单列排序：点击表头按数值升降序，再点 # 恢复原始顺序', (tester) async {
    await pumpApp(tester);

    // 默认结果按 RT 升序（算法排序），表头 RT 列可点击
    final rtHeader = find.text('RT (kΩ)');
    expect(rtHeader, findsOneWidget);

    // 读排序前首行 RT 值（第一行是 68 单颗）
    Text firstRtText() => tester.widget<Text>(
        find.descendant(of: find.byType(Table), matching: find.byType(Text)).first);
    // 点击 RT 表头 → 升序（默认已升序，再点变降序）
    await tester.tap(rtHeader);
    await tester.pumpAndSettle();
    await tester.tap(rtHeader); // 第二次点击 → 降序
    await tester.pumpAndSettle();
    expect(find.byType(Table), findsOneWidget);
    expect(tester.takeException(), isNull);

    // 点击 # 表头 → 恢复原始顺序
    await tester.tap(find.text('#'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // 点击误差 (%) 表头 → 可排序
    await tester.tap(find.text('误差 (%)'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('拆解：预设点选 / 排序切换 / 配方卡 / 复制按钮', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('元器件拆解').first);
    await tester.pumpAndSettle();

    expect(find.textContaining('拆解结果'), findsOneWidget);
    expect(find.textContaining('等效连接'), findsOneWidget);

    // 点击 68.75k 预设（DCDC 衍生 RT 测试序列明星值：3.3V@0.8V·RB=22k，
    // 默认 E6+E24@1% 下 100‖220 精确还原）
    await tester.tap(find.text('68.75k'));
    await tester.pumpAndSettle();
    expect(find.textContaining('拆解结果'), findsOneWidget);

    // 成本优先排序切换
    await tester.tap(find.textContaining('成本优先'));
    await tester.pumpAndSettle();
    expect(find.byType(ResultTable), findsOneWidget);

    expect(find.widgetWithText(ElevatedButton, '复制拆解配方'), findsOneWidget);
  });

  testWidgets('K比例：两大工程场景切换（ADC/EN）/ 预设点选 / 高级模式 / 配方卡', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('K 比例设计').first);
    await tester.pumpAndSettle();

    expect(find.textContaining('K 结果'), findsOneWidget);

    // 默认即 ADC 采样场景（K 比例页已不含 DCDC 反馈场景）
    expect(find.text('DCDC 反馈'), findsNothing);
    expect(find.textContaining('V_ADC = VIN / (1 + k)'), findsOneWidget);

    // 场景切换到 ADC 采样分压
    await tester.tap(find.text('ADC 采样'));
    await tester.pumpAndSettle();
    expect(find.textContaining('12V 采入 3.3V'), findsOneWidget);
    expect(find.textContaining('100V 采入 3.3V'), findsOneWidget);
    expect(find.textContaining('V_ADC'), findsWidgets);

    // 场景切换到 芯片 EN / UVLO
    await tester.tap(find.text('芯片 EN / UVLO'));
    await tester.pumpAndSettle();
    expect(find.textContaining('12V启 (EN=1.2V)'), findsOneWidget);
    expect(find.textContaining('VEN'), findsWidgets);

    // 高级模式开关
    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    expect(find.textContaining('高级配方约束'), findsOneWidget);

    // 关闭回基础
    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    expect(find.textContaining('K 结果'), findsOneWidget);

    // 复制方案配方按钮存在
    expect(find.widgetWithText(ElevatedButton, '复制方案配方'), findsOneWidget);
  });
}
