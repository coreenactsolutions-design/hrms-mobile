import '../core/json_utils.dart';

/// A signed-in HRMS account (staff or employee), as returned by /api/auth/login.
class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.employeeId,
    this.tenantSlug,
    this.companyName,
    this.designation,
    this.mustChangePassword = false,
  });

  final String id;
  final String name;
  final String email;
  final String role;
  final String? employeeId;
  final String? tenantSlug;
  final String? companyName;
  final String? designation;
  final bool mustChangePassword;

  factory AppUser.fromJson(Map<String, dynamic> json) {
    final first = asString(json['firstName']);
    final last = asString(json['lastName']);
    final fullName = '$first $last'.trim();
    final email = asString(json['email']);
    return AppUser(
      id: firstNonEmpty([json['id'], json['userId'], email]),
      name: firstNonEmpty([json['name'], fullName, json['username'], email], 'User'),
      email: email,
      role: firstNonEmpty([json['role'], json['userRole']], 'Employee'),
      employeeId: _optional(json['employeeId']),
      tenantSlug: _optional(json['tenantSlug']),
      companyName: _optional(json['companyName']),
      designation: _optional(json['designation']),
      mustChangePassword: asBool(json['mustChangePassword']),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'email': email,
        'role': role,
        'employeeId': employeeId,
        'tenantSlug': tenantSlug,
        'companyName': companyName,
        'designation': designation,
        'mustChangePassword': mustChangePassword,
      };

  static String? _optional(dynamic value) {
    final s = asString(value);
    return s.isEmpty ? null : s;
  }

  /// Manager-style roles get the Approvals and Team tabs.
  bool get isManager =>
      role.toUpperCase().contains('MANAGER') ||
      role.toUpperCase().contains('ADMIN') ||
      role.toUpperCase().contains('OWNER') ||
      role.toUpperCase().contains('HR');
}

/// One company a login can pick when the same email exists in several tenants.
class WorkspaceChoice {
  const WorkspaceChoice({required this.name, required this.slug, this.domain});

  final String name;
  final String slug;
  final String? domain;

  factory WorkspaceChoice.fromJson(Map<String, dynamic> json) => WorkspaceChoice(
        name: firstNonEmpty([json['name'], json['companyName'], json['slug']], 'Workspace'),
        slug: firstNonEmpty([json['slug'], json['tenantSlug']]),
        domain: asString(json['domain']).isEmpty ? null : asString(json['domain']),
      );
}

/// An employee master record from the sync bundle.
class Employee {
  const Employee({
    required this.id,
    required this.code,
    required this.name,
    required this.email,
    required this.department,
    required this.designation,
    required this.location,
    required this.status,
    required this.joiningDate,
    this.phone = '',
    this.managerEmployeeId,
    this.reportingManager,
  });

  final String id;
  final String code;
  final String name;
  final String email;
  final String department;
  final String designation;
  final String location;
  final String status;
  final String joiningDate;
  final String phone;
  final String? managerEmployeeId;
  final String? reportingManager;

  factory Employee.fromJson(Map<String, dynamic> json) {
    final first = asString(json['firstName']);
    final last = asString(json['lastName']);
    final fullName = '$first $last'.trim();
    final id = firstNonEmpty([json['id'], json['employeeId'], json['employeeCode']]);
    return Employee(
      id: id,
      code: firstNonEmpty([json['employeeCode'], json['employeeId'], json['id']]),
      name: firstNonEmpty([json['name'], fullName, json['email']], 'Employee'),
      email: firstNonEmpty([json['email'], json['workEmail'], json['personalEmail']]).toLowerCase(),
      department: firstNonEmpty([json['department'], json['departmentName']], '—'),
      designation: firstNonEmpty([json['designation'], json['designationName']], '—'),
      location: firstNonEmpty([json['businessLocation'], json['location'], json['branch']], '—'),
      status: firstNonEmpty([json['status'], json['employmentStatus']], 'Active'),
      joiningDate: firstNonEmpty([json['dateOfJoining'], json['joiningDate']]),
      phone: firstNonEmpty([json['phone'], json['contactNo'], json['mobile']]),
      managerEmployeeId: _optional(json['managerEmployeeId']),
      reportingManager: _optional(json['reportingManager']),
    );
  }

  static String? _optional(dynamic value) {
    final s = asString(value);
    return s.isEmpty ? null : s;
  }

  String get initials {
    final parts = name.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1)).toUpperCase();
  }
}

/// One day inside an [AttendanceRecord]'s monthly log.
class DailyLog {
  const DailyLog({
    required this.date,
    required this.status,
    required this.inTime,
    required this.outTime,
    required this.workHours,
    required this.isLate,
  });

  final String date;
  final String status;
  final String inTime;
  final String outTime;
  final double workHours;
  final bool isLate;

