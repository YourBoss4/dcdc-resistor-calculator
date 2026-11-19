/// 帮助 Tab — DCDC / 拆解 / 关于
import 'package:flutter/material.dart';
import '../theme.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      children: [
        _HelpCard(
          title: '快速开始',
          sections: [
            ('DCDC 分压计算', '输入 Vout / VFB / 容差，点击计算查看候选 RT/RB；点选结果可在电路图中高亮当前 RT/RB。'),
            ('元器件拆解', '输入已知电阻值与允许误差，启用 E6/E12/E24/E96 + 自定义系列，反推单颗 / 串联 / 并联最佳方案，按误差升序排列。'),
          ],
        ),
        _HelpCard(
          title: '关于',
          sections: [
            ('本工具', 'DCDC 反馈分压电阻计算器，移植自 V4_mobile 网页版 + 小程序版的核心算法（已对齐全部修复：E6 始终参与、容差=0 严格、组合循环正数防御、custom 仅收正数、空选 E6 兜底）。'),
            ('主题色', '紫蓝 #6366F1 → #8B5CF6 渐变，仪器仪表专业感。电路图为白底深色走线，与网页 V4 SVG 一致。'),
          ],
        ),
      ],
    );
  }
}

class _HelpCard extends StatelessWidget {
  final String title;
  final List<(String, String)> sections;
  const _HelpCard({required this.title, required this.sections});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: DcdcTheme.card,
        borderRadius: BorderRadius.circular(DcdcTheme.radius),
        boxShadow: DcdcTheme.shadow,
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                color: DcdcTheme.accent,
                fontWeight: FontWeight.w700,
                fontSize: 15,
              )),
          const SizedBox(height: 12),
          for (final (label, body) in sections) ...[
            Text(label,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                )),
            const SizedBox(height: 4),
            Text(body,
                style: const TextStyle(
                  fontSize: 13,
                  color: DcdcTheme.muted,
                  height: 1.5,
                )),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}