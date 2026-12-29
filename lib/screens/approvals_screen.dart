import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/formatters.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

class ApprovalsScreen extends StatelessWidget {
  const ApprovalsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final items = state.pendingApprovals;

    return Scaffold(
      appBar: AppBar(title: const Text('Team approvals')),
      body: RefreshIndicator(
        onRefresh: state.refresh,
        child: items.isEmpty
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  const SizedBox(height: 120),
                  EmptyState(
                    icon: Icons.approval_outlined,
                    title: state.approvalsUnavailable
                        ? 'Approvals are not available for this account'
                        : 'Nothing waiting for you',
                    message: state.approvalsUnavailable
                        ? 'Your login does not have access to the approval engine.'
                        : 'Leave, attendance and other requests assigned to you will show up here.',
                  ),
                ],
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final item = items[index];
                  return SectionCard(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => _ApprovalDetailScreen(item: item)),
                    ),
                    child: Row(
                      children: [
                        InitialsAvatar(_initials(item.requesterName)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.title,
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${item.requesterName} · ${item.requesterDepartment}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${item.stepName} · ${formatDate(item.submittedAt)}',
                                style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right),
                      ],
                    ),
                  );
                },
              ),
      ),
    );
  }

  static String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1)).toUpperCase();
  }
}

class _ApprovalDetailScreen extends StatefulWidget {
  const _ApprovalDetailScreen({required this.item});

  final PendingApproval item;

  @override
  State<_ApprovalDetailScreen> createState() => _ApprovalDetailScreenState();
}

class _ApprovalDetailScreenState extends State<_ApprovalDetailScreen> {
  final TextEditingController _comments = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _comments.dispose();
    super.dispose();
  }

  Future<void> _act(String action) async {
    if (action == 'REJECT' && _comments.text.trim().isEmpty) {
      setState(() => _error = 'Add a remark before rejecting.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final error = await context
        .read<AppState>()
        .actOnApproval(widget.item.instanceId, action, comments: _comments.text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(action == 'APPROVE' ? 'Approved.' : 'Rejected.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final actions = item.allowedActions.isEmpty ? const ['APPROVE', 'REJECT'] : item.allowedActions;
    final canApprove = actions.contains('APPROVE') && item.canAct;
    final canReject = actions.contains('REJECT') && item.canAct;

    return Scaffold(
      appBar: AppBar(title: Text(item.title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Row(label: 'Requested by', value: item.requesterName),
                _Row(label: 'Department', value: item.requesterDepartment),
                _Row(label: 'Type', value: item.transactionType.replaceAll('_', ' ')),
                _Row(label: 'Module', value: item.moduleCode),
                if (item.referenceNo != null) _Row(label: 'Reference', value: item.referenceNo!),
                _Row(label: 'Step', value: item.stepName),
                _Row(label: 'Submitted', value: formatDate(item.submittedAt)),
                _Row(label: 'Status', value: item.status),
                if (item.remarks != null) _Row(label: 'Remarks', value: item.remarks!),
              ],
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _comments,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Remarks (required to reject)',
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(_error!, style: const TextStyle(color: Color(0xFFB3261E), fontSize: 13)),
          ],
          const SizedBox(height: 20),
          if (!item.canAct)
            Text(
              'This step is not assigned to you, so it can only be viewed.',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
            )
          else
            Row(
              children: [
                if (canReject)
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _busy ? null : () => _act('REJECT'),
                      child: const Text('Reject'),
                    ),
                  ),
                if (canReject && canApprove) const SizedBox(width: 12),
                if (canApprove)
                  Expanded(
                    child: FilledButton(
                      onPressed: _busy ? null : () => _act('APPROVE'),
                      child: _busy
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                            )
                          : const Text('Approve'),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label, style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
          ),
          Expanded(
            child: Text(value.isEmpty ? '—' : value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
          ),
        ],
      ),
    );
  }
}