  factory DailyLog.fromJson(Map<String, dynamic> json) => DailyLog(
        date: firstNonEmpty([json['date'], json['dateISO']]),
        status: firstNonEmpty([json['status']], 'Absent'),
        inTime: firstNonEmpty([json['inTime'], json['checkIn']]),
        outTime: firstNonEmpty([json['outTime'], json['checkOut']]),
        workHours: asDouble(json['workHours']),
        isLate: asBool(json['isLate']),
      );

  bool get isPresent => status.toLowerCase().startsWith('present') || status.toLowerCase() == 'onduty';
}

/// Monthly attendance summary for one employee.
class AttendanceRecord {
  const AttendanceRecord({
    required this.employeeId,
    required this.presentDays,
    required this.paidLeaveDays,
    required this.unpaidLeaveDays,
    required this.holidays,
    required this.weeklyOffs,
    required this.payableDays,
    required this.lateDays,
    required this.dailyLogs,
  });

  final String employeeId;
  final double presentDays;
  final double paidLeaveDays;
  final double unpaidLeaveDays;
  final double holidays;
  final double weeklyOffs;
  final double payableDays;
  final int lateDays;
  final List<DailyLog> dailyLogs;

  factory AttendanceRecord.fromJson(Map<String, dynamic> json) => AttendanceRecord(
        employeeId: firstNonEmpty([json['employeeId'], json['employeeCode'], json['employeeIdCode']]),
        presentDays: asDouble(json['presentDays']),
        paidLeaveDays: asDouble(json['paidLeaveDays'] ?? json['paidLeaves']),
        unpaidLeaveDays: asDouble(json['unpaidLeaveDays']),
        holidays: asDouble(json['holidays']),
        weeklyOffs: asDouble(json['weeklyOffs']),
        payableDays: asDouble(json['payableDays']),
        lateDays: asInt(json['lateDays']),
        dailyLogs: asMapList(json['dailyLogs']).map(DailyLog.fromJson).toList(),
      );

  /// The log entry for [date] (YYYY-MM-DD), if this record covers it.
  DailyLog? logFor(String date) {
    for (final log in dailyLogs) {
      if (log.date == date) return log;
    }
    return null;
  }

  DailyLog? get latestLog {
    if (dailyLogs.isEmpty) return null;
    final sorted = [...dailyLogs]..sort((a, b) => a.date.compareTo(b.date));
    return sorted.last;
  }
}

/// A leave application.
class LeaveRequest {
  const LeaveRequest({
    required this.id,
    required this.employeeId,
    required this.employeeName,
    required this.leaveType,
    required this.startDate,
    required this.endDate,
    required this.days,
    required this.reason,
    required this.status,
    required this.appliedDate,
    this.managerRemarks,
  });

  final String id;
  final String employeeId;
  final String employeeName;
  final String leaveType;
  final String startDate;
  final String endDate;
  final double days;
  final String reason;
  final String status;
  final String appliedDate;
  final String? managerRemarks;

  factory LeaveRequest.fromJson(Map<String, dynamic> json) => LeaveRequest(
        id: firstNonEmpty([json['id'], json['requestId']]),
        employeeId: firstNonEmpty([json['employeeId'], json['employeeCode']]),
        employeeName: firstNonEmpty([json['employeeName'], json['name']]),
        leaveType: firstNonEmpty([json['leaveType'], json['type']], 'Leave'),
        startDate: firstNonEmpty([json['startDate'], json['fromDate']]),
        endDate: firstNonEmpty([json['endDate'], json['toDate'], json['startDate']]),
        days: asDouble(json['days'] ?? json['requestedDays'], 1),
        reason: firstNonEmpty([json['reason'], json['remarks']]),
        status: firstNonEmpty([json['status']], 'Pending'),
        appliedDate: firstNonEmpty([json['appliedDate'], json['createdAt']]),
        managerRemarks: asString(json['managerRemarks']).isEmpty ? null : asString(json['managerRemarks']),
      );

  bool get isPending => status.toLowerCase() == 'pending';
  bool get isApproved => status.toLowerCase() == 'approved';
  bool get isRejected => status.toLowerCase() == 'rejected';
  bool get isCancelled => status.toLowerCase() == 'cancelled';
}

/// A leave balance row for one leave type.
class LeaveBalance {
  const LeaveBalance({
    required this.leaveType,
    required this.opening,
    required this.accrued,
    required this.availed,
    required this.closing,
  });

  final String leaveType;
  final double opening;
  final double accrued;
  final double availed;
  final double closing;

