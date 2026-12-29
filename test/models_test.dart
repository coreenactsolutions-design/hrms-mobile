import 'package:flutter_test/flutter_test.dart';
import 'package:hrms_mobile/core/formatters.dart';
import 'package:hrms_mobile/models/models.dart';

void main() {
  group('formatters', () {
    test('formatDate turns an ISO date into a readable one', () {
      expect(formatDate('2026-12-29'), '29 Dec 2026');
      expect(formatDate(''), '—');
      expect(formatDate('not a date'), 'not a date');
    });

    test('formatMonth handles YYYY-MM and falls back to the raw label', () {
      expect(formatMonth('2026-12'), 'Dec 2026');
      expect(formatMonth('December 2026'), 'December 2026');
      expect(formatMonth(''), '—');
    });

    test('inr groups digits the Indian way', () {
      expect(inr(123456), contains('1,23,456'));
    });

    test('formatTime trims seconds', () {
      expect(formatTime('09:12:44'), '09:12');
      expect(formatTime(''), '');
    });
  });

  group('models', () {
    test('Employee reads aliases and derives initials', () {
      final employee = Employee.fromJson({
        'id': 'uuid-1',
        'employeeCode': 'COR00042',
        'firstName': 'Asha',
        'lastName': 'Rao',
        'email': 'Asha.Rao@Acme.com',
        'department': 'Finance',
        'designation': 'Analyst',
      });
      expect(employee.code, 'COR00042');
      expect(employee.name, 'Asha Rao');
      expect(employee.email, 'asha.rao@acme.com');
      expect(employee.initials, 'AR');
    });

    test('SalaryRow reads gross, deductions and net aliases', () {
      final row = SalaryRow.fromJson({
        'employeeId': 'COR00042',
        'employeeName': 'Asha Rao',
        'salaryMonth': '2026-11',
        'status': 'Paid',
        'grossSalary': '60000',
        'totalDeduction': 3000,
        'netPayableSalary': 57000,
        'employeePf': 1800,
      });
      expect(row.gross, 60000);
      expect(row.deductions, 3000);
      expect(row.net, 57000);
      expect(row.pf, 1800);
      expect(row.isPaid, isTrue);
      expect(formatMonth(row.month), 'Nov 2026');
    });

    test('AttendanceRecord finds a day by date', () {
      final record = AttendanceRecord.fromJson({
        'employeeId': 'COR00042',
        'presentDays': 18,
        'payableDays': 20,
        'lateDays': 1,
        'dailyLogs': [
          {'date': '2026-12-28', 'status': 'Present', 'inTime': '09:05', 'outTime': '18:10', 'workHours': 8.5},
          {'date': '2026-12-29', 'status': 'Present', 'inTime': '09:12', 'isLate': true},
        ],
      });
      expect(record.presentDays, 18);
      expect(record.lateDays, 1);
      expect(record.logFor('2026-12-29')!.inTime, '09:12');
      expect(record.logFor('2026-12-29')!.isLate, isTrue);
      expect(record.logFor('2026-12-30'), isNull);
      expect(record.latestLog!.date, '2026-12-29');
    });

    test('PendingApproval defaults to approve/reject and builds a title', () {
      final approval = PendingApproval.fromJson({
        'instanceId': 'inst-1',
        'moduleCode': 'LEAVE',
        'transactionType': 'LEAVE_REQUEST',
        'requesterName': 'Asha Rao',
        'requesterDepartment': 'Finance',
        'stepName': 'Reporting manager',
        'submittedAt': '2026-12-28',
        'status': 'PENDING',
      });
      expect(approval.title, 'Leave request');
      expect(approval.allowedActions, ['APPROVE', 'REJECT']);
      expect(approval.canAct, isTrue);
    });

    test('LeaveRequest recognises its status', () {
      final request = LeaveRequest.fromJson({
        'id': 'LV-1',
        'employeeId': 'COR00042',
        'leaveType': 'EL',
        'startDate': '2026-12-30',
        'endDate': '2026-12-31',
        'days': 2,
        'reason': 'Family function',
        'status': 'Pending',
      });
      expect(request.isPending, isTrue);
      expect(request.days, 2);
    });

    test('LeaveBalance reads closing as available', () {
      final balance = LeaveBalance.fromJson({
        'leaveType': 'EL',
        'opening': 5,
        'accrued': 12,
        'availed': 4,
        'closing': 13,
      });
      expect(balance.available, 13);
    });
  });
}
