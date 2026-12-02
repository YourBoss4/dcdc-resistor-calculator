/// 非空便捷访问：`context.l10n`。
/// 生成的 `S.of(context)` 返回可空（Flutter 3.47 模板），页面代码统一用此扩展。
import 'package:flutter/widgets.dart';

import 'app_localizations.dart';
export 'app_localizations.dart';

extension L10nX on BuildContext {
  S get l10n => S.of(this)!;
}
