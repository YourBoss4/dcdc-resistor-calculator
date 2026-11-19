/// 兼容层：旧 UI 使用 disassembleResistorCalc；真源实现在 disassemble_core.dart。
/// 移植自 core/dcdc_core.py: disassemble_resistor
export 'disassemble_core.dart'
    show DisassembleResult, disassembleResistor, disassemble_resistor;

import 'disassemble_core.dart';

/// 旧 UI 调用的驼峰入口，参数语义与 disassembleResistor 完全一致。
List<DisassembleResult> disassembleResistorCalc({
  required double target,
  required double precision,
  bool e6 = false,
  bool e12 = false,
  bool e24 = false,
  bool e96 = false,
  List<double>? custom,
}) =>
    disassembleResistor(target, precision,
        e6: e6, e12: e12, e24: e24, e96: e96, custom: custom);
