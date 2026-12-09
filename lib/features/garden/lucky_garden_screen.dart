import 'package:flutter/material.dart';
import 'package:money_manager_app/app/app_state.dart';
import 'package:money_manager_app/features/garden/models/lucky_garden_state.dart';
import 'package:money_manager_app/shared/theme/app_colors.dart';
import 'package:money_manager_app/shared/widgets/top_notice.dart';

class LuckyGardenScreen extends StatelessWidget {
  const LuckyGardenScreen({super.key, required this.state});

  final AppState state;

  IconData _stageIcon(int stage) {
    return switch (stage) {
      0 => Icons.grain,
      1 => Icons.spa_outlined,
      2 => Icons.eco_outlined,
      3 => Icons.local_florist_outlined,
      _ => Icons.park_outlined,
    };
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final garden = state.garden;
        final scheme = Theme.of(context).colorScheme;
        final nextXp = garden.nextStageXp;

        return Scaffold(
          appBar: AppBar(title: const Text('Vườn tích xu')),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    Container(
                      width: 88,
                      height: 88,
                      decoration: BoxDecoration(
                        color: scheme.primary.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        _stageIcon(garden.stage),
                        size: 46,
                        color: scheme.primary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      garden.stageTitle,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      nextXp == null
                          ? 'Đã đạt cấp tối đa (${garden.plantXp} XP)'
                          : '${garden.plantXp} / $nextXp XP',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: garden.stageProgress,
                        minHeight: 8,
                        backgroundColor: AppColors.surfaceContainer,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          scheme.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        _StatPill(
                          icon: Icons.monetization_on_outlined,
                          label: '${garden.coins} xu',
                          color: Colors.amber.shade800,
                        ),
                        _StatPill(
                          icon: Icons.water_drop_outlined,
                          label: '${garden.waterDrops} giọt nước',
                          color: scheme.primary,
                        ),
                        _StatPill(
                          icon: Icons.local_fire_department_outlined,
                          label: '${garden.streakDays} ngày liên tiếp',
                          color: AppColors.secondary,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: garden.waterDrops > 0
                          ? () async {
                              final ok = await state.waterGarden();
                              if (ok && context.mounted) {
                                TopNoticeHost.show(
                                  context,
                                  'Đã tưới cây (+25 XP, +10 xu)!',
                                );
                              }
                            }
                          : null,
                      icon: const Icon(Icons.water_drop),
                      label: Text(
                        garden.waterDrops > 0
                            ? 'Tưới cây (+25 XP)'
                            : 'Ghi thêm giao dịch hôm nay để nhận nước',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Cách nhận thưởng & các giai đoạn',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '• Ghi nhận giao dịch đầu tiên trong ngày: +15 xu và +1 giọt nước.\n'
                      '• Các giao dịch tiếp theo trong ngày: +5 xu.\n'
                      '• Mỗi lần tưới cây dùng 1 giọt nước, cộng +25 XP và +10 xu.',
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.45,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 10),
                    for (var i = 0; i < LuckyGardenState.stageTitles.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                'Cấp ${i + 1}: ${LuckyGardenState.stageTitles[i]}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: i == garden.stage
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: i <= garden.stage
                                      ? scheme.primary
                                      : AppColors.onSurfaceVariant,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${LuckyGardenState.stageThresholds[i]} XP',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
