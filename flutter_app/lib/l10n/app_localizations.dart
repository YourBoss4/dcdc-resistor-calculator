import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of S
/// returned by `S.of(context)`.
///
/// Applications need to include `S.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: S.localizationsDelegates,
///   supportedLocales: S.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the S.supportedLocales
/// property.
abstract class S {
  S(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static S? of(BuildContext context) {
    return Localizations.of<S>(context, S);
  }

  static const LocalizationsDelegate<S> delegate = _SDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('zh'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In zh, this message translates to:
  /// **'DCDC 电阻设计器'**
  String get appTitle;

  /// No description provided for @appName.
  ///
  /// In zh, this message translates to:
  /// **'让天下没有\n难做的设计'**
  String get appName;

  /// No description provided for @appNameOneLine.
  ///
  /// In zh, this message translates to:
  /// **'让天下没有难做的设计'**
  String get appNameOneLine;

  /// No description provided for @appTagline.
  ///
  /// In zh, this message translates to:
  /// **'工程师随身工具 · 桌面版'**
  String get appTagline;

  /// No description provided for @appLocalOnly.
  ///
  /// In zh, this message translates to:
  /// **'纯本地运行 · 不上传数据'**
  String get appLocalOnly;

  /// No description provided for @navDcdc.
  ///
  /// In zh, this message translates to:
  /// **'DCDC 分压'**
  String get navDcdc;

  /// No description provided for @navDisassemble.
  ///
  /// In zh, this message translates to:
  /// **'元器件拆解'**
  String get navDisassemble;

  /// No description provided for @navKRatio.
  ///
  /// In zh, this message translates to:
  /// **'K 比例设计'**
  String get navKRatio;

  /// No description provided for @navHelp.
  ///
  /// In zh, this message translates to:
  /// **'使用说明'**
  String get navHelp;

  /// No description provided for @langLabel.
  ///
  /// In zh, this message translates to:
  /// **'语言'**
  String get langLabel;

  /// No description provided for @langAuto.
  ///
  /// In zh, this message translates to:
  /// **'跟随系统'**
  String get langAuto;

  /// No description provided for @langZh.
  ///
  /// In zh, this message translates to:
  /// **'简体中文'**
  String get langZh;

  /// No description provided for @langEn.
  ///
  /// In zh, this message translates to:
  /// **'English'**
  String get langEn;

  /// No description provided for @mNavDcdc.
  ///
  /// In zh, this message translates to:
  /// **'分压'**
  String get mNavDcdc;

  /// No description provided for @mNavDisassemble.
  ///
  /// In zh, this message translates to:
  /// **'拆解'**
  String get mNavDisassemble;

  /// No description provided for @mNavKRatio.
  ///
  /// In zh, this message translates to:
  /// **'K比例'**
  String get mNavKRatio;

  /// No description provided for @mNavHelp.
  ///
  /// In zh, this message translates to:
  /// **'说明'**
  String get mNavHelp;

  /// No description provided for @dcdcPurpose.
  ///
  /// In zh, this message translates to:
  /// **'输入 Vout 与 VFB，自动求解 RT/RB 分压组合'**
  String get dcdcPurpose;

  /// No description provided for @dcdcVoutLabel.
  ///
  /// In zh, this message translates to:
  /// **'目标输出电压 Vout (V)'**
  String get dcdcVoutLabel;

  /// No description provided for @dcdcVfbLabel.
  ///
  /// In zh, this message translates to:
  /// **'芯片反馈基准 VFB (V)'**
  String get dcdcVfbLabel;

  /// No description provided for @dcdcTolLabel.
  ///
  /// In zh, this message translates to:
  /// **'容差 (%)'**
  String get dcdcTolLabel;

  /// No description provided for @dcdcTolLabelMobile.
  ///
  /// In zh, this message translates to:
  /// **'允许误差容差 (%)'**
  String get dcdcTolLabelMobile;

  /// No description provided for @dcdcCalcBtn.
  ///
  /// In zh, this message translates to:
  /// **'开始计算'**
  String get dcdcCalcBtn;

  /// No description provided for @dcdcCopyRecipeBtn.
  ///
  /// In zh, this message translates to:
  /// **'复制方案配方'**
  String get dcdcCopyRecipeBtn;

  /// No description provided for @dcdcCopyCurrentBtn.
  ///
  /// In zh, this message translates to:
  /// **'复制当前'**
  String get dcdcCopyCurrentBtn;

  /// No description provided for @dcdcCopyAllBtn.
  ///
  /// In zh, this message translates to:
  /// **'复制全部'**
  String get dcdcCopyAllBtn;

  /// No description provided for @dcdcExportAllBtn.
  ///
  /// In zh, this message translates to:
  /// **'导出全部结果'**
  String get dcdcExportAllBtn;

  /// No description provided for @dcdcResultCount.
  ///
  /// In zh, this message translates to:
  /// **'计算结果 {count} 组'**
  String dcdcResultCount(String count);

  /// No description provided for @dcdcNoMatch.
  ///
  /// In zh, this message translates to:
  /// **'暂无匹配方案'**
  String get dcdcNoMatch;

  /// No description provided for @dcdcSelectedTitle.
  ///
  /// In zh, this message translates to:
  /// **'当前选中方案 #{index}'**
  String dcdcSelectedTitle(String index);

  /// No description provided for @dcdcColParts.
  ///
  /// In zh, this message translates to:
  /// **'用料'**
  String get dcdcColParts;

  /// No description provided for @dcdcErrInvalid.
  ///
  /// In zh, this message translates to:
  /// **'请输入有效的电压数值（Vout 与 VFB 均需大于 0）'**
  String get dcdcErrInvalid;

  /// No description provided for @dcdcErrInvalidMobile.
  ///
  /// In zh, this message translates to:
  /// **'请填写有效的输出电压与基准电压（均需大于 0）'**
  String get dcdcErrInvalidMobile;

  /// No description provided for @dcdcErrBuck.
  ///
  /// In zh, this message translates to:
  /// **'降压特性要求：输出电压 Vout ({vout}V) 必须大于芯片基准 VFB ({vfb}V)'**
  String dcdcErrBuck(String vout, String vfb);

  /// No description provided for @dcdcErrBuckMobile.
  ///
  /// In zh, this message translates to:
  /// **'输出电压必须大于芯片基准 VFB（降压电路特性）'**
  String get dcdcErrBuckMobile;

  /// No description provided for @dcdcErrTol.
  ///
  /// In zh, this message translates to:
  /// **'容差必须为非负数字'**
  String get dcdcErrTol;

  /// No description provided for @dcdcErrTolMobile.
  ///
  /// In zh, this message translates to:
  /// **'容差需为不小于 0 的数字'**
  String get dcdcErrTolMobile;

  /// No description provided for @dcdcErrEmpty.
  ///
  /// In zh, this message translates to:
  /// **'当前容差(±{tol}%)下未搜寻到合适组合，可尝试放宽容差或取消指定RB'**
  String dcdcErrEmpty(String tol);

  /// No description provided for @dcdcErrEmptyMobile.
  ///
  /// In zh, this message translates to:
  /// **'当前条件下未找到合适组合，可放宽容差或切换 RB 档位'**
  String get dcdcErrEmptyMobile;

  /// No description provided for @dcdcErrTruncated.
  ///
  /// In zh, this message translates to:
  /// **'匹配方案超过 {max} 组，仅展示排序最前的 {max} 组（收紧容差可减少结果）'**
  String dcdcErrTruncated(String max);

  /// No description provided for @dcdcErrCalc.
  ///
  /// In zh, this message translates to:
  /// **'计算出错：{error}'**
  String dcdcErrCalc(String error);

  /// No description provided for @dcdcNoCopy.
  ///
  /// In zh, this message translates to:
  /// **'暂无方案可复制'**
  String get dcdcNoCopy;

  /// No description provided for @dcdcNoExport.
  ///
  /// In zh, this message translates to:
  /// **'暂无结果可导出'**
  String get dcdcNoExport;

  /// No description provided for @dcdcCopiedCurrent.
  ///
  /// In zh, this message translates to:
  /// **'✓ 已复制当前方案配方，可直接粘贴进原理图或BOM'**
  String get dcdcCopiedCurrent;

  /// No description provided for @dcdcCopiedCurrentMobile.
  ///
  /// In zh, this message translates to:
  /// **'✓ 已复制当前方案配方'**
  String get dcdcCopiedCurrentMobile;

  /// No description provided for @dcdcCopiedAll.
  ///
  /// In zh, this message translates to:
  /// **'✓ 已复制全部 {count} 组结果至剪贴板'**
  String dcdcCopiedAll(String count);

  /// No description provided for @dcdcCopiedAllMobile.
  ///
  /// In zh, this message translates to:
  /// **'✓ 已复制全部 {count} 组结果'**
  String dcdcCopiedAllMobile(String count);

  /// No description provided for @dcdcPresetCommon.
  ///
  /// In zh, this message translates to:
  /// **'3.3V (常用)'**
  String get dcdcPresetCommon;

  /// No description provided for @dcdcPresetUsb.
  ///
  /// In zh, this message translates to:
  /// **'5.0V (USB)'**
  String get dcdcPresetUsb;

  /// No description provided for @dcdcPresetLowPower.
  ///
  /// In zh, this message translates to:
  /// **'1.8V (低功耗)'**
  String get dcdcPresetLowPower;

  /// No description provided for @dcdcPresetCore.
  ///
  /// In zh, this message translates to:
  /// **'1.2V (内核)'**
  String get dcdcPresetCore;

  /// No description provided for @dcdcPresetMps.
  ///
  /// In zh, this message translates to:
  /// **'0.6V (主流MPS/TI)'**
  String get dcdcPresetMps;

  /// No description provided for @dcdcPresetClassic.
  ///
  /// In zh, this message translates to:
  /// **'0.8V (经典通用)'**
  String get dcdcPresetClassic;

  /// No description provided for @dcdcPresetMp1584.
  ///
  /// In zh, this message translates to:
  /// **'0.808V (MP1584)'**
  String get dcdcPresetMp1584;

  /// No description provided for @dcdcPresetLm2596.
  ///
  /// In zh, this message translates to:
  /// **'1.23V (LM2596)'**
  String get dcdcPresetLm2596;

  /// No description provided for @dcdcTmplRecipeTitle.
  ///
  /// In zh, this message translates to:
  /// **'【DCDC 分压电阻配方】'**
  String get dcdcTmplRecipeTitle;

  /// No description provided for @dcdcTmplTarget.
  ///
  /// In zh, this message translates to:
  /// **'• 目标电压: {vout} V (芯片基准 VFB: {vfb} V)'**
  String dcdcTmplTarget(String vout, String vfb);

  /// No description provided for @dcdcTmplK.
  ///
  /// In zh, this message translates to:
  /// **'• 分压比 K (RT/RB): 目标 {target} | 实际 {actual}'**
  String dcdcTmplK(String target, String actual);

  /// No description provided for @dcdcTmplRt.
  ///
  /// In zh, this message translates to:
  /// **'• 上偏置 RT: {rt} kΩ  [{method}: {parts} kΩ]'**
  String dcdcTmplRt(String rt, String method, String parts);

  /// No description provided for @dcdcTmplRb.
  ///
  /// In zh, this message translates to:
  /// **'• 下偏置 RB: {rb} kΩ  [单颗标准料]'**
  String dcdcTmplRb(String rb);

  /// No description provided for @dcdcTmplVout.
  ///
  /// In zh, this message translates to:
  /// **'• 实际输出: {vout} V'**
  String dcdcTmplVout(String vout);

  /// No description provided for @dcdcTmplErr.
  ///
  /// In zh, this message translates to:
  /// **'• 输出误差: {err}% ({mv} mV)'**
  String dcdcTmplErr(String err, String mv);

  /// No description provided for @dcdcTmplIdiv.
  ///
  /// In zh, this message translates to:
  /// **'• 分压回路电流: {idiv}'**
  String dcdcTmplIdiv(String idiv);

  /// No description provided for @dcdcTmplSummaryTitle.
  ///
  /// In zh, this message translates to:
  /// **'【DCDC 分压计算结果汇总】'**
  String get dcdcTmplSummaryTitle;

  /// No description provided for @dcdcTmplSummaryInput.
  ///
  /// In zh, this message translates to:
  /// **'输入目标: Vout={vout}V, VFB={vfb}V, 容差={tol}%'**
  String dcdcTmplSummaryInput(String vout, String vfb, String tol);

  /// No description provided for @dcdcTmplSummaryTotal.
  ///
  /// In zh, this message translates to:
  /// **'方案总计: {count} 组'**
  String dcdcTmplSummaryTotal(String count);

  /// No description provided for @dcdcRowSummary.
  ///
  /// In zh, this message translates to:
  /// **'#{i} | Vout={vout}V | RT={rt}k ({parts}) | RB={rb}k | 误差={err}% | 电流={idiv} | {method}'**
  String dcdcRowSummary(
    String i,
    String vout,
    String rt,
    String parts,
    String rb,
    String err,
    String idiv,
    String method,
  );

  /// No description provided for @dcdcRowSummaryMobile.
  ///
  /// In zh, this message translates to:
  /// **'#{i} | Vout={vout}V | RT={rt}k ({parts}) | RB={rb}k | 误差={err}% | {method}'**
  String dcdcRowSummaryMobile(
    String i,
    String vout,
    String rt,
    String parts,
    String rb,
    String err,
    String method,
  );

  /// No description provided for @dcdcTmplDash.
  ///
  /// In zh, this message translates to:
  /// **'--------------------------------------------------------'**
  String get dcdcTmplDash;

  /// No description provided for @methodParallel.
  ///
  /// In zh, this message translates to:
  /// **'并联'**
  String get methodParallel;

  /// No description provided for @methodSeries.
  ///
  /// In zh, this message translates to:
  /// **'串联'**
  String get methodSeries;

  /// No description provided for @methodSingle.
  ///
  /// In zh, this message translates to:
  /// **'单颗'**
  String get methodSingle;

  /// No description provided for @methodSingleLong.
  ///
  /// In zh, this message translates to:
  /// **'单个电阻'**
  String get methodSingleLong;

  /// No description provided for @methodTriple.
  ///
  /// In zh, this message translates to:
  /// **'三并'**
  String get methodTriple;

  /// No description provided for @dcdcKDeriveTitle.
  ///
  /// In zh, this message translates to:
  /// **'工程推导：目标比例 K = {k}'**
  String dcdcKDeriveTitle(String k);

  /// No description provided for @dcdcKDeriveFixed.
  ///
  /// In zh, this message translates to:
  /// **'已固定常见 RB = {rb} kΩ  →  目标 RT = {rt} kΩ\n正在标准系列/用户序列中求解 RT 的【单颗 / 并联 / 串联】构成'**
  String dcdcKDeriveFixed(String rb, String rt);

  /// No description provided for @dcdcKDeriveHint.
  ///
  /// In zh, this message translates to:
  /// **'公式：Vout = VFB × (1 + K)。建议点选上方常用 RB（如 10k/22k），即可聚焦为单目标 RT 构成求解'**
  String get dcdcKDeriveHint;

  /// No description provided for @dcdcHeaders.
  ///
  /// In zh, this message translates to:
  /// **'#|RT (kΩ)|RB (kΩ)|实际Vout (V)|误差 (mV)|误差 (%)|回路电流|方式|用料'**
  String get dcdcHeaders;

  /// No description provided for @mDcdcTitle.
  ///
  /// In zh, this message translates to:
  /// **'分压电阻计算'**
  String get mDcdcTitle;

  /// No description provided for @mDcdcSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'输入目标电压，自动求解 RT / RB 贴片配方'**
  String get mDcdcSubtitle;

  /// No description provided for @mDcdcCard1.
  ///
  /// In zh, this message translates to:
  /// **'① 目标电压（芯片手册可查 VFB）'**
  String get mDcdcCard1;

  /// No description provided for @mDcdcCard2.
  ///
  /// In zh, this message translates to:
  /// **'② 下偏置 RB 档位（现成阻值，可选）'**
  String get mDcdcCard2;

  /// No description provided for @mDcdcCard3.
  ///
  /// In zh, this message translates to:
  /// **'③ 贴装指导（当前选中方案）'**
  String get mDcdcCard3;

  /// No description provided for @mDcdcCard4.
  ///
  /// In zh, this message translates to:
  /// **'④ 全部方案（点选切换上方指导）'**
  String get mDcdcCard4;

  /// No description provided for @mDcdcAuto.
  ///
  /// In zh, this message translates to:
  /// **'自动推荐'**
  String get mDcdcAuto;

  /// No description provided for @mDcdcTapNode.
  ///
  /// In zh, this message translates to:
  /// **'{vfb}V 采样节点'**
  String mDcdcTapNode(String vfb);

  /// No description provided for @mDcdcComposition.
  ///
  /// In zh, this message translates to:
  /// **'RT 由 {parts} {method}实现'**
  String mDcdcComposition(String parts, String method);

  /// No description provided for @mDcdcRtLine.
  ///
  /// In zh, this message translates to:
  /// **'RT 贴 {rt} kΩ（{combo}）'**
  String mDcdcRtLine(String rt, String combo);

  /// No description provided for @mDcdcRbLine.
  ///
  /// In zh, this message translates to:
  /// **'RB 贴 {rb} kΩ  →  实际输出 {vout} V'**
  String mDcdcRbLine(String rb, String vout);

  /// No description provided for @mDcdcErrLine.
  ///
  /// In zh, this message translates to:
  /// **'误差 {err}% · 分压比 K={k}'**
  String mDcdcErrLine(String err, String k);

  /// No description provided for @mDcdcTileTitle.
  ///
  /// In zh, this message translates to:
  /// **'#{i}  RT {rt}k / RB {rb}k'**
  String mDcdcTileTitle(String i, String rt, String rb);

  /// No description provided for @mDcdcTileSub.
  ///
  /// In zh, this message translates to:
  /// **'{parts}  {method} · {vout}V'**
  String mDcdcTileSub(String parts, String method, String vout);

  /// No description provided for @mDcdcFormula.
  ///
  /// In zh, this message translates to:
  /// **'Vout = VFB × (1 + RT/RB)'**
  String get mDcdcFormula;

  /// No description provided for @tunerAll.
  ///
  /// In zh, this message translates to:
  /// **'全部推荐'**
  String get tunerAll;

  /// No description provided for @tunerAllDesc.
  ///
  /// In zh, this message translates to:
  /// **'全系列自动搜寻最优解'**
  String get tunerAllDesc;

  /// No description provided for @tunerBandPrefix.
  ///
  /// In zh, this message translates to:
  /// **'BAND · {code}  ·  K<1 低压优选'**
  String tunerBandPrefix(String code);

  /// No description provided for @tunerGear1.
  ///
  /// In zh, this message translates to:
  /// **'低压大动态·抗噪佳'**
  String get tunerGear1;

  /// No description provided for @tunerGear2.
  ///
  /// In zh, this message translates to:
  /// **'经典通用·最常用料'**
  String get tunerGear2;

  /// No description provided for @tunerGear3.
  ///
  /// In zh, this message translates to:
  /// **'工业标准阻值'**
  String get tunerGear3;

  /// No description provided for @tunerGear4.
  ///
  /// In zh, this message translates to:
  /// **'低静态电流·省电'**
  String get tunerGear4;

  /// No description provided for @tunerGear5.
  ///
  /// In zh, this message translates to:
  /// **'小Vout/K<1·高阻省电'**
  String get tunerGear5;

  /// No description provided for @tunerGear6.
  ///
  /// In zh, this message translates to:
  /// **'1%精密标准料'**
  String get tunerGear6;

  /// No description provided for @tunerGear7.
  ///
  /// In zh, this message translates to:
  /// **'微功耗·超低漏电'**
  String get tunerGear7;

  /// No description provided for @cirTapNode.
  ///
  /// In zh, this message translates to:
  /// **'采样节点'**
  String get cirTapNode;

  /// No description provided for @cirRtImpl.
  ///
  /// In zh, this message translates to:
  /// **'RT 实现: {method}'**
  String cirRtImpl(String method);

  /// No description provided for @cirParallelShort.
  ///
  /// In zh, this message translates to:
  /// **'并'**
  String get cirParallelShort;

  /// No description provided for @cirSeriesSuffix.
  ///
  /// In zh, this message translates to:
  /// **'{label} (串)'**
  String cirSeriesSuffix(String label);

  /// No description provided for @disPurpose.
  ///
  /// In zh, this message translates to:
  /// **'手头没有非标阻值？自动拆解为最少颗数、最通用的标准电阻串并联方案'**
  String get disPurpose;

  /// No description provided for @disCardTitle.
  ///
  /// In zh, this message translates to:
  /// **'拆解目标'**
  String get disCardTitle;

  /// No description provided for @disTargetLabel.
  ///
  /// In zh, this message translates to:
  /// **'目标阻值 (kΩ)'**
  String get disTargetLabel;

  /// No description provided for @disTargetHint.
  ///
  /// In zh, this message translates to:
  /// **'例：33 或 29.4'**
  String get disTargetHint;

  /// No description provided for @disPrecLabel.
  ///
  /// In zh, this message translates to:
  /// **'允许精度 (%)'**
  String get disPrecLabel;

  /// No description provided for @disPrecHint.
  ///
  /// In zh, this message translates to:
  /// **'允许偏离目标阻值的百分比，例 1 表示 ±1%'**
  String get disPrecHint;

  /// No description provided for @disCustomLabel.
  ///
  /// In zh, this message translates to:
  /// **'补充私有阻值 (kΩ, 可选)'**
  String get disCustomLabel;

  /// No description provided for @disCustomHint.
  ///
  /// In zh, this message translates to:
  /// **'例：33, 47, 68'**
  String get disCustomHint;

  /// No description provided for @disCalcBtn.
  ///
  /// In zh, this message translates to:
  /// **'开始拆解'**
  String get disCalcBtn;

  /// No description provided for @disSeriesTitle.
  ///
  /// In zh, this message translates to:
  /// **'允许阻值系列'**
  String get disSeriesTitle;

  /// No description provided for @disSeriesE6.
  ///
  /// In zh, this message translates to:
  /// **'E6 (超通用大宗料)'**
  String get disSeriesE6;

  /// No description provided for @disSeriesE12.
  ///
  /// In zh, this message translates to:
  /// **'E12 (常规料)'**
  String get disSeriesE12;

  /// No description provided for @disSeriesE24.
  ///
  /// In zh, this message translates to:
  /// **'E24 (标准精密料)'**
  String get disSeriesE24;

  /// No description provided for @disSeriesE96.
  ///
  /// In zh, this message translates to:
  /// **'E96 (1% 高精料)'**
  String get disSeriesE96;

  /// No description provided for @disSortTitle.
  ///
  /// In zh, this message translates to:
  /// **'排序视角'**
  String get disSortTitle;

  /// No description provided for @disSortError.
  ///
  /// In zh, this message translates to:
  /// **'误差优先（最逼近目标阻值）'**
  String get disSortError;

  /// No description provided for @disSortCost.
  ///
  /// In zh, this message translates to:
  /// **'成本优先（E6 大宗料优先 · 降本）'**
  String get disSortCost;

  /// No description provided for @disResultCount.
  ///
  /// In zh, this message translates to:
  /// **'拆解结果 {count} 组 (点击任意行可在上方查看等效电路)'**
  String disResultCount(String count);

  /// No description provided for @disNoMatch.
  ///
  /// In zh, this message translates to:
  /// **'暂无匹配拆解组合，可放宽精度或勾选更多系列'**
  String get disNoMatch;

  /// No description provided for @disNoMatchMobile.
  ///
  /// In zh, this message translates to:
  /// **'暂无匹配组合，可勾选更多系列或放宽容差'**
  String get disNoMatchMobile;

  /// No description provided for @disNoResult.
  ///
  /// In zh, this message translates to:
  /// **'暂无拆解组合'**
  String get disNoResult;

  /// No description provided for @disHeaders.
  ///
  /// In zh, this message translates to:
  /// **'#|推荐用料|等效总阻值(kΩ)|连接方式|误差(%)'**
  String get disHeaders;

  /// No description provided for @disTargetCol.
  ///
  /// In zh, this message translates to:
  /// **'目标阻值'**
  String get disTargetCol;

  /// No description provided for @disEqMethod.
  ///
  /// In zh, this message translates to:
  /// **'等效连接: {method}'**
  String disEqMethod(String method);

  /// No description provided for @disErrLabel.
  ///
  /// In zh, this message translates to:
  /// **'误差: {err}%'**
  String disErrLabel(String err);

  /// No description provided for @disCopyBtn.
  ///
  /// In zh, this message translates to:
  /// **'复制拆解配方'**
  String get disCopyBtn;

  /// No description provided for @disCopyAllBtn.
  ///
  /// In zh, this message translates to:
  /// **'复制全部配方'**
  String get disCopyAllBtn;

  /// No description provided for @disErrInvalid.
  ///
  /// In zh, this message translates to:
  /// **'请输入有效的目标阻值（> 0，单位 kΩ）'**
  String get disErrInvalid;

  /// No description provided for @disErrPrec.
  ///
  /// In zh, this message translates to:
  /// **'精度必须为非负数字（%）'**
  String get disErrPrec;

  /// No description provided for @disErrTruncated.
  ///
  /// In zh, this message translates to:
  /// **'匹配配方超过 {max} 组，仅展示排序最前的 {max} 组（收紧精度可减少结果）'**
  String disErrTruncated(String max);

  /// No description provided for @disErrTruncatedMobile.
  ///
  /// In zh, this message translates to:
  /// **'匹配配方超过 {max} 组，仅展示误差最小的前 {max} 组'**
  String disErrTruncatedMobile(String max);

  /// No description provided for @disErrCalc.
  ///
  /// In zh, this message translates to:
  /// **'拆解失败：{error}'**
  String disErrCalc(String error);

  /// No description provided for @disCopiedCurrent.
  ///
  /// In zh, this message translates to:
  /// **'✓ 已复制当前拆解配方到剪贴板'**
  String get disCopiedCurrent;

  /// No description provided for @disCopiedAll.
  ///
  /// In zh, this message translates to:
  /// **'✓ 已复制全部 {count} 组拆解方案至剪贴板'**
  String disCopiedAll(String count);

  /// No description provided for @disCopiedAllMobile.
  ///
  /// In zh, this message translates to:
  /// **'✓ 已复制全部 {count} 组拆解配方'**
  String disCopiedAllMobile(String count);

  /// No description provided for @disTmplRecipeTitle.
  ///
  /// In zh, this message translates to:
  /// **'【元器件拆解配方】'**
  String get disTmplRecipeTitle;

  /// No description provided for @disTmplTarget.
  ///
  /// In zh, this message translates to:
  /// **'• 目标阻值: {target} kΩ'**
  String disTmplTarget(String target);

  /// No description provided for @disTmplMethod.
  ///
  /// In zh, this message translates to:
  /// **'• 拆解方案: {parts} ({method})'**
  String disTmplMethod(String parts, String method);

  /// No description provided for @disTmplTotal.
  ///
  /// In zh, this message translates to:
  /// **'• 等效总阻值: {total} kΩ'**
  String disTmplTotal(String total);

  /// No description provided for @disTmplErr.
  ///
  /// In zh, this message translates to:
  /// **'• 偏离误差: {err}%'**
  String disTmplErr(String err);

  /// No description provided for @disTmplSummaryTitle.
  ///
  /// In zh, this message translates to:
  /// **'【目标阻值 {target}kΩ 拆解结果汇总 (共 {count} 组)】'**
  String disTmplSummaryTitle(String target, String count);

  /// No description provided for @disRowSummary.
  ///
  /// In zh, this message translates to:
  /// **'#{i} | {parts} ({method}) | 总计={total}kΩ | 误差={err}%'**
  String disRowSummary(
    String i,
    String parts,
    String method,
    String total,
    String err,
  );

  /// No description provided for @mDisTitle.
  ///
  /// In zh, this message translates to:
  /// **'元器件拆解'**
  String get mDisTitle;

  /// No description provided for @mDisSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'目标阻值买不到单颗？拆成串并联贴片组合'**
  String get mDisSubtitle;

  /// No description provided for @mDisCard1.
  ///
  /// In zh, this message translates to:
  /// **'① 目标阻值与精度'**
  String get mDisCard1;

  /// No description provided for @mDisCard2.
  ///
  /// In zh, this message translates to:
  /// **'② 全部拆解配方（误差升序）'**
  String get mDisCard2;

  /// No description provided for @mDisE6.
  ///
  /// In zh, this message translates to:
  /// **'E6 大宗料'**
  String get mDisE6;

  /// No description provided for @mDisE24.
  ///
  /// In zh, this message translates to:
  /// **'E24 精密料'**
  String get mDisE24;

  /// No description provided for @mDisErrLine.
  ///
  /// In zh, this message translates to:
  /// **'{method} · 误差 {err}%'**
  String mDisErrLine(String method, String err);

  /// No description provided for @mKTitle.
  ///
  /// In zh, this message translates to:
  /// **'K 比例设计'**
  String get mKTitle;

  /// No description provided for @mKSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'给定 R1÷R2 比例，反推标准电阻对（ADC 采集 / EN 门限）'**
  String get mKSubtitle;

  /// No description provided for @mKCard1.
  ///
  /// In zh, this message translates to:
  /// **'① 目标比例 k = R1 ÷ R2'**
  String get mKCard1;

  /// No description provided for @mKCard2.
  ///
  /// In zh, this message translates to:
  /// **'② 可用电阻对（R1 上偏置 / R2 下偏置）'**
  String get mKCard2;

  /// No description provided for @mKLabel.
  ///
  /// In zh, this message translates to:
  /// **'分压比 k = R1 ÷ R2'**
  String get mKLabel;

  /// No description provided for @mKCalcBtn.
  ///
  /// In zh, this message translates to:
  /// **'计算电阻对'**
  String get mKCalcBtn;

  /// No description provided for @mKCopyAllBtn.
  ///
  /// In zh, this message translates to:
  /// **'复制全部电阻对'**
  String get mKCopyAllBtn;

  /// No description provided for @mKNoMatch.
  ///
  /// In zh, this message translates to:
  /// **'暂无匹配，可放宽容差'**
  String get mKNoMatch;

  /// No description provided for @mKTruncated.
  ///
  /// In zh, this message translates to:
  /// **'匹配电阻对超过 {max} 组，仅展示排序最前的 {max} 组（收紧容差可减少结果）'**
  String mKTruncated(String max);

  /// No description provided for @mKTopLabel.
  ///
  /// In zh, this message translates to:
  /// **'输入端 · 目标比例 k={k}'**
  String mKTopLabel(String k);

  /// No description provided for @mKTapLabel.
  ///
  /// In zh, this message translates to:
  /// **'分压抽头 k={k}'**
  String mKTapLabel(String k);

  /// No description provided for @mKFormula.
  ///
  /// In zh, this message translates to:
  /// **'k = R1 / R2  →  V采样 = Vin × 1/(1 + k)'**
  String get mKFormula;

  /// No description provided for @mKPairLine.
  ///
  /// In zh, this message translates to:
  /// **'R1 = {r1} kΩ   R2 = {r2} kΩ'**
  String mKPairLine(String r1, String r2);

  /// No description provided for @mKPairSub.
  ///
  /// In zh, this message translates to:
  /// **'实际比例 {k} · 误差 {err}%'**
  String mKPairSub(String k, String err);

  /// No description provided for @mKCopiedAll.
  ///
  /// In zh, this message translates to:
  /// **'✓ 已复制全部 {count} 组电阻对'**
  String mKCopiedAll(String count);

  /// No description provided for @mKTmplTitle.
  ///
  /// In zh, this message translates to:
  /// **'【目标比例 k={k} 电阻对汇总 (共 {count} 组)】'**
  String mKTmplTitle(String k, String count);

  /// No description provided for @mKRowSummary.
  ///
  /// In zh, this message translates to:
  /// **'#{i} | R1={r1}k | R2={r2}k | k={k} | 误差={err}%'**
  String mKRowSummary(String i, String r1, String r2, String k, String err);

  /// No description provided for @mKErrLine.
  ///
  /// In zh, this message translates to:
  /// **'误差 {err}%'**
  String mKErrLine(String err);

  /// No description provided for @mHelpTitle.
  ///
  /// In zh, this message translates to:
  /// **'使用说明'**
  String get mHelpTitle;

  /// No description provided for @mHelpSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'让天下没有难做的设计'**
  String get mHelpSubtitle;

  /// No description provided for @mHelpCard1.
  ///
  /// In zh, this message translates to:
  /// **'三步上手'**
  String get mHelpCard1;

  /// No description provided for @mHelpCard2.
  ///
  /// In zh, this message translates to:
  /// **'误差颜色怎么看'**
  String get mHelpCard2;

  /// No description provided for @mHelpStep1Title.
  ///
  /// In zh, this message translates to:
  /// **'分压'**
  String get mHelpStep1Title;

  /// No description provided for @mHelpStep1.
  ///
  /// In zh, this message translates to:
  /// **'填 Vout 与 VFB（查芯片手册），点开始计算，得到 RT / RB 贴片配方。'**
  String get mHelpStep1;

  /// No description provided for @mHelpStep2Title.
  ///
  /// In zh, this message translates to:
  /// **'拆解'**
  String get mHelpStep2Title;

  /// No description provided for @mHelpStep2.
  ///
  /// In zh, this message translates to:
  /// **'目标阻值买不到单颗时，把它拆成 E6/E24 的串并联组合。'**
  String get mHelpStep2;

  /// No description provided for @mHelpStep3Title.
  ///
  /// In zh, this message translates to:
  /// **'K 比例'**
  String get mHelpStep3Title;

  /// No description provided for @mHelpStep3.
  ///
  /// In zh, this message translates to:
  /// **'ADC 采样、芯片 EN 欠压锁定等场景只需给定 R1÷R2 比例。'**
  String get mHelpStep3;

  /// No description provided for @mHelpLegend1.
  ///
  /// In zh, this message translates to:
  /// **'翡翠绿 = 零误差 / 极优，可直接抄进原理图'**
  String get mHelpLegend1;

  /// No description provided for @mHelpLegend2.
  ///
  /// In zh, this message translates to:
  /// **'暖橙到红 = 超压，输出偏高（可作 IR 压降裕量）'**
  String get mHelpLegend2;

  /// No description provided for @mHelpLegend3.
  ///
  /// In zh, this message translates to:
  /// **'冷蓝到深蓝 = 欠压，输出偏低（优先级最低）'**
  String get mHelpLegend3;

  /// No description provided for @mHelpFooter.
  ///
  /// In zh, this message translates to:
  /// **'纯本地运行 · 不上传数据 · 电阻单位统一为 kΩ'**
  String get mHelpFooter;

  /// No description provided for @kSc1Title.
  ///
  /// In zh, this message translates to:
  /// **'MCU / ADC 采集分压采样'**
  String get kSc1Title;

  /// No description provided for @kSc1Short.
  ///
  /// In zh, this message translates to:
  /// **'ADC 采样'**
  String get kSc1Short;

  /// No description provided for @kSc1Formula.
  ///
  /// In zh, this message translates to:
  /// **'V_ADC = VIN / (1 + k)   [衰减比 1 + k = VIN / V_ADC, k = R1 / R2]'**
  String get kSc1Formula;

  /// No description provided for @kSc1Top.
  ///
  /// In zh, this message translates to:
  /// **'待测高压 VIN'**
  String get kSc1Top;

  /// No description provided for @kSc1Tap.
  ///
  /// In zh, this message translates to:
  /// **'ADC 采样脚'**
  String get kSc1Tap;

  /// No description provided for @kSc1Bottom.
  ///
  /// In zh, this message translates to:
  /// **'AGND'**
  String get kSc1Bottom;

  /// No description provided for @kSc1Circuit.
  ///
  /// In zh, this message translates to:
  /// **'V_ADC = VIN × R2/(R1+R2)'**
  String get kSc1Circuit;

  /// No description provided for @kSc1Derive.
  ///
  /// In zh, this message translates to:
  /// **'若待测高压 VIN=12V → 采集脚电压 V_ADC = {vadc}V (3.3V量程利用率 {util}%)'**
  String kSc1Derive(String vadc, String util);

  /// No description provided for @kSc2Title.
  ///
  /// In zh, this message translates to:
  /// **'电源芯片 EN 启振 / 欠压锁定 (UVLO)'**
  String get kSc2Title;

  /// No description provided for @kSc2Short.
  ///
  /// In zh, this message translates to:
  /// **'芯片 EN / UVLO'**
  String get kSc2Short;

  /// No description provided for @kSc2Formula.
  ///
  /// In zh, this message translates to:
  /// **'VIN(start) = VEN(th) × (1 + k)   [母线启动门限 = VEN(th) × (1 + R1 / R2)]'**
  String get kSc2Formula;

  /// No description provided for @kSc2Top.
  ///
  /// In zh, this message translates to:
  /// **'母线电源 VIN'**
  String get kSc2Top;

  /// No description provided for @kSc2Tap.
  ///
  /// In zh, this message translates to:
  /// **'芯片使能 EN'**
  String get kSc2Tap;

  /// No description provided for @kSc2Bottom.
  ///
  /// In zh, this message translates to:
  /// **'GND'**
  String get kSc2Bottom;

  /// No description provided for @kSc2Circuit.
  ///
  /// In zh, this message translates to:
  /// **'VEN = VIN × R2/(R1+R2)'**
  String get kSc2Circuit;

  /// No description provided for @kSc2Derive.
  ///
  /// In zh, this message translates to:
  /// **'若芯片 EN 内部阈值 VEN(th)=1.2V → 母线启振启动门限 VIN(start) = {vin}V'**
  String kSc2Derive(String vin);

  /// No description provided for @kP12to33.
  ///
  /// In zh, this message translates to:
  /// **'12V 采入 3.3V'**
  String get kP12to33;

  /// No description provided for @kP12to33D.
  ///
  /// In zh, this message translates to:
  /// **'车载/12V母线'**
  String get kP12to33D;

  /// No description provided for @kP24to33.
  ///
  /// In zh, this message translates to:
  /// **'24V 采入 3.3V'**
  String get kP24to33;

  /// No description provided for @kP24to33D.
  ///
  /// In zh, this message translates to:
  /// **'工控/PLC总线'**
  String get kP24to33D;

  /// No description provided for @kP5to33.
  ///
  /// In zh, this message translates to:
  /// **'5V 采入 3.3V'**
  String get kP5to33;

  /// No description provided for @kP5to33D.
  ///
  /// In zh, this message translates to:
  /// **'USB 5V 测压'**
  String get kP5to33D;

  /// No description provided for @kP48to33.
  ///
  /// In zh, this message translates to:
  /// **'48V 采入 3.3V'**
  String get kP48to33;

  /// No description provided for @kP48to33D.
  ///
  /// In zh, this message translates to:
  /// **'PoE/通信电源'**
  String get kP48to33D;

  /// No description provided for @kP36to33.
  ///
  /// In zh, this message translates to:
  /// **'36V 采入 3.3V'**
  String get kP36to33;

  /// No description provided for @kP36to33D.
  ///
  /// In zh, this message translates to:
  /// **'电动两轮/光伏'**
  String get kP36to33D;

  /// No description provided for @kP100to33.
  ///
  /// In zh, this message translates to:
  /// **'100V 采入 3.3V'**
  String get kP100to33;

  /// No description provided for @kP100to33D.
  ///
  /// In zh, this message translates to:
  /// **'光伏逆变/电池组'**
  String get kP100to33D;

  /// No description provided for @kP74to33.
  ///
  /// In zh, this message translates to:
  /// **'7.4V双锂 采 3.3V'**
  String get kP74to33;

  /// No description provided for @kP74to33D.
  ///
  /// In zh, this message translates to:
  /// **'无人机/航模'**
  String get kP74to33D;

  /// No description provided for @kP12to25.
  ///
  /// In zh, this message translates to:
  /// **'12V 采入 2.5V'**
  String get kP12to25;

  /// No description provided for @kP12to25D.
  ///
  /// In zh, this message translates to:
  /// **'12bit VREF=2.5V'**
  String get kP12to25D;

  /// No description provided for @kP24to25.
  ///
  /// In zh, this message translates to:
  /// **'24V 采入 2.5V'**
  String get kP24to25;

  /// No description provided for @kP24to25D.
  ///
  /// In zh, this message translates to:
  /// **'PLC 模拟前端'**
  String get kP24to25D;

  /// No description provided for @kP5to25.
  ///
  /// In zh, this message translates to:
  /// **'5V 采入 2.5V'**
  String get kP5to25;

  /// No description provided for @kP5to25D.
  ///
  /// In zh, this message translates to:
  /// **'半分压经典'**
  String get kP5to25D;

  /// No description provided for @kP12to2048.
  ///
  /// In zh, this message translates to:
  /// **'12V 采入 2.048V'**
  String get kP12to2048;

  /// No description provided for @kP12to2048D.
  ///
  /// In zh, this message translates to:
  /// **'ADS1115 前端'**
  String get kP12to2048D;

  /// No description provided for @kP24to2048.
  ///
  /// In zh, this message translates to:
  /// **'24V 采入 2.048V'**
  String get kP24to2048;

  /// No description provided for @kP24to2048D.
  ///
  /// In zh, this message translates to:
  /// **'仪表放大前级'**
  String get kP24to2048D;

  /// No description provided for @kP42to18.
  ///
  /// In zh, this message translates to:
  /// **'4.2V锂电采入1.8V'**
  String get kP42to18;

  /// No description provided for @kP42to18D.
  ///
  /// In zh, this message translates to:
  /// **'可穿戴微功耗'**
  String get kP42to18D;

  /// No description provided for @kP12to18.
  ///
  /// In zh, this message translates to:
  /// **'12V 采入 1.8V'**
  String get kP12to18;

  /// No description provided for @kP12to18D.
  ///
  /// In zh, this message translates to:
  /// **'1.8V ADC 采 12V'**
  String get kP12to18D;

  /// No description provided for @kP37to18.
  ///
  /// In zh, this message translates to:
  /// **'3.7V单锂 采 1.8V'**
  String get kP37to18;

  /// No description provided for @kP37to18D.
  ///
  /// In zh, this message translates to:
  /// **'TWS 耳机电量计'**
  String get kP37to18D;

  /// No description provided for @kP15to30.
  ///
  /// In zh, this message translates to:
  /// **'15V 采入 3.0V'**
  String get kP15to30;

  /// No description provided for @kP15to30D.
  ///
  /// In zh, this message translates to:
  /// **'车载装饰灯条'**
  String get kP15to30D;

  /// No description provided for @kPEn12.
  ///
  /// In zh, this message translates to:
  /// **'12V启 (EN=1.2V)'**
  String get kPEn12;

  /// No description provided for @kPEn12D.
  ///
  /// In zh, this message translates to:
  /// **'防 12V 欠压倒灌'**
  String get kPEn12D;

  /// No description provided for @kPEn9.
  ///
  /// In zh, this message translates to:
  /// **'9V启 (EN=1.2V)'**
  String get kPEn9;

  /// No description provided for @kPEn9D.
  ///
  /// In zh, this message translates to:
  /// **'9V 最低工作电压'**
  String get kPEn9D;

  /// No description provided for @kPEn45.
  ///
  /// In zh, this message translates to:
  /// **'4.5V启 (EN=1.2V)'**
  String get kPEn45;

  /// No description provided for @kPEn45D.
  ///
  /// In zh, this message translates to:
  /// **'5V 电源欠压保护'**
  String get kPEn45D;

  /// No description provided for @kPEn18.
  ///
  /// In zh, this message translates to:
  /// **'18V启 (EN=1.2V)'**
  String get kPEn18;

  /// No description provided for @kPEn18D.
  ///
  /// In zh, this message translates to:
  /// **'24V 系统欠压锁定'**
  String get kPEn18D;

  /// No description provided for @kPEn105.
  ///
  /// In zh, this message translates to:
  /// **'10.5V启 (1.25V)'**
  String get kPEn105;

  /// No description provided for @kPEn105D.
  ///
  /// In zh, this message translates to:
  /// **'铅酸/12V防亏电'**
  String get kPEn105D;

  /// No description provided for @kPEn6.
  ///
  /// In zh, this message translates to:
  /// **'6V启 (EN=0.8V)'**
  String get kPEn6;

  /// No description provided for @kPEn6D.
  ///
  /// In zh, this message translates to:
  /// **'0.8V 低压使能'**
  String get kPEn6D;

  /// No description provided for @kPEn24.
  ///
  /// In zh, this message translates to:
  /// **'24V启 (EN=1.2V)'**
  String get kPEn24;

  /// No description provided for @kPEn24D.
  ///
  /// In zh, this message translates to:
  /// **'工控 24V 母线锁定'**
  String get kPEn24D;

  /// No description provided for @kParamCardTitle.
  ///
  /// In zh, this message translates to:
  /// **'分压比参数 (k = R1 / R2)'**
  String get kParamCardTitle;

  /// No description provided for @kInputLabel.
  ///
  /// In zh, this message translates to:
  /// **'目标比例 k = R1 / R2'**
  String get kInputLabel;

  /// No description provided for @kInputHint.
  ///
  /// In zh, this message translates to:
  /// **'例：4.5 或 2.636'**
  String get kInputHint;

  /// No description provided for @kRefreshTip.
  ///
  /// In zh, this message translates to:
  /// **'按当前输入重新计算'**
  String get kRefreshTip;

  /// No description provided for @kPrecLabel.
  ///
  /// In zh, this message translates to:
  /// **'允许容差 (%)'**
  String get kPrecLabel;

  /// No description provided for @kPrecQuick.
  ///
  /// In zh, this message translates to:
  /// **'容差快捷'**
  String get kPrecQuick;

  /// No description provided for @kAdvancedTitle.
  ///
  /// In zh, this message translates to:
  /// **'高级求解模式'**
  String get kAdvancedTitle;

  /// No description provided for @kAdvancedSub.
  ///
  /// In zh, this message translates to:
  /// **'支持串并联、优先元件与阻值限制'**
  String get kAdvancedSub;

  /// No description provided for @kAdvCardTitle.
  ///
  /// In zh, this message translates to:
  /// **'高级配方约束'**
  String get kAdvCardTitle;

  /// No description provided for @kUserValuesLabel.
  ///
  /// In zh, this message translates to:
  /// **'优先元件库 (kΩ)'**
  String get kUserValuesLabel;

  /// No description provided for @kUserValuesHint.
  ///
  /// In zh, this message translates to:
  /// **'例：4.7, 10, 22, 47'**
  String get kUserValuesHint;

  /// No description provided for @kForbiddenLabel.
  ///
  /// In zh, this message translates to:
  /// **'禁用阻值 (kΩ)'**
  String get kForbiddenLabel;

  /// No description provided for @kForbiddenHint.
  ///
  /// In zh, this message translates to:
  /// **'例：0, 1000'**
  String get kForbiddenHint;

  /// No description provided for @kR1BoundsLabel.
  ///
  /// In zh, this message translates to:
  /// **'R1 范围 (kΩ)'**
  String get kR1BoundsLabel;

  /// No description provided for @kR2BoundsLabel.
  ///
  /// In zh, this message translates to:
  /// **'R2 范围 (kΩ)'**
  String get kR2BoundsLabel;

  /// No description provided for @kUseE24.
  ///
  /// In zh, this message translates to:
  /// **'E24 系列'**
  String get kUseE24;

  /// No description provided for @kUseE96.
  ///
  /// In zh, this message translates to:
  /// **'E96 系列'**
  String get kUseE96;

  /// No description provided for @kUseE6.
  ///
  /// In zh, this message translates to:
  /// **'E6 大宗'**
  String get kUseE6;

  /// No description provided for @kR1Series.
  ///
  /// In zh, this message translates to:
  /// **'R1 串联'**
  String get kR1Series;

  /// No description provided for @kR1Parallel.
  ///
  /// In zh, this message translates to:
  /// **'R1 并联'**
  String get kR1Parallel;

  /// No description provided for @kR2Series.
  ///
  /// In zh, this message translates to:
  /// **'R2 串联'**
  String get kR2Series;

  /// No description provided for @kR2Parallel.
  ///
  /// In zh, this message translates to:
  /// **'R2 并联'**
  String get kR2Parallel;

  /// No description provided for @kMaxParts.
  ///
  /// In zh, this message translates to:
  /// **'最大元件颗数'**
  String get kMaxParts;

  /// No description provided for @kParts1.
  ///
  /// In zh, this message translates to:
  /// **'单颗(最简)'**
  String get kParts1;

  /// No description provided for @kParts2.
  ///
  /// In zh, this message translates to:
  /// **'最多2颗'**
  String get kParts2;

  /// No description provided for @kParts3.
  ///
  /// In zh, this message translates to:
  /// **'最多3颗'**
  String get kParts3;

  /// No description provided for @kSelectedTitle.
  ///
  /// In zh, this message translates to:
  /// **'当前选中贴装方案 #{index}'**
  String kSelectedTitle(String index);

  /// No description provided for @kErrBadge.
  ///
  /// In zh, this message translates to:
  /// **'误差 {err}%'**
  String kErrBadge(String err);

  /// No description provided for @kAssemblyLine.
  ///
  /// In zh, this message translates to:
  /// **'贴装指导：R1 贴 {r1}，R2 贴 {r2}  →  实际分压比 k = {k}'**
  String kAssemblyLine(String r1, String r2, String k);

  /// No description provided for @kDeriveLine.
  ///
  /// In zh, this message translates to:
  /// **'场景推算：{note}'**
  String kDeriveLine(String note);

  /// No description provided for @kResultCount.
  ///
  /// In zh, this message translates to:
  /// **'K 结果 {count} 组 (点击任意行可在上方刷新电路与配方)'**
  String kResultCount(String count);

  /// No description provided for @kCopyAllBtn.
  ///
  /// In zh, this message translates to:
  /// **'复制全部'**
  String get kCopyAllBtn;

  /// No description provided for @kNoMatch.
  ///
  /// In zh, this message translates to:
  /// **'暂无匹配方案，可调整目标 k 或放宽容差'**
  String get kNoMatch;

  /// No description provided for @kHeadersAdv.
  ///
  /// In zh, this message translates to:
  /// **'#|R1 (贴片组合)|R2 (贴片组合)|实际 k|误差 (%)|颗数'**
  String get kHeadersAdv;

  /// No description provided for @kHeadersBasic.
  ///
  /// In zh, this message translates to:
  /// **'#|R1 贴 (kΩ)|R2 贴 (kΩ)|实际 k|目标档位|误差 (%)'**
  String get kHeadersBasic;

  /// No description provided for @kErrInvalid.
  ///
  /// In zh, this message translates to:
  /// **'请输入有效的目标比例 k（需 > 0）'**
  String get kErrInvalid;

  /// No description provided for @kErrPrec.
  ///
  /// In zh, this message translates to:
  /// **'容差必须为 0 ~ 100 之间的数字'**
  String get kErrPrec;

  /// No description provided for @kErrBounds.
  ///
  /// In zh, this message translates to:
  /// **'R1/R2 范围格式非法，应为「最小值,最大值」且均 > 0'**
  String get kErrBounds;

  /// No description provided for @kErrNoSeries.
  ///
  /// In zh, this message translates to:
  /// **'E24 / E96 / E6 至少勾选一项（或提供优先元件）'**
  String get kErrNoSeries;

  /// No description provided for @kErrNoUser.
  ///
  /// In zh, this message translates to:
  /// **'请先提供优先元件或勾选 E24 / E96'**
  String get kErrNoUser;

  /// No description provided for @kErrCalc.
  ///
  /// In zh, this message translates to:
  /// **'计算出错: {error}'**
  String kErrCalc(String error);

  /// No description provided for @kNoCopy.
  ///
  /// In zh, this message translates to:
  /// **'暂无方案可复制'**
  String get kNoCopy;

  /// No description provided for @kCopiedCurrent.
  ///
  /// In zh, this message translates to:
  /// **'✓ 已复制贴片方案与工程推算到剪贴板'**
  String get kCopiedCurrent;

  /// No description provided for @kCopiedAll.
  ///
  /// In zh, this message translates to:
  /// **'✓ 已导出 {count} 组方案至剪贴板'**
  String kCopiedAll(String count);

  /// No description provided for @kTmplTitle.
  ///
  /// In zh, this message translates to:
  /// **'【K 比例分压贴片方案 - {scenario}】'**
  String kTmplTitle(String scenario);

  /// No description provided for @kTmplScenario.
  ///
  /// In zh, this message translates to:
  /// **'• 应用场景: {title}'**
  String kTmplScenario(String title);

  /// No description provided for @kTmplFormula.
  ///
  /// In zh, this message translates to:
  /// **'• 物理关系: {formula}'**
  String kTmplFormula(String formula);

  /// No description provided for @kTmplTarget.
  ///
  /// In zh, this message translates to:
  /// **'• 目标比例 k: {k}'**
  String kTmplTarget(String k);

  /// No description provided for @kTmplTargetApprox.
  ///
  /// In zh, this message translates to:
  /// **'• 目标比例 k: {k} (逼近档位: {approx})'**
  String kTmplTargetApprox(String k, String approx);

  /// No description provided for @kTmplAssembly.
  ///
  /// In zh, this message translates to:
  /// **'• 贴装指导: R1 贴 {r1}，R2 贴 {r2}'**
  String kTmplAssembly(String r1, String r2);

  /// No description provided for @kTmplAssemblyBasic.
  ///
  /// In zh, this message translates to:
  /// **'• 贴装指导: R1 贴 {r1} kΩ (单颗标准E24)，R2 贴 {r2} kΩ (单颗标准E24)'**
  String kTmplAssemblyBasic(String r1, String r2);

  /// No description provided for @kTmplActual.
  ///
  /// In zh, this message translates to:
  /// **'• 实际分压比: k = {k} (误差: {err}%)'**
  String kTmplActual(String k, String err);

  /// No description provided for @kTmplDerive.
  ///
  /// In zh, this message translates to:
  /// **'• 场景推算: {note}'**
  String kTmplDerive(String note);

  /// No description provided for @kTmplParts.
  ///
  /// In zh, this message translates to:
  /// **'• 用料颗数: {n} 颗'**
  String kTmplParts(String n);

  /// No description provided for @kRowAdv.
  ///
  /// In zh, this message translates to:
  /// **'#{i} | R1={r1} | R2={r2} | 实际k={k} | 误差={err}%'**
  String kRowAdv(String i, String r1, String r2, String k, String err);

  /// No description provided for @kRowBasic.
  ///
  /// In zh, this message translates to:
  /// **'#{i} | R1={r1}k | R2={r2}k | 实际k={k} | 误差={err}%'**
  String kRowBasic(String i, String r1, String r2, String k, String err);

  /// No description provided for @kImplSingle.
  ///
  /// In zh, this message translates to:
  /// **'{value} (单颗)'**
  String kImplSingle(String value);

  /// No description provided for @kImplCombo.
  ///
  /// In zh, this message translates to:
  /// **'{value} ({parts} {method})'**
  String kImplCombo(String value, String parts, String method);

  /// No description provided for @kSeriesDefault.
  ///
  /// In zh, this message translates to:
  /// **'默认 (R2=E24)'**
  String get kSeriesDefault;

  /// No description provided for @kSeriesDefaultHint.
  ///
  /// In zh, this message translates to:
  /// **'跨端对拍口径，R1 为计算值'**
  String get kSeriesDefaultHint;

  /// No description provided for @kSeriesE24.
  ///
  /// In zh, this message translates to:
  /// **'全 E24'**
  String get kSeriesE24;

  /// No description provided for @kSeriesE24Hint.
  ///
  /// In zh, this message translates to:
  /// **'R1/R2 都用 1% 精密料'**
  String get kSeriesE24Hint;

  /// No description provided for @kSeriesE12.
  ///
  /// In zh, this message translates to:
  /// **'全 E12'**
  String get kSeriesE12;

  /// No description provided for @kSeriesE12Hint.
  ///
  /// In zh, this message translates to:
  /// **'常规料收紧'**
  String get kSeriesE12Hint;

  /// No description provided for @kSeriesE6.
  ///
  /// In zh, this message translates to:
  /// **'仅 E6 大宗'**
  String get kSeriesE6;

  /// No description provided for @kSeriesE6Hint.
  ///
  /// In zh, this message translates to:
  /// **'5% 大宗料·成本最低'**
  String get kSeriesE6Hint;

  /// No description provided for @kDiagTopDefault.
  ///
  /// In zh, this message translates to:
  /// **'输入端 IN'**
  String get kDiagTopDefault;

  /// No description provided for @kDiagTapDefault.
  ///
  /// In zh, this message translates to:
  /// **'分压抽头'**
  String get kDiagTapDefault;

  /// No description provided for @helpCh1.
  ///
  /// In zh, this message translates to:
  /// **'DCDC 分压计算'**
  String get helpCh1;

  /// No description provided for @helpCh1Para.
  ///
  /// In zh, this message translates to:
  /// **'给定输出电压 Vout 与反馈电压 VFB，反推 RT（上拉）与 RB（下拉）的阻值组合，并按优先级给出用料建议。'**
  String get helpCh1Para;

  /// No description provided for @helpCh1Item1.
  ///
  /// In zh, this message translates to:
  /// **'RB 三模式'**
  String get helpCh1Item1;

  /// No description provided for @helpCh1Item1Body.
  ///
  /// In zh, this message translates to:
  /// **'常用：5 个常用 RB 值，覆盖绝大多数设计；扩展：扩展 RB 取值数组，放宽范围；库存库：按现有物料选型。'**
  String get helpCh1Item1Body;

  /// No description provided for @helpCh1Item2.
  ///
  /// In zh, this message translates to:
  /// **'库存库'**
  String get helpCh1Item2;

  /// No description provided for @helpCh1Item2Body.
  ///
  /// In zh, this message translates to:
  /// **'命中真实库存方案，已验证 100||82 / 27+27 等 6 个方案，适合按手上现有物料直接投产。'**
  String get helpCh1Item2Body;

  /// No description provided for @helpCh2.
  ///
  /// In zh, this message translates to:
  /// **'刻意设计（勿误解为 bug）'**
  String get helpCh2;

  /// No description provided for @helpCh2Item1.
  ///
  /// In zh, this message translates to:
  /// **'① 误差偏好'**
  String get helpCh2Item1;

  /// No description provided for @helpCh2Item1Body.
  ///
  /// In zh, this message translates to:
  /// **'完全准确 > 轻微过压 > 较高过压 > 欠压。原因：走线存在压降 IR drop，需要 5V 时设计为 5.05V，到负载端正好 5V；因此正误差允许到 +容差，负误差只放到 -1%。'**
  String get helpCh2Item1Body;

  /// No description provided for @helpCh2Item2.
  ///
  /// In zh, this message translates to:
  /// **'② 一颗 RT + 一颗 RB 排最前'**
  String get helpCh2Item2;

  /// No description provided for @helpCh2Item2Body.
  ///
  /// In zh, this message translates to:
  /// **'用料最少，原理图 / PCB 都不用改，BOM 也最方便。'**
  String get helpCh2Item2Body;

  /// No description provided for @helpCh2Item3.
  ///
  /// In zh, this message translates to:
  /// **'③ 并联强优先'**
  String get helpCh2Item3;

  /// No description provided for @helpCh2Item3Body.
  ///
  /// In zh, this message translates to:
  /// **'RT 位预留并联电容位，把电容换成电阻即可不改板优化，因此并联方案优先级高于需要改板的串联。'**
  String get helpCh2Item3Body;

  /// No description provided for @helpCh2Item4.
  ///
  /// In zh, this message translates to:
  /// **'④ E6 分压不含 1.5（拆解含）'**
  String get helpCh2Item4;

  /// No description provided for @helpCh2Item4Body.
  ///
  /// In zh, this message translates to:
  /// **'这是刻意区分：分压与拆解使用不同档位口径，不是遗漏。'**
  String get helpCh2Item4Body;

  /// No description provided for @helpCh3.
  ///
  /// In zh, this message translates to:
  /// **'元器件拆解 / K 比例'**
  String get helpCh3;

  /// No description provided for @helpCh3Item1.
  ///
  /// In zh, this message translates to:
  /// **'元器件拆解'**
  String get helpCh3Item1;

  /// No description provided for @helpCh3Item1Body.
  ///
  /// In zh, this message translates to:
  /// **'给定目标阻值，列出单颗 / 串联 / 并联的全部实现方案。支持成本优先视角（优先 E6 大宗料，逆向降本已合并于此）。'**
  String get helpCh3Item1Body;

  /// No description provided for @helpCh3Item2.
  ///
  /// In zh, this message translates to:
  /// **'K 比例'**
  String get helpCh3Item2;

  /// No description provided for @helpCh3Item2Body.
  ///
  /// In zh, this message translates to:
  /// **'比例 k = R1/R2（R1 上偏置 / R2 下偏置）。给定目标 k，反推满足该比例的电阻对。基础模式会把 k 自动扩展为多档位、R2 取标准 E24 阻值；需要自定义物料/约束时再开启高级模式。'**
  String get helpCh3Item2Body;

  /// No description provided for @helpCh4.
  ///
  /// In zh, this message translates to:
  /// **'数据来源'**
  String get helpCh4;

  /// No description provided for @helpCh4Item1.
  ///
  /// In zh, this message translates to:
  /// **'算法真源'**
  String get helpCh4Item1;

  /// No description provided for @helpCh4Item1Body.
  ///
  /// In zh, this message translates to:
  /// **'小程序 calc.js。'**
  String get helpCh4Item1Body;

  /// No description provided for @helpCh4Item2.
  ///
  /// In zh, this message translates to:
  /// **'一致性'**
  String get helpCh4Item2;

  /// No description provided for @helpCh4Item2Body.
  ///
  /// In zh, this message translates to:
  /// **'Web / 小程序 / Flutter / Python 四端对拍 0 差异。'**
  String get helpCh4Item2Body;

  /// No description provided for @helpCh4Item3.
  ///
  /// In zh, this message translates to:
  /// **'单位约定'**
  String get helpCh4Item3;

  /// No description provided for @helpCh4Item3Body.
  ///
  /// In zh, this message translates to:
  /// **'电阻统一使用 kΩ。'**
  String get helpCh4Item3Body;

  /// No description provided for @helpCh5.
  ///
  /// In zh, this message translates to:
  /// **'速查手册与测试序列（网页表格与打印）'**
  String get helpCh5;

  /// No description provided for @helpCh5Item1.
  ///
  /// In zh, this message translates to:
  /// **'黄金解速查表'**
  String get helpCh5Item1;

  /// No description provided for @helpCh5Item1Body.
  ///
  /// In zh, this message translates to:
  /// **'覆盖 17 芯片基准 × 17 输出电压（共 172 场景 344 组金银铜奖牌解），见 docs/黄金解速查表.html，支持多维筛选、查询与 A4 打印。'**
  String get helpCh5Item1Body;

  /// No description provided for @helpCh5Item2.
  ///
  /// In zh, this message translates to:
  /// **'衍生 RT 测试序列'**
  String get helpCh5Item2;

  /// No description provided for @helpCh5Item2Body.
  ///
  /// In zh, this message translates to:
  /// **'覆盖 17 芯片基准 × 22 输出电压 × 4 档 RB（共 971 项唯一 RT），见 docs/DCDC衍生RT测试序列.html，可拆解域内覆盖率 100%。'**
  String get helpCh5Item2Body;

  /// No description provided for @helpCh5Item3.
  ///
  /// In zh, this message translates to:
  /// **'打印友好设计'**
  String get helpCh5Item3;

  /// No description provided for @helpCh5Item3Body.
  ///
  /// In zh, this message translates to:
  /// **'自带 @media print 打印专属优化，自动隐藏操作控件，跨页自动重复表头，防单行断裂。'**
  String get helpCh5Item3Body;

  /// No description provided for @resultEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂无结果'**
  String get resultEmpty;

  /// No description provided for @logicErrNonNegFinite.
  ///
  /// In zh, this message translates to:
  /// **'必须为非负有限数'**
  String get logicErrNonNegFinite;

  /// No description provided for @logicErrPosFinite.
  ///
  /// In zh, this message translates to:
  /// **'必须为正有限数'**
  String get logicErrPosFinite;

  /// No description provided for @logicErrNoSeries.
  ///
  /// In zh, this message translates to:
  /// **'请至少勾选一个系列（E6/E12/E24）'**
  String get logicErrNoSeries;

  /// No description provided for @logicErrUnknownSeries.
  ///
  /// In zh, this message translates to:
  /// **'未知系列: {list}'**
  String logicErrUnknownSeries(String list);

  /// No description provided for @logicErrParts.
  ///
  /// In zh, this message translates to:
  /// **'只能是 1/2/3'**
  String get logicErrParts;

  /// No description provided for @inventoryZeroErr.
  ///
  /// In zh, this message translates to:
  /// **'0误差'**
  String get inventoryZeroErr;
}

class _SDelegate extends LocalizationsDelegate<S> {
  const _SDelegate();

  @override
  Future<S> load(Locale locale) {
    return SynchronousFuture<S>(lookupS(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_SDelegate old) => false;
}

S lookupS(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return SEn();
    case 'zh':
      return SZh();
  }

  throw FlutterError(
    'S.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
