import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/formatters.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

class PayslipsScreen extends StatelessWidget {
  const PayslipsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final payslips = state.myPayslips;

    return Scaffold(
      appBar: AppBar(title: const Text('Payslips')),
      body: RefreshIndicator(
        onRefresh: state.refresh,
        child: payslips.isEmpty
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 120),
                  EmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: 'No payslips yet',
                    message: 'Payslips appear here once payroll has been processed for your company.',
                  ),
                ],
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                itemCount: payslips.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final slip = payslips[index];
                  return SectionCard(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => _PayslipDetailScreen(slip: slip)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                formatMonth(slip.month),
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Gross ${inr(slip.gross)} · Deductions ${inr(slip.deductions)}',
                                style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              inr(slip.net),
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                            ),
                            const SizedBox(height: 4),
                            StatusPill(slip.status),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class _PayslipDetailScreen extends StatelessWidget {
  const _PayslipDetailScreen({required this.slip});

  final SalaryRow slip;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Payslip · ${formatMonth(slip.month)}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        slip.employeeName.isEmpty ? 'Employee' : slip.employeeName,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                    ),
                    StatusPill(slip.status),
                  ],
                ),
                const SizedBox(height: 16),
                _Line(label: 'Gross salary', value: inr(slip.gross)),
                _Line(label: 'Total deductions', value: '- ${inr(slip.deductions)}'),
                const Divider(height: 24),
                _Line(label: 'Net pay', value: inr(slip.net), bold: true),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Deductions breakdown', style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                _Line(label: 'Employee PF', value: inr(slip.pf)),
                _Line(label: 'ESI', value: inr(slip.esi)),
                _Line(label: 'Professional tax', value: inr(slip.professionalTax)),
                _Line(label: 'TDS', value: inr(slip.tds)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Figures come from the salary register row for this month. A PDF copy is not generated in the app yet.',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.label, required this.value, this.bold = false});

  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
                fontSize: bold ? 15 : 14,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
              fontSize: bold ? 17 : 14,
            ),
          ),
        ],
      ),
    );
  }
}
