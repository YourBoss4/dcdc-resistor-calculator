// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class SEn extends S {
  SEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'DCDC Resistor Designer';

  @override
  String get appName => 'No design\nis too hard';

  @override
  String get appNameOneLine => 'No design is too hard';

  @override
  String get appTagline => 'Engineer\'s pocket tool · Desktop';

  @override
  String get appLocalOnly => 'Runs locally · No data upload';

  @override
  String get navDcdc => 'DCDC Divider';

  @override
  String get navDisassemble => 'Disassemble';

  @override
  String get navKRatio => 'K Ratio';

  @override
  String get navHelp => 'Help';

  @override
  String get langLabel => 'Language';

  @override
  String get langAuto => 'System';

  @override
  String get langZh => '简体中文';

  @override
  String get langEn => 'English';

  @override
  String get mNavDcdc => 'Divider';

  @override
  String get mNavDisassemble => 'Split';

  @override
  String get mNavKRatio => 'K Ratio';

  @override
  String get mNavHelp => 'Help';

  @override
  String get dcdcPurpose => 'Enter Vout and VFB to solve RT/RB divider pairs';

  @override
  String get dcdcVoutLabel => 'Target output Vout (V)';

  @override
  String get dcdcVfbLabel => 'Feedback reference VFB (V)';

  @override
  String get dcdcTolLabel => 'Tolerance (%)';

  @override
  String get dcdcTolLabelMobile => 'Allowed tolerance (%)';

  @override
  String get dcdcCalcBtn => 'Calculate';

  @override
  String get dcdcCopyRecipeBtn => 'Copy recipe';

  @override
  String get dcdcCopyCurrentBtn => 'Copy current';

  @override
  String get dcdcCopyAllBtn => 'Copy all';

  @override
  String get dcdcExportAllBtn => 'Export all';

  @override
  String dcdcResultCount(String count) {
    return '$count results';
  }

  @override
  String get dcdcNoMatch => 'No matching solution';

  @override
  String dcdcSelectedTitle(String index) {
    return 'Selected #$index';
  }

  @override
  String get dcdcColParts => 'Parts';

  @override
  String get dcdcErrInvalid =>
      'Enter valid voltages (Vout and VFB must be > 0)';

  @override
  String get dcdcErrInvalidMobile =>
      'Enter valid Vout and VFB (both must be > 0)';

  @override
  String dcdcErrBuck(String vout, String vfb) {
    return 'Buck topology: Vout (${vout}V) must be greater than VFB (${vfb}V)';
  }

  @override
  String get dcdcErrBuckMobile =>
      'Vout must be greater than VFB (buck topology)';

  @override
  String get dcdcErrTol => 'Tolerance must be a non-negative number';

  @override
  String get dcdcErrTolMobile => 'Tolerance must be ≥ 0';

  @override
  String dcdcErrEmpty(String tol) {
    return 'No match at ±$tol% tolerance; try a wider tolerance or clear the RB lock';
  }

  @override
  String get dcdcErrEmptyMobile =>
      'No match under current settings; widen tolerance or switch RB band';

  @override
  String dcdcErrTruncated(String max) {
    return 'Over $max matches; showing top $max only (tighten tolerance to reduce)';
  }

  @override
  String dcdcErrCalc(String error) {
    return 'Calculation error: $error';
  }

  @override
  String get dcdcNoCopy => 'Nothing to copy';

  @override
  String get dcdcNoExport => 'No results to export';

  @override
  String get dcdcCopiedCurrent =>
      '✓ Recipe copied, ready to paste into schematic or BOM';

  @override
  String get dcdcCopiedCurrentMobile => '✓ Recipe copied';

  @override
  String dcdcCopiedAll(String count) {
    return '✓ Copied all $count results';
  }

  @override
  String dcdcCopiedAllMobile(String count) {
    return '✓ Copied $count results';
  }

  @override
  String get dcdcPresetCommon => '3.3V (common)';

  @override
  String get dcdcPresetUsb => '5.0V (USB)';

  @override
  String get dcdcPresetLowPower => '1.8V (low power)';

  @override
  String get dcdcPresetCore => '1.2V (core)';

  @override
  String get dcdcPresetMps => '0.6V (MPS/TI common)';

  @override
  String get dcdcPresetClassic => '0.8V (classic)';

  @override
  String get dcdcPresetMp1584 => '0.808V (MP1584)';

  @override
  String get dcdcPresetLm2596 => '1.23V (LM2596)';

  @override
  String get dcdcTmplRecipeTitle => '[DCDC Divider Resistor Recipe]';

  @override
  String dcdcTmplTarget(String vout, String vfb) {
    return '• Target Vout: $vout V (VFB: $vfb V)';
  }

  @override
  String dcdcTmplK(String target, String actual) {
    return '• Divider ratio K (RT/RB): target $target | actual $actual';
  }

  @override
  String dcdcTmplRt(String rt, String method, String parts) {
    return '• Upper RT: $rt kΩ  [$method: $parts kΩ]';
  }

  @override
  String dcdcTmplRb(String rb) {
    return '• Lower RB: $rb kΩ  [single standard part]';
  }

  @override
  String dcdcTmplVout(String vout) {
    return '• Actual Vout: $vout V';
  }

  @override
  String dcdcTmplErr(String err, String mv) {
    return '• Output error: $err% ($mv mV)';
  }

  @override
  String dcdcTmplIdiv(String idiv) {
    return '• Divider current: $idiv';
  }

  @override
  String get dcdcTmplSummaryTitle => '[DCDC Divider Results Summary]';

  @override
  String dcdcTmplSummaryInput(String vout, String vfb, String tol) {
    return 'Input: Vout=${vout}V, VFB=${vfb}V, tolerance=$tol%';
  }

  @override
  String dcdcTmplSummaryTotal(String count) {
    return 'Total: $count solutions';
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
    return '#$i | Vout=${vout}V | RT=${rt}k ($parts) | RB=${rb}k | err=$err% | I=$idiv | $method';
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
    return '#$i | Vout=${vout}V | RT=${rt}k ($parts) | RB=${rb}k | err=$err% | $method';
  }

  @override
  String get dcdcTmplDash =>
      '--------------------------------------------------------';

  @override
  String get methodParallel => 'parallel';

  @override
  String get methodSeries => 'series';

  @override
  String get methodSingle => 'single';

  @override
  String get methodSingleLong => 'single resistor';

  @override
  String get methodTriple => '3-in-parallel';

  @override
  String dcdcKDeriveTitle(String k) {
    return 'Engineering: target ratio K = $k';
  }

  @override
  String dcdcKDeriveFixed(String rb, String rt) {
    return 'RB fixed at $rb kΩ  →  target RT = $rt kΩ\nSolving RT as [single / parallel / series] in standard or user series';
  }

  @override
  String get dcdcKDeriveHint =>
      'Formula: Vout = VFB × (1 + K). Pick a common RB above (e.g. 10k/22k) to focus on a single RT target';

  @override
  String get dcdcHeaders =>
      '#|RT (kΩ)|RB (kΩ)|Vout (V)|Err (mV)|Err (%)|Current|Method|Parts';

  @override
  String get mDcdcTitle => 'Divider Resistors';

  @override
  String get mDcdcSubtitle =>
      'Enter target voltage to solve RT / RB SMD recipe';

  @override
  String get mDcdcCard1 => '① Target voltage (VFB from datasheet)';

  @override
  String get mDcdcCard2 => '② Lower RB band (stock value, optional)';

  @override
  String get mDcdcCard3 => '③ Assembly guide (selected)';

  @override
  String get mDcdcCard4 => '④ All solutions (tap to switch guide above)';

  @override
  String get mDcdcAuto => 'Auto';

  @override
  String mDcdcTapNode(String vfb) {
    return '${vfb}V sense node';
  }

  @override
  String mDcdcComposition(String parts, String method) {
    return 'RT = $parts in $method';
  }

  @override
  String mDcdcRtLine(String rt, String combo) {
    return 'RT: $rt kΩ ($combo)';
  }

  @override
  String mDcdcRbLine(String rb, String vout) {
    return 'RB: $rb kΩ  →  actual Vout $vout V';
  }

  @override
  String mDcdcErrLine(String err, String k) {
    return 'Error $err% · K = $k';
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
  String get tunerAll => 'All bands';

  @override
  String get tunerAllDesc => 'Auto-search all bands';

  @override
  String tunerBandPrefix(String code) {
    return 'BAND · $code  ·  K<1 low-V pick';
  }

  @override
  String get tunerGear1 => 'Low-V, wide dynamic range';

  @override
  String get tunerGear2 => 'Classic, most common part';

  @override
  String get tunerGear3 => 'Industrial standard value';

  @override
  String get tunerGear4 => 'Low quiescent current';

  @override
  String get tunerGear5 => 'Small Vout / K<1, high-R saving';

  @override
  String get tunerGear6 => '1% precision standard part';

  @override
  String get tunerGear7 => 'Micro-power, ultra-low leakage';

  @override
  String get cirTapNode => 'sense node';

  @override
  String cirRtImpl(String method) {
    return 'RT impl: $method';
  }

  @override
  String get cirParallelShort => 'par';

  @override
  String cirSeriesSuffix(String label) {
    return '$label (series)';
  }

  @override
  String get disPurpose =>
      'No odd value in stock? Auto-split into the fewest, most common standard resistors';

  @override
  String get disCardTitle => 'Target';

  @override
  String get disTargetLabel => 'Target resistance (kΩ)';

  @override
  String get disTargetHint => 'e.g. 33 or 29.4';

  @override
  String get disPrecLabel => 'Allowed precision (%)';

  @override
  String get disPrecHint => 'Allowed deviation, e.g. 1 means ±1%';

  @override
  String get disCustomLabel => 'Custom values (kΩ, optional)';

  @override
  String get disCustomHint => 'e.g. 33, 47, 68';

  @override
  String get disCalcBtn => 'Disassemble';

  @override
  String get disSeriesTitle => 'Allowed series';

  @override
  String get disSeriesE6 => 'E6 (bulk stock)';

  @override
  String get disSeriesE12 => 'E12 (regular)';

  @override
  String get disSeriesE24 => 'E24 (standard precision)';

  @override
  String get disSeriesE96 => 'E96 (1% high precision)';

  @override
  String get disSortTitle => 'Sort by';

  @override
  String get disSortError => 'Error first (closest to target)';

  @override
  String get disSortCost => 'Cost first (E6 bulk first · cost down)';

  @override
  String disResultCount(String count) {
    return '$count results (click a row to view equivalent circuit above)';
  }

  @override
  String get disNoMatch => 'No match; widen precision or enable more series';

  @override
  String get disNoMatchMobile =>
      'No match; enable more series or widen tolerance';

  @override
  String get disNoResult => 'No combinations';

  @override
  String get disHeaders => '#|Parts|Total (kΩ)|Method|Error (%)';

  @override
  String get disTargetCol => 'Target';

  @override
  String disEqMethod(String method) {
    return 'Equivalent: $method';
  }

  @override
  String disErrLabel(String err) {
    return 'Error: $err%';
  }

  @override
  String get disCopyBtn => 'Copy recipe';

  @override
  String get disCopyAllBtn => 'Copy all recipes';

  @override
  String get disErrInvalid => 'Enter a valid target (> 0, in kΩ)';

  @override
  String get disErrPrec => 'Precision must be a non-negative number (%)';

  @override
  String disErrTruncated(String max) {
    return 'Over $max matches; showing top $max (tighten precision to reduce)';
  }

  @override
  String disErrTruncatedMobile(String max) {
    return 'Over $max matches; showing the $max closest';
  }

  @override
  String disErrCalc(String error) {
    return 'Disassembly failed: $error';
  }

  @override
  String get disCopiedCurrent => '✓ Recipe copied';

  @override
  String disCopiedAll(String count) {
    return '✓ Copied all $count recipes';
  }

  @override
  String disCopiedAllMobile(String count) {
    return '✓ Copied $count recipes';
  }

  @override
  String get disTmplRecipeTitle => '[Component Disassembly Recipe]';

  @override
  String disTmplTarget(String target) {
    return '• Target: $target kΩ';
  }

  @override
  String disTmplMethod(String parts, String method) {
    return '• Solution: $parts ($method)';
  }

  @override
  String disTmplTotal(String total) {
    return '• Equivalent total: $total kΩ';
  }

  @override
  String disTmplErr(String err) {
    return '• Deviation: $err%';
  }

  @override
  String disTmplSummaryTitle(String target, String count) {
    return '[Disassembly of ${target}kΩ ($count results)]';
  }

  @override
  String disRowSummary(
    String i,
    String parts,
    String method,
    String total,
    String err,
  ) {
    return '#$i | $parts ($method) | total=${total}kΩ | err=$err%';
  }

  @override
  String get mDisTitle => 'Disassemble';

  @override
  String get mDisSubtitle =>
      'Odd value not in stock? Split into series/parallel SMD parts';

  @override
  String get mDisCard1 => '① Target and precision';

  @override
  String get mDisCard2 => '② All recipes (by error)';

  @override
  String get mDisE6 => 'E6 bulk';

  @override
  String get mDisE24 => 'E24 precision';

  @override
  String mDisErrLine(String method, String err) {
    return '$method · error $err%';
  }

  @override
  String get mKTitle => 'K Ratio Design';

  @override
  String get mKSubtitle =>
      'Given R1÷R2 ratio, find standard resistor pairs (ADC sensing / EN threshold)';

  @override
  String get mKCard1 => '① Target ratio k = R1 ÷ R2';

  @override
  String get mKCard2 => '② Resistor pairs (R1 upper / R2 lower)';

  @override
  String get mKLabel => 'Divider ratio k = R1 ÷ R2';

  @override
  String get mKCalcBtn => 'Find pairs';

  @override
  String get mKCopyAllBtn => 'Copy all pairs';

  @override
  String get mKNoMatch => 'No match; widen tolerance';

  @override
  String mKTruncated(String max) {
    return 'Over $max matches; showing top $max (tighten tolerance to reduce)';
  }

  @override
  String mKTopLabel(String k) {
    return 'Input · target k=$k';
  }

  @override
  String mKTapLabel(String k) {
    return 'Tap k=$k';
  }

  @override
  String get mKFormula => 'k = R1 / R2  →  Vsense = Vin × 1/(1 + k)';

  @override
  String mKPairLine(String r1, String r2) {
    return 'R1 = $r1 kΩ   R2 = $r2 kΩ';
  }

  @override
  String mKPairSub(String k, String err) {
    return 'Actual k = $k · error $err%';
  }

  @override
  String mKCopiedAll(String count) {
    return '✓ Copied $count pairs';
  }

  @override
  String mKTmplTitle(String k, String count) {
    return '[k=$k resistor pairs ($count)]';
  }

  @override
  String mKRowSummary(String i, String r1, String r2, String k, String err) {
    return '#$i | R1=${r1}k | R2=${r2}k | k=$k | err=$err%';
  }

  @override
  String mKErrLine(String err) {
    return 'Error $err%';
  }

  @override
  String get mHelpTitle => 'Help';

  @override
  String get mHelpSubtitle => 'No design is too hard';

  @override
  String get mHelpCard1 => 'Three steps';

  @override
  String get mHelpCard2 => 'Reading error colors';

  @override
  String get mHelpStep1Title => 'Divider';

  @override
  String get mHelpStep1 =>
      'Enter Vout and VFB (from datasheet), tap Calculate to get an RT / RB SMD recipe.';

  @override
  String get mHelpStep2Title => 'Disassemble';

  @override
  String get mHelpStep2 =>
      'When the target value is unavailable, split it into E6/E24 series/parallel parts.';

  @override
  String get mHelpStep3Title => 'K Ratio';

  @override
  String get mHelpStep3 =>
      'For ADC sensing or EN UVLO, just give the R1÷R2 ratio.';

  @override
  String get mHelpLegend1 =>
      'Emerald = zero error / excellent, copy straight to schematic';

  @override
  String get mHelpLegend2 =>
      'Orange to red = over-voltage (usable as IR-drop margin)';

  @override
  String get mHelpLegend3 =>
      'Blue to deep blue = under-voltage (lowest priority)';

  @override
  String get mHelpFooter =>
      'Runs locally · No data upload · All resistances in kΩ';

  @override
  String get kSc1Title => 'MCU / ADC divider sensing';

  @override
  String get kSc1Short => 'ADC sensing';

  @override
  String get kSc1Formula =>
      'V_ADC = VIN / (1 + k)   [attenuation 1 + k = VIN / V_ADC, k = R1 / R2]';

  @override
  String get kSc1Top => 'Measured VIN';

  @override
  String get kSc1Tap => 'ADC input';

  @override
  String get kSc1Bottom => 'AGND';

  @override
  String get kSc1Circuit => 'V_ADC = VIN × R2/(R1+R2)';

  @override
  String kSc1Derive(String vadc, String util) {
    return 'At VIN=12V → V_ADC = ${vadc}V ($util% of 3.3V range)';
  }

  @override
  String get kSc2Title => 'Regulator EN / under-voltage lockout (UVLO)';

  @override
  String get kSc2Short => 'EN / UVLO';

  @override
  String get kSc2Formula =>
      'VIN(start) = VEN(th) × (1 + k)   [bus start threshold = VEN(th) × (1 + R1 / R2)]';

  @override
  String get kSc2Top => 'Bus supply VIN';

  @override
  String get kSc2Tap => 'Chip enable EN';

  @override
  String get kSc2Bottom => 'GND';

  @override
  String get kSc2Circuit => 'VEN = VIN × R2/(R1+R2)';

  @override
  String kSc2Derive(String vin) {
    return 'With VEN(th)=1.2V → bus start threshold VIN(start) = ${vin}V';
  }

  @override
  String get kP12to33 => '12V to 3.3V';

  @override
  String get kP12to33D => 'Automotive / 12V bus';

  @override
  String get kP24to33 => '24V to 3.3V';

  @override
  String get kP24to33D => 'Industrial / PLC bus';

  @override
  String get kP5to33 => '5V to 3.3V';

  @override
  String get kP5to33D => 'USB 5V sensing';

  @override
  String get kP48to33 => '48V to 3.3V';

  @override
  String get kP48to33D => 'PoE / telecom supply';

  @override
  String get kP36to33 => '36V to 3.3V';

  @override
  String get kP36to33D => 'E-bike / PV';

  @override
  String get kP100to33 => '100V to 3.3V';

  @override
  String get kP100to33D => 'PV inverter / battery pack';

  @override
  String get kP74to33 => '7.4V 2S Li-ion to 3.3V';

  @override
  String get kP74to33D => 'Drone / RC model';

  @override
  String get kP12to25 => '12V to 2.5V';

  @override
  String get kP12to25D => '12-bit, VREF=2.5V';

  @override
  String get kP24to25 => '24V to 2.5V';

  @override
  String get kP24to25D => 'PLC analog front end';

  @override
  String get kP5to25 => '5V to 2.5V';

  @override
  String get kP5to25D => 'Classic half divider';

  @override
  String get kP12to2048 => '12V to 2.048V';

  @override
  String get kP12to2048D => 'ADS1115 front end';

  @override
  String get kP24to2048 => '24V to 2.048V';

  @override
  String get kP24to2048D => 'Instrumentation amp stage';

  @override
  String get kP42to18 => '4.2V Li-ion to 1.8V';

  @override
  String get kP42to18D => 'Wearable, micro-power';

  @override
  String get kP12to18 => '12V to 1.8V';

  @override
  String get kP12to18D => '1.8V ADC sensing 12V';

  @override
  String get kP37to18 => '3.7V Li-ion to 1.8V';

  @override
  String get kP37to18D => 'TWS battery gauge';

  @override
  String get kP15to30 => '15V to 3.0V';

  @override
  String get kP15to30D => 'Automotive light strip';

  @override
  String get kPEn12 => 'Start 12V (EN=1.2V)';

  @override
  String get kPEn12D => 'Prevent 12V under-V backfeed';

  @override
  String get kPEn9 => 'Start 9V (EN=1.2V)';

  @override
  String get kPEn9D => '9V min operating voltage';

  @override
  String get kPEn45 => 'Start 4.5V (EN=1.2V)';

  @override
  String get kPEn45D => '5V supply under-V protection';

  @override
  String get kPEn18 => 'Start 18V (EN=1.2V)';

  @override
  String get kPEn18D => '24V system UVLO';

  @override
  String get kPEn105 => 'Start 10.5V (1.25V)';

  @override
  String get kPEn105D => 'Lead-acid / 12V deep-discharge guard';

  @override
  String get kPEn6 => 'Start 6V (EN=0.8V)';

  @override
  String get kPEn6D => '0.8V low-V enable';

  @override
  String get kPEn24 => 'Start 24V (EN=1.2V)';

  @override
  String get kPEn24D => 'Industrial 24V bus lockout';

  @override
  String get kParamCardTitle => 'Divider ratio (k = R1 / R2)';

  @override
  String get kInputLabel => 'Target ratio k = R1 / R2';

  @override
  String get kInputHint => 'e.g. 4.5 or 2.636';

  @override
  String get kRefreshTip => 'Recalculate with current input';

  @override
  String get kPrecLabel => 'Allowed tolerance (%)';

  @override
  String get kPrecQuick => 'Quick tolerance';

  @override
  String get kAdvancedTitle => 'Advanced solver';

  @override
  String get kAdvancedSub => 'Series/parallel, preferred parts, value limits';

  @override
  String get kAdvCardTitle => 'Advanced constraints';

  @override
  String get kUserValuesLabel => 'Preferred parts (kΩ)';

  @override
  String get kUserValuesHint => 'e.g. 4.7, 10, 22, 47';

  @override
  String get kForbiddenLabel => 'Forbidden values (kΩ)';

  @override
  String get kForbiddenHint => 'e.g. 0, 1000';

  @override
  String get kR1BoundsLabel => 'R1 range (kΩ)';

  @override
  String get kR2BoundsLabel => 'R2 range (kΩ)';

  @override
  String get kUseE24 => 'E24 series';

  @override
  String get kUseE96 => 'E96 series';

  @override
  String get kUseE6 => 'E6 bulk';

  @override
  String get kR1Series => 'R1 series';

  @override
  String get kR1Parallel => 'R1 parallel';

  @override
  String get kR2Series => 'R2 series';

  @override
  String get kR2Parallel => 'R2 parallel';

  @override
  String get kMaxParts => 'Max parts';

  @override
  String get kParts1 => '1 (simplest)';

  @override
  String get kParts2 => 'Up to 2';

  @override
  String get kParts3 => 'Up to 3';

  @override
  String kSelectedTitle(String index) {
    return 'Selected assembly #$index';
  }

  @override
  String kErrBadge(String err) {
    return 'Error $err%';
  }

  @override
  String kAssemblyLine(String r1, String r2, String k) {
    return 'Assembly: R1 = $r1, R2 = $r2  →  actual k = $k';
  }

  @override
  String kDeriveLine(String note) {
    return 'Scenario: $note';
  }

  @override
  String kResultCount(String count) {
    return '$count K results (click a row to refresh circuit and recipe above)';
  }

  @override
  String get kCopyAllBtn => 'Copy all';

  @override
  String get kNoMatch => 'No match; adjust target k or widen tolerance';

  @override
  String get kHeadersAdv =>
      '#|R1 (assembly)|R2 (assembly)|Actual k|Error (%)|Parts';

  @override
  String get kHeadersBasic => '#|R1 (kΩ)|R2 (kΩ)|Actual k|Target|Error (%)';

  @override
  String get kErrInvalid => 'Enter a valid target k (> 0)';

  @override
  String get kErrPrec => 'Tolerance must be between 0 and 100';

  @override
  String get kErrBounds => 'Invalid R1/R2 range; use \"min,max\" with both > 0';

  @override
  String get kErrNoSeries =>
      'Enable at least one of E24 / E96 / E6 (or provide preferred parts)';

  @override
  String get kErrNoUser => 'Provide preferred parts or enable E24 / E96';

  @override
  String kErrCalc(String error) {
    return 'Calculation error: $error';
  }

  @override
  String get kNoCopy => 'Nothing to copy';

  @override
  String get kCopiedCurrent => '✓ Assembly plan and derivation copied';

  @override
  String kCopiedAll(String count) {
    return '✓ Exported $count solutions';
  }

  @override
  String kTmplTitle(String scenario) {
    return '[K Ratio assembly - $scenario]';
  }

  @override
  String kTmplScenario(String title) {
    return '• Scenario: $title';
  }

  @override
  String kTmplFormula(String formula) {
    return '• Relation: $formula';
  }

  @override
  String kTmplTarget(String k) {
    return '• Target k: $k';
  }

  @override
  String kTmplTargetApprox(String k, String approx) {
    return '• Target k: $k (nearest tier: $approx)';
  }

  @override
  String kTmplAssembly(String r1, String r2) {
    return '• Assembly: R1 = $r1, R2 = $r2';
  }

  @override
  String kTmplAssemblyBasic(String r1, String r2) {
    return '• Assembly: R1 = $r1 kΩ (single E24), R2 = $r2 kΩ (single E24)';
  }

  @override
  String kTmplActual(String k, String err) {
    return '• Actual k: $k (error: $err%)';
  }

  @override
  String kTmplDerive(String note) {
    return '• Scenario: $note';
  }

  @override
  String kTmplParts(String n) {
    return '• Part count: $n';
  }

  @override
  String kRowAdv(String i, String r1, String r2, String k, String err) {
    return '#$i | R1=$r1 | R2=$r2 | k=$k | err=$err%';
  }

  @override
  String kRowBasic(String i, String r1, String r2, String k, String err) {
    return '#$i | R1=${r1}k | R2=${r2}k | k=$k | err=$err%';
  }

  @override
  String kImplSingle(String value) {
    return '$value (single)';
  }

  @override
  String kImplCombo(String value, String parts, String method) {
    return '$value ($parts $method)';
  }

  @override
  String get kSeriesDefault => 'Default (R2=E24)';

  @override
  String get kSeriesDefaultHint => 'Cross-platform baseline; R1 computed';

  @override
  String get kSeriesE24 => 'All E24';

  @override
  String get kSeriesE24Hint => 'R1/R2 both 1% precision';

  @override
  String get kSeriesE12 => 'All E12';

  @override
  String get kSeriesE12Hint => 'Regular stock only';

  @override
  String get kSeriesE6 => 'E6 bulk only';

  @override
  String get kSeriesE6Hint => '5% bulk · lowest cost';

  @override
  String get kDiagTopDefault => 'Input IN';

  @override
  String get kDiagTapDefault => 'Divider tap';

  @override
  String get helpCh1 => 'DCDC Divider Calculation';

  @override
  String get helpCh1Para =>
      'Given Vout and VFB, solve RT (upper) and RB (lower) resistor pairs, ranked by priority.';

  @override
  String get helpCh1Item1 => 'Three RB modes';

  @override
  String get helpCh1Item1Body =>
      'Common: 5 common RB values covering most designs; Extended: wider RB array; Inventory: pick from stock parts.';

  @override
  String get helpCh1Item2 => 'Inventory';

  @override
  String get helpCh1Item2Body =>
      'Matches real stock; 6 verified solutions such as 100||82 / 27+27, ready for production with on-hand parts.';

  @override
  String get helpCh2 => 'Deliberate design (not bugs)';

  @override
  String get helpCh2Item1 => '① Error preference';

  @override
  String get helpCh2Item1Body =>
      'Exact > slight over-voltage > higher over-voltage > under-voltage. Traces have IR drop: design for 5.05V to get 5V at the load, so positive error is allowed up to +tolerance while negative error is limited to -1%.';

  @override
  String get helpCh2Item2 => '② Single RT + single RB ranked first';

  @override
  String get helpCh2Item2Body =>
      'Fewest parts; no schematic or PCB change; simplest BOM.';

  @override
  String get helpCh2Item3 => '③ Parallel strongly preferred';

  @override
  String get helpCh2Item3Body =>
      'The RT footprint has a parallel cap slot; swap the cap for a resistor to optimize without a board change, so parallel ranks above series.';

  @override
  String get helpCh2Item4 =>
      '④ E6 divider excludes 1.5 (disassembly includes it)';

  @override
  String get helpCh2Item4Body =>
      'Deliberate: divider and disassembly use different value sets; nothing is missing.';

  @override
  String get helpCh3 => 'Disassembly / K Ratio';

  @override
  String get helpCh3Item1 => 'Disassembly';

  @override
  String get helpCh3Item1Body =>
      'Given a target value, list every single / series / parallel implementation. Cost-first view prefers E6 bulk parts (reverse cost-down merged here).';

  @override
  String get helpCh3Item2 => 'K Ratio';

  @override
  String get helpCh3Item2Body =>
      'Ratio k = R1/R2 (R1 upper / R2 lower). Given a target k, find matching resistor pairs. Basic mode expands k into multiple tiers with standard E24 R2; enable advanced mode for custom parts or constraints.';

  @override
  String get helpCh4 => 'Data sources';

  @override
  String get helpCh4Item1 => 'Algorithm source of truth';

  @override
  String get helpCh4Item1Body => 'Mini-program calc.js.';

  @override
  String get helpCh4Item2 => 'Consistency';

  @override
  String get helpCh4Item2Body =>
      'Web / mini-program / Flutter / Python cross-checked with zero differences.';

  @override
  String get helpCh4Item3 => 'Units';

  @override
  String get helpCh4Item3Body => 'All resistances in kΩ.';

  @override
  String get helpCh5 =>
      'Quick reference and test sequences (web tables, printable)';

  @override
  String get helpCh5Item1 => 'Golden solution table';

  @override
  String get helpCh5Item1Body =>
      'Covers 17 VFB references × 17 output voltages (172 scenarios, 344 gold/silver/bronze solutions). See docs/黄金解速查表.html with multi-dimensional filtering and A4 printing.';

  @override
  String get helpCh5Item2 => 'Derived RT test sequence';

  @override
  String get helpCh5Item2Body =>
      'Covers 17 VFB × 22 Vout × 4 RB bands (971 unique RT values). See docs/DCDC衍生RT测试序列.html; 100% coverage within the disassemblable domain.';

  @override
  String get helpCh5Item3 => 'Print-friendly design';

  @override
  String get helpCh5Item3Body =>
      'Built-in @media print rules hide controls, repeat table headers across pages and prevent row splits.';

  @override
  String get resultEmpty => 'No results';

  @override
  String get logicErrNonNegFinite => 'Must be a non-negative finite number';

  @override
  String get logicErrPosFinite => 'Must be a positive finite number';

  @override
  String get logicErrNoSeries => 'Enable at least one series (E6/E12/E24)';

  @override
  String logicErrUnknownSeries(String list) {
    return 'Unknown series: $list';
  }

  @override
  String get logicErrParts => 'Must be 1/2/3';

  @override
  String get inventoryZeroErr => '0 error';
}
