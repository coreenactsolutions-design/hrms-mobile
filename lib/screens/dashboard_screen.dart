import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/formatters.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import 'approvals_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  static String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final me = state.me;
    final user = state.user;
    final todayLog = state.todayLog;
    final balances = state.myLeaveBalances;

    Holiday? nextHoliday;
    final today = todayIso();
    for (final holiday in state.holidays) {
      if (holiday.date.compareTo(today) >= 0) {
        nextHoliday = holiday;
        break;
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('emflo HRMS', style: TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          if (state.refreshing)
            const Padding(
              padding: EdgeInsets.only(right: 16),
              child: Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          else
            IconButton(
              tooltip: 'Refresh',
              onPressed: state.refresh,
              icon: const Icon(Icons.refresh),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: state.refresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Text(
              '${_greeting()}, ${(me?.name ?? user?.name ?? 'there').split(' ').first}',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              [
                if ((user?.companyName ?? '').isNotEmpty) user!.companyName!,
                if (me != null) '${me.designation} · ${me.department}',
              ].join(' · '),
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
            ),
            const SizedBox(height: 16),
            if (state.loadError != null) ...[
              _ErrorBanner(message: state.loadError!, onRetry: state.refresh),
              const SizedBox(height: 12),
            ],
            _TodayCard(log: todayLog),
            const SizedBox(height: 12),
            if ((user?.isManager ?? false) && !state.approvalsUnavailable) ...[
              SectionCard(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const ApprovalsScreen()),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.approval_outlined),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Team approvals', style: TextStyle(fontWeight: FontWeight.w600)),
                          Text(
                            state.pendingApprovalCount == 0
                                ? 'Nothing waiting for you'
                                : '${state.pendingApprovalCount} request${state.pendingApprovalCount == 1 ? '' : 's'} waiting',
                            style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    if (state.pendingApprovalCount > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primary,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${state.pendingApprovalCount}',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12),
                        ),
                      ),
                    const SizedBox(width: 4),
                    const Icon(Icons.chevron_right),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (balances.isNotEmpty) ...[
              const _SectionTitle('Leave balance'),
              const SizedBox(height: 8),
              SizedBox(
                height: 108,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: balances.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (_, i) => _BalanceCard(balance: balances[i]),
                ),
              ),
              const SizedBox(height: 16),
            ],
            if (nextHoliday != null) ...[
              const _SectionTitle('Next holiday'),
              const SizedBox(height: 8),
              SectionCard(
                child: Row(
                  children: [
                    const Icon(Icons.celebration_outlined),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(nextHoliday.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                          Text(
                            '${formatDate(nextHoliday.date)} · ${nextHoliday.type}',
                            style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (me == null && state.employees.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(
                  'No employee record is linked to this login, so personal attendance and payslips are not available.',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700));
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFBE3E1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.wifi_off_rounded, color: Color(0xFFB3261E), size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message, style: const TextStyle(color: Color(0xFFB3261E), fontSize: 13)),
          ),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}

class _TodayCard extends StatelessWidget {
  const _TodayCard({required this.log});

  final DailyLog? log;

  @override
  Widget build(BuildContext context) {
    final checkedIn = log != null && log!.inTime.isNotEmpty;
    final checkedOut = log != null && log!.outTime.isNotEmpty;
    final status = log?.status ?? 'Not marked';

    String buttonLabel;
    if (!checkedIn) {
      buttonLabel = 'Check in';
    } else if (!checkedOut) {
      buttonLabel = 'Check out';
    } else {
      buttonLabel = 'Done for today';
    }

    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Today · ${formatDate(todayIso())}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              StatusPill(status),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _TimeSlot(label: 'Check in', value: formatTime(log?.inTime ?? '')),
              ),
              Expanded(
                child: _TimeSlot(label: 'Check out', value: formatTime(log?.outTime ?? '')),
              ),
              if ((log?.workHours ?? 0) > 0)
                Expanded(
                  child: _TimeSlot(label: 'Hours', value: log!.workHours.toStringAsFixed(1)),
                ),
            ],
          ),
          const SizedBox(height: 14),
          _PunchButton(label: buttonLabel, enabled: checkedIn != checkedOut),
        ],
      ),
    );
  }
}

class _TimeSlot extends StatelessWidget {
  const _TimeSlot({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
        const SizedBox(height: 2),
        Text(
          value.isEmpty ? '—' : value,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}

class _PunchButton extends StatefulWidget {
  const _PunchButton({required this.label, required this.enabled});

  final String label;
  final bool enabled;

  @override
  State<_PunchButton> createState() => _PunchButtonState();
}

class _PunchButtonState extends State<_PunchButton> {
  bool _busy = false;

  Future<void> _punch() async {
    final state = context.read<AppState>();
    final checkIn = !(state.todayLog?.inTime.isNotEmpty ?? false);
    setState(() => _busy = true);
    final error = await state.punch(checkIn: checkIn);
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error ?? (checkIn ? 'Checked in.' : 'Checked out.'))),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) {
      return SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: null,
          icon: const Icon(Icons.check_circle_outline),
          label: Text(widget.label),
        ),
      );
    }
    return FilledButton.icon(
      onPressed: _busy ? null : _punch,
      icon: _busy
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
            )
          : const Icon(Icons.fingerprint),
      label: Text(widget.label),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.balance});

  final LeaveBalance balance;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 116,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            balance.leaveType,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: Colors.grey.shade700, fontSize: 12, fontWeight: FontWeight.w600),
          ),
          Text(
            balance.available.toStringAsFixed(balance.available == balance.available.roundToDouble() ? 0 : 1),
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
          ),
          Text('days left', style: TextStyle(color: Colors.grey.shade600, fontSize: 11)),
        ],
      ),
    );
  }
}
