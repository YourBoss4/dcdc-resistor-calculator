/// 底部胶囊 Tab Bar（参考 V4 风格，三个 Tab，DCDC/拆解/帮助）
import 'package:flutter/material.dart';
import '../theme.dart';

class BottomPillTabBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  const BottomPillTabBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final items = [
      _TabItem(
        icon: Icons.bolt_outlined,
        activeIcon: Icons.bolt,
        label: 'DCDC',
      ),
      _TabItem(
        icon: Icons.grid_view_outlined,
        activeIcon: Icons.grid_view,
        label: '拆解',
      ),
      _TabItem(
        icon: Icons.help_outline,
        activeIcon: Icons.help,
        label: '帮助',
      ),
    ];

    // 关键: 必须用 SizedBox(height:72) 强制固定高度!
    // 不能用 Container(decoration, padding) 包裹, 因为 Container 默认 alignment: center,
    // 会让 Align 在 unbounded height 下撑满父约束, 导致 bottomNavigationBar 吃掉整个 Scaffold.
    return SizedBox(
      height: 72,
      child: Material(
        color: DcdcTheme.bg,
        child: SafeArea(
          top: false,
          child: Center(
            child: Container(
              decoration: BoxDecoration(
                color: DcdcTheme.card,
                borderRadius: BorderRadius.circular(28),
                boxShadow: DcdcTheme.shadow,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(items.length, (i) {
                  final active = i == currentIndex;
                  return _TabButton(
                    item: items[i],
                    active: active,
                    onTap: () => onTap(i),
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TabItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  _TabItem({required this.icon, required this.activeIcon, required this.label});
}

class _TabButton extends StatelessWidget {
  final _TabItem item;
  final bool active;
  final VoidCallback onTap;
  const _TabButton({required this.item, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          decoration: BoxDecoration(
            color: active ? DcdcTheme.accent : Colors.transparent,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                active ? item.activeIcon : item.icon,
                size: 18,
                // 选中态: accent 紫底 → 白字; 未选中: 灰字
                color: active ? Colors.white : DcdcTheme.muted,
              ),
              if (active) ...[
                const SizedBox(width: 6),
                Text(
                  item.label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}