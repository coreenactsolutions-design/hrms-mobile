import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/formatters.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import 'leave_apply_screen.dart';

class LeaveScreen extends StatelessWidget {
  const LeaveScreen({super.key});

  Future<void> _cancel(BuildContext context, LeaveRequest request) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancel leave request?'),
        content: Text(
          '${request.leaveType} from ${formatDate(request.startDate)} to ${formatDate(request.endDate)} will be withdrawn.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep it'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Cancel request'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final error = await context.read<AppState>().cancelLeave(request.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error ?? 'Leave request cancelled.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final balances = state.myLeaveBalances;
    final requests = state.myLeaveRequests;

    return Scaffold(
      appBar: AppBar(title: const Text('Leave')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const LeaveApplyScreen()),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Apply'),
      ),
      body: RefreshIndicator(
        onRefresh: state.refresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
          children: [
            if (balances.isNotEmpty) ...[
              const Text('Balances', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              ...balances.map(
                (b) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: SectionCard(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(b.leaveType, style: const TextStyle(fontWeight: FontWeight.w600)),
                              Text(
                                'Opening ${b.opening.toStringAsFixed(1)} · Accrued ${b.accrued.toStringAsFixed(1)} · Availed ${b.availed.toStringAsFixed(1)}',
                                style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          b.available.toStringAsFixed(1),
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            const Text('My requests', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            if (requests.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: EmptyState(
                  icon: Icons.beach_access_outlined,
                  title: 'No leave requests yet',
                  message: 'Tap Apply to raise a leave request.',
                ),
              )
            else
              ...requests.map(
                (request) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: SectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${request.leaveType} · ${request.days.toStringAsFixed(request.days == request.days.roundToDouble() ? 0 : 1)} day${request.days == 1 ? '' : 's'}',
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                            StatusPill(request.status),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${formatDate(request.startDate)} → ${formatDate(request.endDate)}',
                          style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
                        ),
                        if (request.reason.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            request.reason,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                          ),
                        ],
                        if (request.managerRemarks != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Manager: ${request.managerRemarks}',
                            style: TextStyle(color: Colors.grey.shade600, fontSize: 12, fontStyle: FontStyle.italic),
                          ),
                        ],
                        if (request.isPending) ...[
                          const SizedBox(height: 4),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: () => _cancel(context, request),
                              child: const Text('Cancel request'),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
