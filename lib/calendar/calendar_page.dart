import 'package:flutter/material.dart';

import '../attendance/attendance_qr_api.dart';
import '../core/network/json_api.dart';
import '../core/theme/app_colors.dart';
import '../presentation/controllers/rehearsal_form_controller.dart';
import '../presentation/widgets/feature_page.dart';
import '../rehearsals/rehearsal.dart';
import '../rehearsals/rehearsal_api.dart';
import '../rehearsals/rehearsal_detail_page.dart';
import '../rehearsals/rehearsal_widgets.dart';
import '../songs/song_api.dart';
import 'calendar_api.dart';
import 'calendar_rehearsal.dart';

const _months = [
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

const _weekdays = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];

class CalendarPage extends StatefulWidget {
  const CalendarPage({
    super.key,
    required this.api,
    required this.rehearsalApi,
    this.songApi,
    this.formController,
    this.canManage = false,
    this.onBack,
  });

  final CalendarApi api;
  final RehearsalApi rehearsalApi;
  final SongApi? songApi;
  final RehearsalFormController? formController;
  final bool canManage;
  final VoidCallback? onBack;

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  late DateTime _month;
  late DateTime _selected;
  Future<List<CalendarRehearsal>>? _future;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
    _selected = DateTime(now.year, now.month, now.day);
    _reload();
  }

  void _reload() {
    final start = DateTime(_month.year, _month.month);
    final end = DateTime(_month.year, _month.month + 1);
    setState(() {
      _future = widget.api.fetch(
        start: formatIsoDate(start),
        end: formatIsoDate(end),
      );
    });
  }

  void _shiftMonth(int delta) {
    final next = DateTime(_month.year, _month.month + delta);
    _month = next;
    _selected = DateTime(next.year, next.month, 1);
    _reload();
  }

  Future<void> _open(CalendarRehearsal rehearsal) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RehearsalDetailPage(
          api: widget.rehearsalApi,
          rehearsalId: rehearsal.id,
          formController: widget.formController,
          canManage: widget.canManage,
          songApi: widget.songApi,
          attendanceApi: AttendanceQrApi(rehearsalApi: widget.rehearsalApi),
        ),
      ),
    );
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return FeaturePage(
      title: 'Calendario',
      onBack: widget.onBack,
      child: FutureBuilder<List<CalendarRehearsal>>(
        future: _future,
        builder: (context, snapshot) {
          if (_future == null ||
              snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            final error = snapshot.error;
            return FeatureMessage(
              text: error is ApiCallException
                  ? error.message
                  : 'No se pudo cargar el calendario.',
              action: 'Reintentar',
              onAction: _reload,
            );
          }
          final items = snapshot.data ?? const <CalendarRehearsal>[];
          final selected = items
              .where((item) => item.overlapsDay(_selected))
              .toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => _shiftMonth(-1),
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  Expanded(
                    child: Text(
                      '${_months[_month.month - 1]} ${_month.year}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => _shiftMonth(1),
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (final day in _weekdays)
                    Expanded(
                      child: Text(
                        day,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.label,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              _MonthGrid(
                month: _month,
                selected: _selected,
                items: items,
                onSelect: (day) => setState(() => _selected = day),
              ),
              const SizedBox(height: 20),
              Text(
                formatDayMonth(_selected),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              if (selected.isEmpty)
                const Text(
                  'No hay ensayos este día.',
                  style: TextStyle(color: AppColors.label),
                )
              else
                for (final item in selected) ...[
                  RoundedCard(
                    onTap: () => _open(item),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${formatTime(item.start)} - ${formatTime(item.end)}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.ministryName,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.label,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
            ],
          );
        },
      ),
    );
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.month,
    required this.selected,
    required this.items,
    required this.onSelect,
  });

  final DateTime month;
  final DateTime selected;
  final List<CalendarRehearsal> items;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final first = DateTime(month.year, month.month);
    final days = DateTime(month.year, month.month + 1, 0).day;
    final leading = first.weekday - 1;
    final cells = leading + days;
    final rows = (cells / 7).ceil();
    final today = DateTime.now();

    return Column(
      children: [
        for (var row = 0; row < rows; row++)
          Row(
            children: [
              for (var column = 0; column < 7; column++)
                Expanded(
                  child: _cell(
                    index: row * 7 + column,
                    leading: leading,
                    days: days,
                    today: today,
                  ),
                ),
            ],
          ),
      ],
    );
  }

  Widget _cell({
    required int index,
    required int leading,
    required int days,
    required DateTime today,
  }) {
    final dayNumber = index - leading + 1;
    if (dayNumber < 1 || dayNumber > days) {
      return const SizedBox(height: 44);
    }
    final day = DateTime(month.year, month.month, dayNumber);
    final isSelected = isSameDay(day, selected);
    final isToday = isSameDay(day, today);
    final hasEvents = items.any((item) => item.overlapsDay(day));
    return InkWell(
      onTap: () => onSelect(day),
      borderRadius: BorderRadius.circular(22),
      child: SizedBox(
        height: 44,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected ? AppColors.black : Colors.transparent,
                shape: BoxShape.circle,
                border: isToday && !isSelected
                    ? Border.all(color: AppColors.black, width: 1.4)
                    : null,
              ),
              child: Text(
                '$dayNumber',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: isSelected ? AppColors.white : AppColors.black,
                ),
              ),
            ),
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(
                color: hasEvents ? AppColors.accent : Colors.transparent,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
