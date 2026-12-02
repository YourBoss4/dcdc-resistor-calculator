// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class SZh extends S {
  SZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => 'DCDC 电阻设计器';

  @override
  String get appName => '让天下没有\n难做的设计';

  @override
  String get appNameOneLine => '让天下没有难做的设计';

  @override
  String get appTagline => '工程师随身工具 · 桌面版';

  @override
  String get appLocalOnly => '纯本地运行 · 不上传数据';

  @override
  String get navDcdc => 'DCDC 分压';

  @override
  String get navDisassemble => '元器件拆解';

  @override
  String get navKRatio => 'K 比例设计';

  @override
  String get navHelp => '使用说明';

  @override
  String get langLabel => '语言';

  @override
  String get langAuto => '跟随系统';

  @override
  String get langZh => '简体中文';

  @override
  String get langEn => 'English';

  @override
  String get mNavDcdc => '分压';

  @override
  String get mNavDisassemble => '拆解';

  @override
  String get mNavKRatio => 'K比例';

  @override
  String get mNavHelp => '说明';

  @override
  String get dcdcPurpose => '输入 Vout 与 VFB，自动求解 RT/RB 分压组合';

  @override
  String get dcdcVoutLabel => '目标输出电压 Vout (V)';

  @override
  String get dcdcVfbLabel => '芯片反馈基准 VFB (V)';

  @override
  String get dcdcTolLabel => '容差 (%)';

  @override
  String get dcdcTolLabelMobile => '允许误差容差 (%)';

  @override
  String get dcdcCalcBtn => '开始计算';

  @override
  String get dcdcCopyRecipeBtn => '复制方案配方';

  @override
  String get dcdcCopyCurrentBtn => '复制当前';

  @override
  String get dcdcCopyAllBtn => '复制全部';

  @override
  String get dcdcExportAllBtn => '导出全部结果';

  @override
  String dcdcResultCount(String count) {
    return '计算结果 $count 组';
  }

  @override
  String get dcdcNoMatch => '暂无匹配方案';

  @override
  String dcdcSelectedTitle(String index) {
    return '当前选中方案 #$index';
  }

  @override
  String get dcdcColParts => '用料';

  @override
  String get dcdcErrInvalid => '请输入有效的电压数值（Vout 与 VFB 均需大于 0）';

  @override
  String get dcdcErrInvalidMobile => '请填写有效的输出电压与基准电压（均需大于 0）';

  @override
  String dcdcErrBuck(String vout, String vfb) {
    return '降压特性要求：输出电压 Vout (${vout}V) 必须大于芯片基准 VFB (${vfb}V)';
  }

  @override
  String get dcdcErrBuckMobile => '输出电压必须大于芯片基准 VFB（降压电路特性）';

  @override
  String get dcdcErrTol => '容差必须为非负数字';

  @override
  String get dcdcErrTolMobile => '容差需为不小于 0 的数字';

  @override
  String dcdcErrEmpty(String tol) {
    return '当前容差(±$tol%)下未搜寻到合适组合，可尝试放宽容差或取消指定RB';
  }

  @override
  String get dcdcErrEmptyMobile => '当前条件下未找到合适组合，可放宽容差或切换 RB 档位';

  @override
  String dcdcErrTruncated(String max) {
    return '匹配方案超过 $max 组，仅展示排序最前的 $max 组（收紧容差可减少结果）';
  }

  @override
  String dcdcErrCalc(String error) {
    return '计算出错：$error';
  }

  @override
  String get dcdcNoCopy => '暂无方案可复制';

  @override
  String get dcdcNoExport => '暂无结果可导出';

  @override
  String get dcdcCopiedCurrent => '✓ 已复制当前方案配方，可直接粘贴进原理图或BOM';

  @override
  String get dcdcCopiedCurrentMobile => '✓ 已复制当前方案配方';

  @override
  String dcdcCopiedAll(String count) {
    return '✓ 已复制全部 $count 组结果至剪贴板';
  }

  @override
  String dcdcCopiedAllMobile(String count) {
    return '✓ 已复制全部 $count 组结果';
  }

  @override
  String get dcdcPresetCommon => '3.3V (常用)';

  @override
  String get dcdcPresetUsb => '5.0V (USB)';

  @override
  String get dcdcPresetLowPower => '1.8V (低功耗)';

  @override
  String get dcdcPresetCore => '1.2V (内核)';

  @override
  String get dcdcPresetMps => '0.6V (主流MPS/TI)';

  @override
  String get dcdcPresetClassic => '0.8V (经典通用)';

  @override
  String get dcdcPresetMp1584 => '0.808V (MP1584)';

  @override
  String get dcdcPresetLm2596 => '1.23V (LM2596)';

  @override
  String get dcdcTmplRecipeTitle => '【DCDC 分压电阻配方】';

  @override
  String dcdcTmplTarget(String vout, String vfb) {
    return '• 目标电压: $vout V (芯片基准 VFB: $vfb V)';
  }

  @override
  String dcdcTmplK(String target, String actual) {
    return '• 分压比 K (RT/RB): 目标 $target | 实际 $actual';
  }

  @override
  String dcdcTmplRt(String rt, String method, String parts) {
    return '• 上偏置 RT: $rt kΩ  [$method: $parts kΩ]';
  }

  @override
  String dcdcTmplRb(String rb) {
    return '• 下偏置 RB: $rb kΩ  [单颗标准料]';
  }

  @override
  String dcdcTmplVout(String vout) {
    return '• 实际输出: $vout V';
  }

  @override
  String dcdcTmplErr(String err, String mv) {
    return '• 输出误差: $err% ($mv mV)';
  }

  @override
  String dcdcTmplIdiv(String idiv) {
    return '• 分压回路电流: $idiv';
  }

  @override
  String get dcdcTmplSummaryTitle => '【DCDC 分压计算结果汇总】';

  @override
  String dcdcTmplSummaryInput(String vout, String vfb, String tol) {
    return '输入目标: Vout=${vout}V, VFB=${vfb}V, 容差=$tol%';
  }

  @override
  String dcdcTmplSummaryTotal(String count) {
    return '方案总计: $count 组';
  }

  @override
  String dcdcRowSummary(
    String i,
    String vout,
    String rt,
    String parts,
    String rb,
    String err,
    String idiv,
    String method,
  ) {
    return '#$i | Vout=${vout}V | RT=${rt}k ($parts) | RB=${rb}k | 误差=$err% | 电流=$idiv | $method';
  }

  @override
  String dcdcRowSummaryMobile(
    String i,
    String vout,
    String rt,
    String parts,
    String rb,
    String err,
    String method,
  ) {
    return '#$i | Vout=${vout}V | RT=${rt}k ($parts) | RB=${rb}k | 误差=$err% | $method';
  }

  @override
  String get dcdcTmplDash =>
      '--------------------------------------------------------';

  @override
  String get methodParallel => '并联';

  @override
  String get methodSeries => '串联';

  @override
  String get methodSingle => '单颗';

  @override
  String get methodSingleLong => '单个电阻';

  @override
  String get methodTriple => '三并';

  @override
  String dcdcKDeriveTitle(String k) {
    return '工程推导：目标比例 K = $k';
  }

  @override
  String dcdcKDeriveFixed(String rb, String rt) {
    return '已固定常见 RB = $rb kΩ  →  目标 RT = $rt kΩ\n正在标准系列/用户序列中求解 RT 的【单颗 / 并联 / 串联】构成';
  }

  @override
  String get dcdcKDeriveHint =>
      '公式：Vout = VFB × (1 + K)。建议点选上方常用 RB（如 10k/22k），即可聚焦为单目标 RT 构成求解';

  @override
  String get dcdcHeaders =>
      '#|RT (kΩ)|RB (kΩ)|实际Vout (V)|误差 (mV)|误差 (%)|回路电流|方式|用料';

  @override
  String get mDcdcTitle => '分压电阻计算';

  @override
  String get mDcdcSubtitle => '输入目标电压，自动求解 RT / RB 贴片配方';

  @override
  String get mDcdcCard1 => '① 目标电压（芯片手册可查 VFB）';

  @override
  String get mDcdcCard2 => '② 下偏置 RB 档位（现成阻值，可选）';

  @override
  String get mDcdcCard3 => '③ 贴装指导（当前选中方案）';

  @override
  String get mDcdcCard4 => '④ 全部方案（点选切换上方指导）';

  @override
  String get mDcdcAuto => '自动推荐';

  @override
  String mDcdcTapNode(String vfb) {
    return '${vfb}V 采样节点';
  }

  @override
  String mDcdcComposition(String parts, String method) {
    return 'RT 由 $parts $method实现';
  }

  @override
  String mDcdcRtLine(String rt, String combo) {
    return 'RT 贴 $rt kΩ（$combo）';
  }

  @override
  String mDcdcRbLine(String rb, String vout) {
    return 'RB 贴 $rb kΩ  →  实际输出 $vout V';
  }

  @override
  String mDcdcErrLine(String err, String k) {
    return '误差 $err% · 分压比 K=$k';
  }

  @override
  String mDcdcTileTitle(String i, String rt, String rb) {
    return '#$i  RT ${rt}k / RB ${rb}k';
  }

  @override
  String mDcdcTileSub(String parts, String method, String vout) {
    return '$parts  $method · ${vout}V';
  }

  @override
  String get mDcdcFormula => 'Vout = VFB × (1 + RT/RB)';

  @override
  String get tunerAll => '全部推荐';

  @override
  String get tunerAllDesc => '全系列自动搜寻最优解';

  @override
  String tunerBandPrefix(String code) {
    return 'BAND · $code  ·  K<1 低压优选';
  }

  @override
  String get tunerGear1 => '低压大动态·抗噪佳';

  @override
  String get tunerGear2 => '经典通用·最常用料';

  @override
  String get tunerGear3 => '工业标准阻值';

  @override
  String get tunerGear4 => '低静态电流·省电';

  @override
  String get tunerGear5 => '小Vout/K<1·高阻省电';

  @override
  String get tunerGear6 => '1%精密标准料';

  @override
  String get tunerGear7 => '微功耗·超低漏电';

  @override
  String get cirTapNode => '采样节点';

  @override
  String cirRtImpl(String method) {
    return 'RT 实现: $method';
  }

  @override
  String get cirParallelShort => '并';

  @override
  String cirSeriesSuffix(String label) {
    return '$label (串)';
  }

  @override
  String get disPurpose => '手头没有非标阻值？自动拆解为最少颗数、最通用的标准电阻串并联方案';

  @override
  String get disCardTitle => '拆解目标';

  @override
  String get disTargetLabel => '目标阻值 (kΩ)';

  @override
  String get disTargetHint => '例：33 或 29.4';

  @override
  String get disPrecLabel => '允许精度 (%)';

  @override
  String get disPrecHint => '允许偏离目标阻值的百分比，例 1 表示 ±1%';

  @override
  String get disCustomLabel => '补充私有阻值 (kΩ, 可选)';

  @override
  String get disCustomHint => '例：33, 47, 68';

  @override
  String get disCalcBtn => '开始拆解';

  @override
  String get disSeriesTitle => '允许阻值系列';

  @override
  String get disSeriesE6 => 'E6 (超通用大宗料)';

  @override
  String get disSeriesE12 => 'E12 (常规料)';

  @override
  String get disSeriesE24 => 'E24 (标准精密料)';

  @override
  String get disSeriesE96 => 'E96 (1% 高精料)';

  @override
  String get disSortTitle => '排序视角';

  @override
  String get disSortError => '误差优先（最逼近目标阻值）';

  @override
  String get disSortCost => '成本优先（E6 大宗料优先 · 降本）';

  @override
  String disResultCount(String count) {
    return '拆解结果 $count 组 (点击任意行可在上方查看等效电路)';
  }

  @override
  String get disNoMatch => '暂无匹配拆解组合，可放宽精度或勾选更多系列';

  @override
  String get disNoMatchMobile => '暂无匹配组合，可勾选更多系列或放宽容差';

  @override
  String get disNoResult => '暂无拆解组合';

  @override
  String get disHeaders => '#|推荐用料|等效总阻值(kΩ)|连接方式|误差(%)';

  @override
  String get disTargetCol => '目标阻值';

  @override
  String disEqMethod(String method) {
    return '等效连接: $method';
  }

  @override
  String disErrLabel(String err) {
    return '误差: $err%';
  }

  @override
  String get disCopyBtn => '复制拆解配方';

  @override
  String get disCopyAllBtn => '复制全部配方';

  @override
  String get disErrInvalid => '请输入有效的目标阻值（> 0，单位 kΩ）';

  @override
  String get disErrPrec => '精度必须为非负数字（%）';

  @override
  String disErrTruncated(String max) {
    return '匹配配方超过 $max 组，仅展示排序最前的 $max 组（收紧精度可减少结果）';
  }

  @override
  String disErrTruncatedMobile(String max) {
    return '匹配配方超过 $max 组，仅展示误差最小的前 $max 组';
  }

  @override
  String disErrCalc(String error) {
    return '拆解失败：$error';
  }

  @override
  String get disCopiedCurrent => '✓ 已复制当前拆解配方到剪贴板';

  @override
  String disCopiedAll(String count) {
    return '✓ 已复制全部 $count 组拆解方案至剪贴板';
  }

  @override
  String disCopiedAllMobile(String count) {
    return '✓ 已复制全部 $count 组拆解配方';
  }

  @override
  String get disTmplRecipeTitle => '【元器件拆解配方】';

  @override
  String disTmplTarget(String target) {
    return '• 目标阻值: $target kΩ';
  }

  @override
  String disTmplMethod(String parts, String method) {
    return '• 拆解方案: $parts ($method)';
  }

  @override
  String disTmplTotal(String total) {
    return '• 等效总阻值: $total kΩ';
  }

  @override
  String disTmplErr(String err) {
    return '• 偏离误差: $err%';
  }

  @override
  String disTmplSummaryTitle(String target, String count) {
    return '【目标阻值 ${target}kΩ 拆解结果汇总 (共 $count 组)】';
  }

  @override
  String disRowSummary(
    String i,
    String parts,
    String method,
    String total,
    String err,
  ) {
    return '#$i | $parts ($method) | 总计=${total}kΩ | 误差=$err%';
  }

  @override
  String get mDisTitle => '元器件拆解';

  @override
  String get mDisSubtitle => '目标阻值买不到单颗？拆成串并联贴片组合';

  @override
  String get mDisCard1 => '① 目标阻值与精度';

  @override
  String get mDisCard2 => '② 全部拆解配方（误差升序）';

  @override
  String get mDisE6 => 'E6 大宗料';

  @override
  String get mDisE24 => 'E24 精密料';

  @override
  String mDisErrLine(String method, String err) {
    return '$method · 误差 $err%';
  }

  @override
  String get mKTitle => 'K 比例设计';

  @override
  String get mKSubtitle => '给定 R1÷R2 比例，反推标准电阻对（ADC 采集 / EN 门限）';

  @override
  String get mKCard1 => '① 目标比例 k = R1 ÷ R2';

  @override
  String get mKCard2 => '② 可用电阻对（R1 上偏置 / R2 下偏置）';

  @override
  String get mKLabel => '分压比 k = R1 ÷ R2';

  @override
  String get mKCalcBtn => '计算电阻对';

  @override
  String get mKCopyAllBtn => '复制全部电阻对';

  @override
  String get mKNoMatch => '暂无匹配，可放宽容差';

  @override
  String mKTruncated(String max) {
    return '匹配电阻对超过 $max 组，仅展示排序最前的 $max 组（收紧容差可减少结果）';
  }

  @override
  String mKTopLabel(String k) {
    return '输入端 · 目标比例 k=$k';
  }

  @override
  String mKTapLabel(String k) {
    return '分压抽头 k=$k';
  }

  @override
  String get mKFormula => 'k = R1 / R2  →  V采样 = Vin × 1/(1 + k)';

  @override
  String mKPairLine(String r1, String r2) {
    return 'R1 = $r1 kΩ   R2 = $r2 kΩ';
  }

  @override
  String mKPairSub(String k, String err) {
    return '实际比例 $k · 误差 $err%';
  }

  @override
  String mKCopiedAll(String count) {
    return '✓ 已复制全部 $count 组电阻对';
  }

  @override
  String mKTmplTitle(String k, String count) {
    return '【目标比例 k=$k 电阻对汇总 (共 $count 组)】';
  }

  @override
  String mKRowSummary(String i, String r1, String r2, String k, String err) {
    return '#$i | R1=${r1}k | R2=${r2}k | k=$k | 误差=$err%';
  }

  @override
  String mKErrLine(String err) {
    return '误差 $err%';
  }

  @override
  String get mHelpTitle => '使用说明';

  @override
  String get mHelpSubtitle => '让天下没有难做的设计';

  @override
  String get mHelpCard1 => '三步上手';

  @override
  String get mHelpCard2 => '误差颜色怎么看';

  @override
  String get mHelpStep1Title => '分压';

  @override
  String get mHelpStep1 => '填 Vout 与 VFB（查芯片手册），点开始计算，得到 RT / RB 贴片配方。';

  @override
  String get mHelpStep2Title => '拆解';

  @override
  String get mHelpStep2 => '目标阻值买不到单颗时，把它拆成 E6/E24 的串并联组合。';

  @override
  String get mHelpStep3Title => 'K 比例';

  @override
  String get mHelpStep3 => 'ADC 采样、芯片 EN 欠压锁定等场景只需给定 R1÷R2 比例。';

  @override
  String get mHelpLegend1 => '翡翠绿 = 零误差 / 极优，可直接抄进原理图';

  @override
  String get mHelpLegend2 => '暖橙到红 = 超压，输出偏高（可作 IR 压降裕量）';

  @override
  String get mHelpLegend3 => '冷蓝到深蓝 = 欠压，输出偏低（优先级最低）';

  @override
  String get mHelpFooter => '纯本地运行 · 不上传数据 · 电阻单位统一为 kΩ';

  @override
  String get kSc1Title => 'MCU / ADC 采集分压采样';

  @override
  String get kSc1Short => 'ADC 采样';

  @override
  String get kSc1Formula =>
      'V_ADC = VIN / (1 + k)   [衰减比 1 + k = VIN / V_ADC, k = R1 / R2]';

  @override
  String get kSc1Top => '待测高压 VIN';

  @override
  String get kSc1Tap => 'ADC 采样脚';

  @override
  String get kSc1Bottom => 'AGND';

  @override
  String get kSc1Circuit => 'V_ADC = VIN × R2/(R1+R2)';

  @override
  String kSc1Derive(String vadc, String util) {
    return '若待测高压 VIN=12V → 采集脚电压 V_ADC = ${vadc}V (3.3V量程利用率 $util%)';
  }

  @override
  String get kSc2Title => '电源芯片 EN 启振 / 欠压锁定 (UVLO)';

  @override
  String get kSc2Short => '芯片 EN / UVLO';

  @override
  String get kSc2Formula =>
      'VIN(start) = VEN(th) × (1 + k)   [母线启动门限 = VEN(th) × (1 + R1 / R2)]';

  @override
  String get kSc2Top => '母线电源 VIN';

  @override
  String get kSc2Tap => '芯片使能 EN';

  @override
  String get kSc2Bottom => 'GND';

  @override
  String get kSc2Circuit => 'VEN = VIN × R2/(R1+R2)';

  @override
  String kSc2Derive(String vin) {
    return '若芯片 EN 内部阈值 VEN(th)=1.2V → 母线启振启动门限 VIN(start) = ${vin}V';
  }

  @override
  String get kP12to33 => '12V 采入 3.3V';

  @override
  String get kP12to33D => '车载/12V母线';

  @override
  String get kP24to33 => '24V 采入 3.3V';

  @override
  String get kP24to33D => '工控/PLC总线';

  @override
  String get kP5to33 => '5V 采入 3.3V';

  @override
  String get kP5to33D => 'USB 5V 测压';

  @override
  String get kP48to33 => '48V 采入 3.3V';

  @override
  String get kP48to33D => 'PoE/通信电源';

  @override
  String get kP36to33 => '36V 采入 3.3V';

  @override
  String get kP36to33D => '电动两轮/光伏';

  @override
  String get kP100to33 => '100V 采入 3.3V';

  @override
  String get kP100to33D => '光伏逆变/电池组';

  @override
  String get kP74to33 => '7.4V双锂 采 3.3V';

  @override
  String get kP74to33D => '无人机/航模';

  @override
  String get kP12to25 => '12V 采入 2.5V';

  @override
  String get kP12to25D => '12bit VREF=2.5V';

  @override
  String get kP24to25 => '24V 采入 2.5V';

  @override
  String get kP24to25D => 'PLC 模拟前端';

  @override
  String get kP5to25 => '5V 采入 2.5V';

  @override
  String get kP5to25D => '半分压经典';

  @override
  String get kP12to2048 => '12V 采入 2.048V';

  @override
  String get kP12to2048D => 'ADS1115 前端';

  @override
  String get kP24to2048 => '24V 采入 2.048V';

  @override
  String get kP24to2048D => '仪表放大前级';

  @override
  String get kP42to18 => '4.2V锂电采入1.8V';

  @override
  String get kP42to18D => '可穿戴微功耗';

  @override
  String get kP12to18 => '12V 采入 1.8V';

  @override
  String get kP12to18D => '1.8V ADC 采 12V';

  @override
  String get kP37to18 => '3.7V单锂 采 1.8V';

  @override
  String get kP37to18D => 'TWS 耳机电量计';

  @override
  String get kP15to30 => '15V 采入 3.0V';

  @override
  String get kP15to30D => '车载装饰灯条';

  @override
  String get kPEn12 => '12V启 (EN=1.2V)';

  @override
  String get kPEn12D => '防 12V 欠压倒灌';

  @override
  String get kPEn9 => '9V启 (EN=1.2V)';

  @override
  String get kPEn9D => '9V 最低工作电压';

  @override
  String get kPEn45 => '4.5V启 (EN=1.2V)';

  @override
  String get kPEn45D => '5V 电源欠压保护';

  @override
  String get kPEn18 => '18V启 (EN=1.2V)';

  @override
  String get kPEn18D => '24V 系统欠压锁定';

  @override
  String get kPEn105 => '10.5V启 (1.25V)';

  @override
  String get kPEn105D => '铅酸/12V防亏电';

  @override
  String get kPEn6 => '6V启 (EN=0.8V)';

  @override
  String get kPEn6D => '0.8V 低压使能';

  @override
  String get kPEn24 => '24V启 (EN=1.2V)';

  @override
  String get kPEn24D => '工控 24V 母线锁定';

  @override
  String get kParamCardTitle => '分压比参数 (k = R1 / R2)';

  @override
  String get kInputLabel => '目标比例 k = R1 / R2';

  @override
  String get kInputHint => '例：4.5 或 2.636';

  @override
  String get kRefreshTip => '按当前输入重新计算';

  @override
  String get kPrecLabel => '允许容差 (%)';

  @override
  String get kPrecQuick => '容差快捷';

  @override
  String get kAdvancedTitle => '高级求解模式';

  @override
  String get kAdvancedSub => '支持串并联、优先元件与阻值限制';

  @override
  String get kAdvCardTitle => '高级配方约束';

  @override
  String get kUserValuesLabel => '优先元件库 (kΩ)';

  @override
  String get kUserValuesHint => '例：4.7, 10, 22, 47';

  @override
  String get kForbiddenLabel => '禁用阻值 (kΩ)';

  @override
  String get kForbiddenHint => '例：0, 1000';

  @override
  String get kR1BoundsLabel => 'R1 范围 (kΩ)';

  @override
  String get kR2BoundsLabel => 'R2 范围 (kΩ)';

  @override
  String get kUseE24 => 'E24 系列';

  @override
  String get kUseE96 => 'E96 系列';

  @override
  String get kUseE6 => 'E6 大宗';

  @override
  String get kR1Series => 'R1 串联';

  @override
  String get kR1Parallel => 'R1 并联';

  @override
  String get kR2Series => 'R2 串联';

  @override
  String get kR2Parallel => 'R2 并联';

  @override
  String get kMaxParts => '最大元件颗数';

  @override
  String get kParts1 => '单颗(最简)';

  @override
  String get kParts2 => '最多2颗';

  @override
  String get kParts3 => '最多3颗';

  @override
  String kSelectedTitle(String index) {
    return '当前选中贴装方案 #$index';
  }

  @override
  String kErrBadge(String err) {
    return '误差 $err%';
  }

  @override
  String kAssemblyLine(String r1, String r2, String k) {
    return '贴装指导：R1 贴 $r1，R2 贴 $r2  →  实际分压比 k = $k';
  }

  @override
  String kDeriveLine(String note) {
    return '场景推算：$note';
  }

  @override
  String kResultCount(String count) {
    return 'K 结果 $count 组 (点击任意行可在上方刷新电路与配方)';
  }

  @override
  String get kCopyAllBtn => '复制全部';

  @override
  String get kNoMatch => '暂无匹配方案，可调整目标 k 或放宽容差';

  @override
  String get kHeadersAdv => '#|R1 (贴片组合)|R2 (贴片组合)|实际 k|误差 (%)|颗数';

  @override
  String get kHeadersBasic => '#|R1 贴 (kΩ)|R2 贴 (kΩ)|实际 k|目标档位|误差 (%)';

  @override
  String get kErrInvalid => '请输入有效的目标比例 k（需 > 0）';

  @override
  String get kErrPrec => '容差必须为 0 ~ 100 之间的数字';

  @override
  String get kErrBounds => 'R1/R2 范围格式非法，应为「最小值,最大值」且均 > 0';

  @override
  String get kErrNoSeries => 'E24 / E96 / E6 至少勾选一项（或提供优先元件）';

  @override
  String get kErrNoUser => '请先提供优先元件或勾选 E24 / E96';

  @override
  String kErrCalc(String error) {
    return '计算出错: $error';
  }

  @override
  String get kNoCopy => '暂无方案可复制';

  @override
  String get kCopiedCurrent => '✓ 已复制贴片方案与工程推算到剪贴板';

  @override
  String kCopiedAll(String count) {
    return '✓ 已导出 $count 组方案至剪贴板';
  }

  @override
  String kTmplTitle(String scenario) {
    return '【K 比例分压贴片方案 - $scenario】';
  }

  @override
  String kTmplScenario(String title) {
    return '• 应用场景: $title';
  }

  @override
  String kTmplFormula(String formula) {
    return '• 物理关系: $formula';
  }

  @override
  String kTmplTarget(String k) {
    return '• 目标比例 k: $k';
  }

  @override
  String kTmplTargetApprox(String k, String approx) {
    return '• 目标比例 k: $k (逼近档位: $approx)';
  }

  @override
  String kTmplAssembly(String r1, String r2) {
    return '• 贴装指导: R1 贴 $r1，R2 贴 $r2';
  }

  @override
  String kTmplAssemblyBasic(String r1, String r2) {
    return '• 贴装指导: R1 贴 $r1 kΩ (单颗标准E24)，R2 贴 $r2 kΩ (单颗标准E24)';
  }

  @override
  String kTmplActual(String k, String err) {
    return '• 实际分压比: k = $k (误差: $err%)';
  }

  @override
  String kTmplDerive(String note) {
    return '• 场景推算: $note';
  }

  @override
  String kTmplParts(String n) {
    return '• 用料颗数: $n 颗';
  }

  @override
  String kRowAdv(String i, String r1, String r2, String k, String err) {
    return '#$i | R1=$r1 | R2=$r2 | 实际k=$k | 误差=$err%';
  }

  @override
  String kRowBasic(String i, String r1, String r2, String k, String err) {
    return '#$i | R1=${r1}k | R2=${r2}k | 实际k=$k | 误差=$err%';
  }

  @override
  String kImplSingle(String value) {
    return '$value (单颗)';
  }

  @override
  String kImplCombo(String value, String parts, String method) {
    return '$value ($parts $method)';
  }

  @override
  String get kSeriesDefault => '默认 (R2=E24)';

  @override
  String get kSeriesDefaultHint => '跨端对拍口径，R1 为计算值';

  @override
  String get kSeriesE24 => '全 E24';

  @override
  String get kSeriesE24Hint => 'R1/R2 都用 1% 精密料';

  @override
  String get kSeriesE12 => '全 E12';

  @override
  String get kSeriesE12Hint => '常规料收紧';

  @override
  String get kSeriesE6 => '仅 E6 大宗';

  @override
  String get kSeriesE6Hint => '5% 大宗料·成本最低';

  @override
  String get kDiagTopDefault => '输入端 IN';

  @override
  String get kDiagTapDefault => '分压抽头';

  @override
  String get helpCh1 => 'DCDC 分压计算';

  @override
  String get helpCh1Para =>
      '给定输出电压 Vout 与反馈电压 VFB，反推 RT（上拉）与 RB（下拉）的阻值组合，并按优先级给出用料建议。';

  @override
  String get helpCh1Item1 => 'RB 三模式';

  @override
  String get helpCh1Item1Body =>
      '常用：5 个常用 RB 值，覆盖绝大多数设计；扩展：扩展 RB 取值数组，放宽范围；库存库：按现有物料选型。';

  @override
  String get helpCh1Item2 => '库存库';

  @override
  String get helpCh1Item2Body =>
      '命中真实库存方案，已验证 100||82 / 27+27 等 6 个方案，适合按手上现有物料直接投产。';

  @override
  String get helpCh2 => '刻意设计（勿误解为 bug）';

  @override
  String get helpCh2Item1 => '① 误差偏好';

  @override
  String get helpCh2Item1Body =>
      '完全准确 > 轻微过压 > 较高过压 > 欠压。原因：走线存在压降 IR drop，需要 5V 时设计为 5.05V，到负载端正好 5V；因此正误差允许到 +容差，负误差只放到 -1%。';

  @override
  String get helpCh2Item2 => '② 一颗 RT + 一颗 RB 排最前';

  @override
  String get helpCh2Item2Body => '用料最少，原理图 / PCB 都不用改，BOM 也最方便。';

  @override
  String get helpCh2Item3 => '③ 并联强优先';

  @override
  String get helpCh2Item3Body =>
      'RT 位预留并联电容位，把电容换成电阻即可不改板优化，因此并联方案优先级高于需要改板的串联。';

  @override
  String get helpCh2Item4 => '④ E6 分压不含 1.5（拆解含）';

  @override
  String get helpCh2Item4Body => '这是刻意区分：分压与拆解使用不同档位口径，不是遗漏。';

  @override
  String get helpCh3 => '元器件拆解 / K 比例';

  @override
  String get helpCh3Item1 => '元器件拆解';

  @override
  String get helpCh3Item1Body =>
      '给定目标阻值，列出单颗 / 串联 / 并联的全部实现方案。支持成本优先视角（优先 E6 大宗料，逆向降本已合并于此）。';

  @override
  String get helpCh3Item2 => 'K 比例';

  @override
  String get helpCh3Item2Body =>
      '比例 k = R1/R2（R1 上偏置 / R2 下偏置）。给定目标 k，反推满足该比例的电阻对。基础模式会把 k 自动扩展为多档位、R2 取标准 E24 阻值；需要自定义物料/约束时再开启高级模式。';

  @override
  String get helpCh4 => '数据来源';

  @override
  String get helpCh4Item1 => '算法真源';

  @override
  String get helpCh4Item1Body => '小程序 calc.js。';

  @override
  String get helpCh4Item2 => '一致性';

  @override
  String get helpCh4Item2Body => 'Web / 小程序 / Flutter / Python 四端对拍 0 差异。';

  @override
  String get helpCh4Item3 => '单位约定';

  @override
  String get helpCh4Item3Body => '电阻统一使用 kΩ。';

  @override
  String get helpCh5 => '速查手册与测试序列（网页表格与打印）';

  @override
  String get helpCh5Item1 => '黄金解速查表';

  @override
  String get helpCh5Item1Body =>
      '覆盖 17 芯片基准 × 17 输出电压（共 172 场景 344 组金银铜奖牌解），见 docs/黄金解速查表.html，支持多维筛选、查询与 A4 打印。';

  @override
  String get helpCh5Item2 => '衍生 RT 测试序列';

  @override
  String get helpCh5Item2Body =>
      '覆盖 17 芯片基准 × 22 输出电压 × 4 档 RB（共 971 项唯一 RT），见 docs/DCDC衍生RT测试序列.html，可拆解域内覆盖率 100%。';

  @override
  String get helpCh5Item3 => '打印友好设计';

  @override
  String get helpCh5Item3Body =>
      '自带 @media print 打印专属优化，自动隐藏操作控件，跨页自动重复表头，防单行断裂。';

  @override
  String get resultEmpty => '暂无结果';

  @override
  String get logicErrNonNegFinite => '必须为非负有限数';

  @override
  String get logicErrPosFinite => '必须为正有限数';

  @override
  String get logicErrNoSeries => '请至少勾选一个系列（E6/E12/E24）';

  @override
  String logicErrUnknownSeries(String list) {
    return '未知系列: $list';
  }

  @override
  String get logicErrParts => '只能是 1/2/3';

  @override
  String get inventoryZeroErr => '0误差';
}
