import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/formatters.dart';
import '../state/app_state.dart';

class LeaveApplyScreen extends StatefulWidget {
  const LeaveApplyScreen({super.key});

  @override
  State<LeaveApplyScreen> createState() => _LeaveApplyScreenState();
}

class _LeaveApplyScreenState extends State<LeaveApplyScreen> {
  static const List<String> _fallbackTypes = ['EL', 'CL', 'SL', 'LOP'];

  final TextEditingController _reason = TextEditingController();
  String? _leaveType;
  DateTime? _start;
  DateTime? _end;
  bool _halfDay = false;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  String _iso(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  double get _days {
    if (_start == null) return 0;
    if (_halfDay) return 0.5;
    final end = _end ?? _start!;
    return end.difference(_start!).inDays + 1.0;
  }

  Future<void> _pickDate({required bool isStart}) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: isStart ? (_start ?? now) : (_end ?? _start ?? now),
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _start = picked;
        if (_end != null && _end!.isBefore(picked)) _end = picked;
      } else {
        _end = picked;
      }
    });
  }

  Future<void> _submit() async {
    final state = context.read<AppState>();
    final type = _leaveType;
    if (type == null) {
      setState(() => _error = 'Choose a leave type.');
      return;
    }
    if (_start == null) {
      setState(() => _error = 'Pick a start date.');
      return;
    }
    final end = _halfDay ? _start! : (_end ?? _start!);
    setState(() {
      _submitting = true;
      _error = null;
    });
    final reason = _reason.text.trim().isEmpty ? 'Personal urgency / commitments' : _reason.text.trim();
    final error = await state.applyLeave(
      leaveType: type,
      startDate: _iso(_start!),
      endDate: _iso(end),
      reason: reason,
      isHalfDay: _halfDay,
    );
    if (!mounted) return;
    setState(() => _submitting = false);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Leave request submitted.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final types = state.myLeaveBalances.map((b) => b.leaveType).where((t) => t.isNotEmpty).toSet().toList();
    final options = types.isEmpty ? _fallbackTypes : types;
    final selectedType = _leaveType != null && options.contains(_leaveType) ? _leaveType : options.first;

    return Scaffold(
      appBar: AppBar(title: const Text('Apply for leave')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          DropdownButtonFormField<String>(
            initialValue: selectedType,
            decoration: const InputDecoration(labelText: 'Leave type'),
            items: options
                .map((t) => DropdownMenuItem<String>(value: t, child: Text(t)))
                .toList(),
            onChanged: (value) => setState(() => _leaveType = value),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _pickDate(isStart: true),
                  icon: const Icon(Icons.event),
                  label: Text(_start == null ? 'Start date' : formatDate(_iso(_start!))),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _halfDay ? null : () => _pickDate(isStart: false),
                  icon: const Icon(Icons.event_available),
                  label: Text(
                    _halfDay
                        ? 'Same day'
                        : (_end == null ? 'End date' : formatDate(_iso(_end!))),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Half day'),
            subtitle: const Text('Uses the start date only'),
            value: _halfDay,
            onChanged: (v) => setState(() => _halfDay = v),
          ),
          Text(
            _days > 0
                ? 'Days requested: ${_days == _days.roundToDouble() ? _days.round() : _days}'
                : 'Pick a date to see the day count.',
            style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _reason,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Reason',
              hintText: 'e.g. Family function in hometown',
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: Color(0xFFB3261E), fontSize: 13)),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _submitting ? null : _submit,
            child: _submitting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                  )
                : const Text('Submit request'),
          ),
        ],
      ),
    );
  }
}
