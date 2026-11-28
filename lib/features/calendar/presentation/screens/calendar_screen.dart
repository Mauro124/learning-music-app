import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_commander/flutter_commander.dart';

import '../../../../core/ads/ad_banner_slot.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/haptic_button.dart';
import '../../../../core/widgets/module_accent_badge.dart';
import '../../../../core/widgets/organic_bottom_sheet.dart';
import '../../../../core/widgets/organic_card.dart';
import '../../domain/entities/practice_entities.dart';
import '../commander/practice_commander.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late DateTime _visibleMonth;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _visibleMonth = DateTime(now.year, now.month);
    _selectedDate = DateTime(now.year, now.month, now.day);
  }

  void _openHistorySheet(List<PracticeSessionLog> sessions) {
    showOrganicBottomSheet<void>(
      context: context,
      title: 'Historial de prácticas',
      subtitle: '${sessions.length} sesiones registradas',
      child: sessions.isEmpty
          ? const Text('Todavía no registraste sesiones de práctica.')
          : Column(
              children: sessions.map((s) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: OrganicCard(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    borderRadius: 18,
                    child: Row(
                      children: [
                        ModuleAccentBadge(
                          module: s.module,
                          size: 38,
                          iconSize: 18,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.module.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              Text(
                                '${s.dateIso} · ${s.minutes} min',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '${s.accuracyPercent}%',
                          style: AppTypography.tabular(
                            Theme.of(context).textTheme.titleMedium ??
                                const TextStyle(),
                          ).copyWith(color: context.appColors.melodic.accent),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
    );
  }

  void _openAddGoalSheet() {
    showOrganicBottomSheet<void>(
      context: context,
      title: 'Nueva práctica en agenda',
      subtitle: 'Para el ${PracticeOverview.formatDateIso(_selectedDate)}',
      child: _AddGoalSheet(selectedDate: _selectedDate),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final storage = context.select<PracticeCommander, PracticeState>(
      (c) => c.state,
    );

    final daysInMonth = DateUtils.getDaysInMonth(
      _visibleMonth.year,
      _visibleMonth.month,
    );
    final firstWeekdayOffset =
        DateTime(_visibleMonth.year, _visibleMonth.month, 1).weekday - 1;

    final monthPrefix =
        '${_visibleMonth.year}-${_visibleMonth.month.toString().padLeft(2, '0')}';
    final monthSessions = storage.sessions
        .where((s) => s.dateIso.startsWith(monthPrefix))
        .toList();
    final activeDaysCount = monthSessions.map((s) => s.dateIso).toSet().length;

    final selectedIso = PracticeOverview.formatDateIso(_selectedDate);
    final dayGoals = storage.goals
        .where((g) => g.dateIso == selectedIso)
        .toList();

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            120,
          ),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text('Calendario', style: textTheme.headlineLarge),
                ),
                HapticButton(
                  label: 'Historial',
                  icon: Icons.history_rounded,
                  variant: HapticButtonVariant.tonal,
                  onPressed: () => _openHistorySheet(storage.sessions),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Tu constancia diaria sin presión.',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.lg),
            OrganicCard(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _MetricItem(
                    label: 'Días activos',
                    value: '$activeDaysCount',
                    accent: colors.melodic.accent,
                  ),
                  _MetricItem(
                    label: 'Racha actual',
                    value: '${storage.streakDays}',
                    accent: colors.rhythmAndMetronome.accent,
                  ),
                  _MetricItem(
                    label: 'Sesiones mes',
                    value: '${monthSessions.length}',
                    accent: colors.intonationAndScales.accent,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            OrganicCard(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        tooltip: 'Mes anterior',
                        onPressed: () {
                          setState(() {
                            _visibleMonth = DateTime(
                              _visibleMonth.year,
                              _visibleMonth.month - 1,
                            );
                          });
                        },
                        icon: const Icon(Icons.chevron_left_rounded),
                      ),
                      Text(
                        '${_monthName(_visibleMonth.month)} ${_visibleMonth.year}',
                        style: textTheme.titleMedium,
                      ),
                      IconButton(
                        tooltip: 'Mes siguiente',
                        onPressed: () {
                          setState(() {
                            _visibleMonth = DateTime(
                              _visibleMonth.year,
                              _visibleMonth.month + 1,
                            );
                          });
                        },
                        icon: const Icon(Icons.chevron_right_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      'L',
                      'M',
                      'X',
                      'J',
                      'V',
                      'S',
                      'D',
                    ].map((d) => Text(d, style: textTheme.bodySmall)).toList(),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 7,
                          mainAxisSpacing: 6,
                          crossAxisSpacing: 6,
                        ),
                    itemCount: firstWeekdayOffset + daysInMonth,
                    itemBuilder: (context, index) {
                      if (index < firstWeekdayOffset) {
                        return const SizedBox.shrink();
                      }
                      final day = index - firstWeekdayOffset + 1;
                      final date = DateTime(
                        _visibleMonth.year,
                        _visibleMonth.month,
                        day,
                      );
                      final iso = PracticeOverview.formatDateIso(date);
                      final isSelected = iso == selectedIso;
                      final dots = storage.sessions
                          .where((s) => s.dateIso == iso)
                          .map((s) => colors.forModule(s.module).accent)
                          .toSet()
                          .take(3)
                          .toList();

                      return InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () {
                          HapticFeedback.lightImpact();
                          setState(() => _selectedDate = date);
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            color: isSelected
                                ? colors.melodic.surface
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(14),
                            border: isSelected
                                ? Border.all(color: colors.melodic.accent)
                                : null,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                '$day',
                                style:
                                    AppTypography.tabular(
                                      textTheme.bodyMedium ?? const TextStyle(),
                                    ).copyWith(
                                      fontWeight: isSelected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                    ),
                              ),
                              if (dots.isNotEmpty)
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: dots
                                      .map(
                                        (c) => Container(
                                          width: 5,
                                          height: 5,
                                          margin: const EdgeInsets.symmetric(
                                            horizontal: 1,
                                          ),
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: c,
                                          ),
                                        ),
                                      )
                                      .toList(),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            const AdBannerSlot(),
            const SizedBox(height: AppSpacing.lg),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Agenda de Estudio', style: textTheme.titleMedium),
                TextButton.icon(
                  onPressed: _openAddGoalSheet,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Agregar'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            if (dayGoals.isEmpty)
              OrganicCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                borderRadius: 18,
                child: Text(
                  'Sin tareas para el $selectedIso. Toca "Agregar" para programar prácticas y recordatorios.',
                  style: textTheme.bodySmall,
                ),
              )
            else
              ...dayGoals.map((goal) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: OrganicCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: 6,
                    ),
                    borderRadius: 16,
                    child: Row(
                      children: [
                        Checkbox(
                          visualDensity: VisualDensity.compact,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6),
                          ),
                          value: goal.completed,
                          onChanged: (val) {
                            context.dispatch<PracticeCommander>(
                              ToggleStudyGoalIntent(
                                goalId: goal.id,
                                targetCompleted: val ?? false,
                              ),
                            );
                          },
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                goal.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.bodyMedium?.copyWith(
                                  color: goal.completed
                                      ? colors.inkSecondary
                                      : colors.inkPrimary,
                                  decoration: goal.completed
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                              ),
                              if (goal.reminderTime != null)
                                Text(
                                  'Recordatorio ${goal.reminderTime}',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: colors.melodic.accent,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Eliminar meta',
                          visualDensity: VisualDensity.compact,
                          icon: Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                            color: colors.inkSecondary,
                          ),
                          onPressed: () {
                            context.dispatch<PracticeCommander>(
                              DeleteStudyGoalIntent(goal),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  String _monthName(int month) {
    const names = [
      'Enero',
      'Febrero',
      'Marzo',
      'Abril',
      'Mayo',
      'Junio',
      'Julio',
      'Agosto',
      'Septiembre',
      'Octubre',
      'Noviembre',
      'Diciembre',
    ];
    return names[(month - 1).clamp(0, 11)];
  }
}

class _MetricItem extends StatelessWidget {
  const _MetricItem({
    required this.label,
    required this.value,
    required this.accent,
  });

  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      children: [
        Text(
          value,
          style: AppTypography.tabular(
            textTheme.headlineMedium ?? const TextStyle(),
          ).copyWith(color: accent),
        ),
        const SizedBox(height: 2),
        Text(label, style: textTheme.bodySmall),
      ],
    );
  }
}

class _AddGoalSheet extends StatefulWidget {
  const _AddGoalSheet({required this.selectedDate});

  final DateTime selectedDate;

  @override
  State<_AddGoalSheet> createState() => _AddGoalSheetState();
}

class _AddGoalSheetState extends State<_AddGoalSheet> {
  final TextEditingController _controller = TextEditingController();
  TimeOfDay? _chosenTime = const TimeOfDay(hour: 18, minute: 0);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final timeLabel = _chosenTime == null
        ? 'Sin recordatorio'
        : '${_chosenTime!.hour.toString().padLeft(2, '0')}:${_chosenTime!.minute.toString().padLeft(2, '0')}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _controller,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Ej. 15 min de intervalos armónicos',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async {
                  final picked = await showTimePicker(
                    context: context,
                    initialTime:
                        _chosenTime ?? const TimeOfDay(hour: 18, minute: 0),
                  );
                  if (picked != null && mounted) {
                    setState(() => _chosenTime = picked);
                  }
                },
                icon: const Icon(Icons.notifications_active_outlined),
                label: Text('Hora: $timeLabel'),
              ),
            ),
            if (_chosenTime != null) ...[
              const SizedBox(width: AppSpacing.xs),
              IconButton(
                tooltip: 'Quitar recordatorio',
                onPressed: () => setState(() => _chosenTime = null),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        HapticButton(
          label: 'Guardar en agenda',
          icon: Icons.check_rounded,
          expanded: true,
          onPressed: () async {
            final formattedTime = _chosenTime == null
                ? null
                : '${_chosenTime!.hour.toString().padLeft(2, '0')}:${_chosenTime!.minute.toString().padLeft(2, '0')}';

            final scheduled = _chosenTime == null
                ? null
                : DateTime(
                    widget.selectedDate.year,
                    widget.selectedDate.month,
                    widget.selectedDate.day,
                    _chosenTime!.hour,
                    _chosenTime!.minute,
                  );

            await context.dispatch<PracticeCommander>(
              AddStudyGoalIntent(
                title: _controller.text,
                date: widget.selectedDate,
                reminderTime: formattedTime,
                reminderDateTime: scheduled,
              ),
            );

            if (context.mounted) Navigator.of(context).pop();
          },
        ),
      ],
    );
  }
}
