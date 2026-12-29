import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/formatters.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

class AttendanceScreen extends StatelessWidget {
  const AttendanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final record = state.myAttendance;

    return Scaffold(
      appBar: AppBar(title: const Text('Attendance')),
      body: RefreshIndicator(
        onRefresh: state.refresh,
        child: record == null
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 120),
                  EmptyState(
                    icon: Icons.fingerprint,
                    title: 'No attendance yet',
                    message: 'Your monthly attendance summary will appear here once the payroll month starts.',
                  ),
                ],
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  _SummaryCard(record: record),
                  const SizedBox(height: 16),
                  const Text('Daily log', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  ..._buildLogs(record),
                ],
              ),
      ),
    );
  }

  List<Widget> _buildLogs(AttendanceRecord record) {
    final logs = [...record.dailyLogs]..sort((a, b) => b.date.compareTo(a.date));
    if (logs.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Text('No daily entries for this month.', style: TextStyle(color: Colors.grey.shade600)),
        ),
      ];
    }
    return logs.map((log) => _LogTile(log: log)).toList();
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.record});

  final AttendanceRecord record;

  @override
  Widget build(BuildContext context) {
    String fmt(double v) => v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(1);

    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('This month', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 14),
          Row(
            children: [
              _Stat(label: 'Present', value: fmt(record.presentDays)),
              _Stat(label: 'Payable', value: fmt(record.payableDays)),
              _Stat(label: 'Paid leave', value: fmt(record.paidLeaveDays)),
              _Stat(label: 'Late', value: record.lateDays.toString()),
            ],
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
        ],
      ),
    );
  }
}

class _LogTile extends StatelessWidget {
  const _LogTile({required this.log});

  final DailyLog log;

  @override
  Widget build(BuildContext context) {
    final inTime = formatTime(log.inTime);
    final outTime = formatTime(log.outTime);
    final detail = [
      if (inTime.isNotEmpty) 'In $inTime',
      if (outTime.isNotEmpty) 'Out $outTime',
      if (log.workHours > 0) '${log.workHours.toStringAsFixed(1)} h',
      if (log.isLate) 'Late',
    ].join(' · ');

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: SectionCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            SizedBox(
              width: 78,
              child: Text(formatDayMonth(log.date), style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
            Expanded(
              child: Text(
                detail.isEmpty ? '—' : detail,
                style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
              ),
            ),
            StatusPill(log.status),
          ],
        ),
      ),
    );
  }
}
