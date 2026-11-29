/// DCDC 电阻设计器 · 桌面端「使用说明」页
/// 深色精密仪器风：CardBox 分节 + 琥珀竖条标题，单列滚动阅读。
library;

import 'package:flutter/material.dart';

import '../theme.dart';

class HelpPage extends StatelessWidget {
  const HelpPage({super.key});

  @override
  Widget build(BuildContext context) {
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
                    title: 'DCDC 分压计算',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _formula('Vout = VFB × (1 + RT / RB)'),
                        const SizedBox(height: 14),
                        _para(
                          '给定输出电压 Vout 与反馈电压 VFB，反推 RT（上拉）与 RB（下拉）'
                          '的阻值组合，并按优先级给出用料建议。',
                        ),
                        const SizedBox(height: 10),
                        _item(
                          'RB 三模式',
                          '常用：5 个常用 RB 值，覆盖绝大多数设计；'
                          '扩展：扩展 RB 取值数组，放宽范围；'
                          '库存库：按现有物料选型。',
                        ),
                        _item(
                          '库存库',
                          '命中真实库存方案，已验证 100||82 / 27+27 等 6 个方案，'
                          '适合按手上现有物料直接投产。',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── 章节 2 ──
                  CardBox(
                    title: '刻意设计（勿误解为 bug）',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _item(
                          '① 误差偏好',
                          '完全准确 > 轻微过压 > 较高过压 > 欠压。原因：走线存在压降 IR drop，'
                          '需要 5V 时设计为 5.05V，到负载端正好 5V；因此正误差允许到 +容差，'
                          '负误差只放到 -1%。',
                        ),
                        _item(
                          '② 一颗 RT + 一颗 RB 排最前',
                          '用料最少，原理图 / PCB 都不用改，BOM 也最方便。',
                        ),
                        _item(
                          '③ 并联强优先',
                          'RT 位预留并联电容位，把电容换成电阻即可不改板优化，'
                          '因此并联方案优先级高于需要改板的串联。',
                        ),
                        _item(
                          '④ E6 分压不含 1.5（拆解含）',
                          '这是刻意区分：分压与拆解使用不同档位口径，不是遗漏。',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── 章节 3 ──
                  CardBox(
                    title: '元器件拆解 / K 比例',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _item(
                          '元器件拆解',
                          '给定目标阻值，列出单颗 / 串联 / 并联的全部实现方案。'
                          '支持成本优先视角（优先 E6 大宗料，逆向降本已合并于此）。',
                        ),
                        _item(
                          'K 比例',
                          '比例 k = R1/R2（R1 上偏置 / R2 下偏置）。'
                          '给定目标 k，反推满足该比例的电阻对。'
                          '基础模式会把 k 自动扩展为多档位、R2 取标准 E24 阻值；'
                          '需要自定义物料/约束时再开启高级模式。',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── 章节 4 ──
                  CardBox(
                    title: '数据来源',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _item('算法真源', '小程序 calc.js。'),
                        _item('一致性', 'Web / 小程序 / Flutter / Python 四端对拍 0 差异。'),
                        _item('单位约定', '电阻统一使用 kΩ。'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── 章节 5 ──
                  CardBox(
                    title: '速查手册与测试序列（网页表格与打印）',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _item(
                          '黄金解速查表',
                          '覆盖 17 芯片基准 × 17 输出电压（共 172 场景 344 组金银铜奖牌解），'
                          '见 docs/黄金解速查表.html，支持多维筛选、查询与 A4 打印。',
                        ),
                        _item(
                          '衍生 RT 测试序列',
                          '覆盖 17 芯片基准 × 22 输出电压 × 4 档 RB（共 971 项唯一 RT），'
                          '见 docs/DCDC衍生RT测试序列.html，可拆解域内覆盖率 100%。',
                        ),
                        _item(
                          '打印友好设计',
                          '自带 @media print 打印专属优化，自动隐藏操作控件，跨页自动重复表头，防单行断裂。',
                        ),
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
        Text('DCDC 电阻设计器',
            style: const TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w800,
                color: DcdcTheme.text,
                letterSpacing: 0.5)),
        const SizedBox(height: 8),
        Text('让天下没有难做的设计',
            style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: DcdcTheme.accent,
                letterSpacing: 1)),
        const SizedBox(height: 6),
        Text('工程师随身工具 · 桌面版',
            style: const TextStyle(fontSize: 13, color: DcdcTheme.muted)),
      ],
    );
  }
}