  factory LeaveBalance.fromJson(Map<String, dynamic> json) => LeaveBalance(
        leaveType: firstNonEmpty([json['leaveType'], json['type']], 'Leave'),
        opening: asDouble(json['opening']),
        accrued: asDouble(json['accrued']),
        availed: asDouble(json['availed']),
        closing: asDouble(json['closing']),
      );

  double get available => closing;
}

/// One month of a salary register row — a payslip.
class SalaryRow {
  const SalaryRow({
    required this.employeeId,
    required this.employeeName,
    required this.month,
    required this.status,
    required this.gross,
    required this.deductions,
    required this.net,
    required this.pf,
    required this.esi,
    required this.professionalTax,
    required this.tds,
  });

  final String employeeId;
  final String employeeName;
  final String month;
  final String status;
  final double gross;
  final double deductions;
  final double net;
  final double pf;
  final double esi;
  final double professionalTax;
  final double tds;

  factory SalaryRow.fromJson(Map<String, dynamic> json) => SalaryRow(
        employeeId: firstNonEmpty([json['employeeId'], json['employeeCode']]),
        employeeName: firstNonEmpty([json['employeeName'], json['name']]),
        month: firstNonEmpty([json['salaryMonth'], json['month'], json['payrollMonth']]),
        status: firstNonEmpty([json['status']], 'Pending'),
        gross: asDouble(json['grossSalary'] ?? json['monthlyGross'] ?? json['totalEarning']),
        deductions: asDouble(json['totalDeduction'] ?? json['totalDeductions']),
        net: asDouble(json['netPayableSalary'] ?? json['netPayable'] ?? json['finalPay']),
        pf: asDouble(json['employeePf'] ?? json['epfEmployee']),
        esi: asDouble(json['employeeEsi'] ?? json['esicEmployee']),
        professionalTax: asDouble(json['professionalTax']),
        tds: asDouble(json['monthlyTds']),
      );

  bool get isPaid => status.toLowerCase() == 'paid';
  bool get isApproved => status.toLowerCase() == 'approved' || isPaid;
}

/// A pending approval task from the approval engine (/api/v1/approvals/pending).
class PendingApproval {
  const PendingApproval({
    required this.instanceId,
    required this.moduleCode,
    required this.transactionType,
    required this.requesterName,
    required this.requesterDepartment,
    required this.stepName,
    required this.submittedAt,
    required this.status,
    required this.canAct,
    required this.allowedActions,
    this.referenceNo,
    this.remarks,
  });

  final String instanceId;
  final String moduleCode;
  final String transactionType;
  final String requesterName;
  final String requesterDepartment;
  final String stepName;
  final String submittedAt;
  final String status;
  final bool canAct;
  final List<String> allowedActions;
  final String? referenceNo;
  final String? remarks;

  factory PendingApproval.fromJson(Map<String, dynamic> json) => PendingApproval(
        instanceId: firstNonEmpty([json['instanceId'], json['id']]),
        moduleCode: firstNonEmpty([json['moduleCode'], json['module']], 'GENERAL'),
        transactionType: firstNonEmpty([json['transactionType'], json['type']], 'Request'),
        requesterName: firstNonEmpty([json['requesterName'], json['requesterEmployeeName'], json['requesterEmployeeId']], 'Employee'),
        requesterDepartment: firstNonEmpty([json['requesterDepartment']], '—'),
        stepName: firstNonEmpty([json['stepName'], json['stepOrder'].toString()], 'Approval'),
        submittedAt: firstNonEmpty([json['submittedAt'], json['createdAt']]),
        status: firstNonEmpty([json['status']], 'Pending'),
        canAct: asBool(json['canAct'], true),
        allowedActions: (json['allowedActions'] is List)
            ? (json['allowedActions'] as List).map((e) => asString(e).toUpperCase()).where((e) => e.isNotEmpty).toList()
            : const <String>['APPROVE', 'REJECT'],
        referenceNo: asString(json['referenceNo']).isEmpty ? null : asString(json['referenceNo']),
        remarks: asString(json['remarks']).isEmpty ? null : asString(json['remarks']),
      );

  /// Turns `LEAVE_REQUEST` / `ATTENDANCE_REGULARIZATION` into `Leave request`.
  String get title {
    final words = transactionType.replaceAll('_', ' ').trim().toLowerCase();
    if (words.isEmpty) return 'Approval request';
    return words[0].toUpperCase() + words.substring(1);
  }
}

/// A company holiday from the holidays master.
class Holiday {
  const Holiday({required this.name, required this.date, required this.type});

  final String name;
  final String date;
  final String type;

  factory Holiday.fromJson(Map<String, dynamic> json) => Holiday(
        name: firstNonEmpty([json['name'], json['title']], 'Holiday'),
        date: firstNonEmpty([json['date'], json['holidayDate']]),
        type: firstNonEmpty([json['type'], json['category']], 'National'),
      );
}
