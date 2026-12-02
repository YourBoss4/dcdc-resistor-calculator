/// DCDC 电阻设计器 · 桌面端「使用说明」页
/// 深色精密仪器风：CardBox 分节 + 琥珀竖条标题，单列滚动阅读。
library;

import 'package:flutter/material.dart';

import '../l10n/l10n_x.dart';
import '../theme.dart';

class HelpPage extends StatelessWidget {
  const HelpPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    return Scaffold(
      backgroundColor: DcdcTheme.canvas,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(28, 28, 28, 48),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Header(),
                  const SizedBox(height: 20),

                  // ── 章节 1 ──
                  CardBox(
                    title: s.helpCh1,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _formula('Vout = VFB × (1 + RT / RB)'),
                        const SizedBox(height: 14),
                        _para(s.helpCh1Para),
                        const SizedBox(height: 10),
                        _item(s.helpCh1Item1, s.helpCh1Item1Body),
                        _item(s.helpCh1Item2, s.helpCh1Item2Body),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── 章节 2 ──
                  CardBox(
                    title: s.helpCh2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _item(s.helpCh2Item1, s.helpCh2Item1Body),
                        _item(s.helpCh2Item2, s.helpCh2Item2Body),
                        _item(s.helpCh2Item3, s.helpCh2Item3Body),
                        _item(s.helpCh2Item4, s.helpCh2Item4Body),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── 章节 3 ──
                  CardBox(
                    title: s.helpCh3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _item(s.helpCh3Item1, s.helpCh3Item1Body),
                        _item(s.helpCh3Item2, s.helpCh3Item2Body),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── 章节 4 ──
                  CardBox(
                    title: s.helpCh4,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _item(s.helpCh4Item1, s.helpCh4Item1Body),
                        _item(s.helpCh4Item2, s.helpCh4Item2Body),
                        _item(s.helpCh4Item3, s.helpCh4Item3Body),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── 章节 5 ──
                  CardBox(
                    title: s.helpCh5,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _item(s.helpCh5Item1, s.helpCh5Item1Body),
                        _item(s.helpCh5Item2, s.helpCh5Item2Body),
                        _item(s.helpCh5Item3, s.helpCh5Item3Body),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// 普通说明段落。
  static Widget _para(String text) => Text(
        text,
        style: const TextStyle(
            fontSize: 13, color: DcdcTheme.text, height: 1.6),
      );

  /// 带琥珀竖条标题 + 说明的条目。
  static Widget _item(String label, String body) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 3,
              height: 16,
              margin: const EdgeInsets.only(top: 2),
              decoration: BoxDecoration(
                color: DcdcTheme.accent,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: DcdcTheme.text,
                          height: 1.4)),
                  const SizedBox(height: 4),
                  Text(body,
                      style: const TextStyle(
                          fontSize: 12.5, color: DcdcTheme.muted, height: 1.55)),
                ],
              ),
            ),
          ],
        ),
      );

  /// 公式展示块：等宽琥珀读数。
  static Widget _formula(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: DcdcTheme.surface,
          borderRadius: BorderRadius.circular(DcdcTheme.radiusSm),
          border: Border.all(color: DcdcTheme.border),
        ),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: DcdcTheme.accent,
            letterSpacing: 0.5,
          ),
        ),
      );
}

/// 顶部 Header：大标题 + slogan + 副标题。
class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.l10n.appTitle,
            style: const TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w800,
                color: DcdcTheme.text,
                letterSpacing: 0.5)),
        const SizedBox(height: 8),
        Text(context.l10n.appNameOneLine,
            style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: DcdcTheme.accent,
                letterSpacing: 1)),
        const SizedBox(height: 6),
        Text(context.l10n.appTagline,
            style: const TextStyle(fontSize: 13, color: DcdcTheme.muted)),
      ],
    );
  }
}
