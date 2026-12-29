import '../core/api_client.dart';
import '../core/json_utils.dart';
import '../models/models.dart';

/// Result of one sign-in attempt.
class LoginOutcome {
  const LoginOutcome._({
    this.token,
    this.user,
    this.workspaces = const [],
    this.error,
  });

  const LoginOutcome.success({required String token, required AppUser user})
      : this._(token: token, user: user);

  const LoginOutcome.chooseWorkspace(List<WorkspaceChoice> workspaces)
      : this._(workspaces: workspaces);

  const LoginOutcome.failure(String error) : this._(error: error);

  final String? token;
  final AppUser? user;
  final List<WorkspaceChoice> workspaces;
  final String? error;

  bool get succeeded => token != null && user != null;
  bool get needsWorkspace => workspaces.isNotEmpty;
}

/// Everything the app reads from the tenant sync bundle (/api/v1/sync/bundle).
class SyncBundle {
  const SyncBundle({
    required this.employees,
    required this.attendance,
    required this.leaveRequests,
    required this.leaveBalances,
    required this.salaryRows,
    required this.holidays,
  });

  static const SyncBundle empty = SyncBundle(
    employees: [],
    attendance: [],
    leaveRequests: [],
    leaveBalances: [],
    salaryRows: [],
    holidays: [],
  );

  final List<Employee> employees;
  final List<AttendanceRecord> attendance;
  final List<LeaveRequest> leaveRequests;
  final List<LeaveBalance> leaveBalances;
  final List<SalaryRow> salaryRows;
  final List<Holiday> holidays;

  factory SyncBundle.fromJson(Map<String, dynamic> json) {
    final data = asMap(unwrapData(json));
    return SyncBundle(
      employees: asMapList(data['employees']).map(Employee.fromJson).toList(),
      attendance: asMapList(data['attendance']).map(AttendanceRecord.fromJson).toList(),
      leaveRequests: asMapList(data['leaveRequests']).map(LeaveRequest.fromJson).toList(),
      leaveBalances: asMapList(data['leaveBalances']).map(LeaveBalance.fromJson).toList(),
      salaryRows: asMapList(data['salaryRows']).map(SalaryRow.fromJson).toList(),
      holidays: asMapList(data['holidays']).map(Holiday.fromJson).toList(),
    );
  }
}

/// The HRMS endpoints the mobile app uses.
///
/// Paths and payloads are copied from HRMS-frontend-internal:
///  - login:            src/utils/authService.ts  (POST /api/auth/login)
///  - sync bundle:      src/services/apiService.ts (GET /api/v1/sync/bundle)
///  - punch in/out:     src/services/apiService.ts (POST /api/v1/attendance/check-in|check-out)
///  - leave apply:      src/components/ess/EssLeaveAbsence.tsx (POST /api/leaves/requests)
///  - approvals:        src/services/hierarchyApprovalService.ts (GET /api/v1/approvals/pending,
///                                                               POST /api/v1/approvals/:id/actions)
class HrmsService {
  HrmsService(this.api);

  final ApiClient api;

  /// Signs in with work email + password. Mirrors the web flow: one endpoint for
  /// staff and employees, a workspace picker when the email belongs to several
  /// companies, and a role-hint retry when the backend asks for one.
  Future<LoginOutcome> login({
    required String email,
    required String password,
    String? tenantSlug,
  }) async {
    final identifier = email.trim().toLowerCase();
    final cleanPassword = password.trim();
    final slug = tenantSlug?.trim() ?? '';

    Future<ApiResult> attempt({String? roleHint}) {
      final body = <String, dynamic>{
        'email': identifier,
        'password': cleanPassword,
        if (slug.isNotEmpty) 'tenantSlug': slug,
      };
      if (roleHint != null) body['role'] = roleHint;
      return api.post('/api/auth/login', body, timeout: const Duration(seconds: 20));
    }

    final first = await attempt();
    final direct = _interpret(first);
    if (direct != null) return direct;

    // Role-hint retry, same rules as authenticateUser() in authService.ts.
    final message = first.error ?? '';
    final hints = <String>[];
    final mentionsAdmin = RegExp('admin', caseSensitive: false).hasMatch(message);
    final mentionsEmployee = RegExp('employee', caseSensitive: false).hasMatch(message);
    if (mentionsAdmin && !mentionsEmployee) {
      hints.add('Admin');
    } else if (mentionsEmployee && !mentionsAdmin) {
      hints.add('Employee');
    } else if (first.statusCode == 400 && RegExp('role', caseSensitive: false).hasMatch(message)) {
      hints.addAll(const ['Employee', 'Admin']);
    } else if (const [400, 401, 403].contains(first.statusCode)) {
      hints.add('Employee');
    }

    ApiResult last = first;
    for (final hint in hints) {
      final retry = await attempt(roleHint: hint);
      final outcome = _interpret(retry);
      if (outcome != null) return outcome;
      last = retry;
    }

    final error = last.error ??
        (last.statusCode == 429
            ? 'Too many sign-in attempts. Please wait a moment and try again.'
            : 'Invalid work email or password. Please check your credentials and try again.');
    return LoginOutcome.failure(error);
  }

  LoginOutcome? _interpret(ApiResult result) {
    final json = result.json;
    if (json['requiresWorkspaceSelection'] == true) {
      final workspaces = asMapList(json['workspaces']).map(WorkspaceChoice.fromJson).toList();
      if (workspaces.isNotEmpty) return LoginOutcome.chooseWorkspace(workspaces);
    }
    if (!result.ok || json['success'] == false) return null;
    final userJson = json['user'];
    final token = asString(json['token']);
    if (userJson is! Map || token.isEmpty) return null;
    final user = AppUser.fromJson(asMap(userJson));
    final tenant = asMap(json['tenant']);
    final resolvedSlug = firstNonEmpty([json['tenantSlug'], tenant['slug'], user.tenantSlug]);
    return LoginOutcome.success(
      token: token,
      user: AppUser(
        id: user.id,
        name: user.name,
        email: user.email,
        role: user.role,
        employeeId: user.employeeId,
        tenantSlug: resolvedSlug.isEmpty ? null : resolvedSlug,
        companyName: firstNonEmpty([tenant['name'], user.companyName]).isEmpty
            ? null
            : firstNonEmpty([tenant['name'], user.companyName]),
        designation: user.designation,
        mustChangePassword: asBool(json['mustChangePassword'], user.mustChangePassword),
      ),
    );
  }

  Future<SyncBundle> fetchBundle(String tenantSlug) async {
    final json = await api.getJson(
      '/api/v1/sync/bundle',
      query: {'tenant': tenantSlug, '_t': DateTime.now().millisecondsSinceEpoch.toString()},
      timeout: const Duration(seconds: 45),
    );
    return SyncBundle.fromJson(json);
  }

  Future<List<PendingApproval>> fetchPendingApprovals() async {
    final json = await api.getJson('/api/v1/approvals/pending', query: {'page': '1', 'limit': '50'});
    final list = json['items'] is List ? json['items'] : unwrapData(json);
    return asMapList(list).map(PendingApproval.fromJson).toList();
  }

  Future<void> punchIn(String employeeId) async {
    await api.postJson('/api/v1/attendance/check-in', {
      'employeeId': employeeId,
      'source': 'WEB_CLOCK',
    });
  }

  Future<void> punchOut(String employeeId) async {
    await api.postJson('/api/v1/attendance/check-out', {'employeeId': employeeId});
  }

  Future<void> applyLeave({
    required String employeeId,
    required String leaveType,
    required String startDate,
    required String endDate,
    required String reason,
    bool isHalfDay = false,
    String? halfDaySession,
  }) async {
    await api.postJson('/api/leaves/requests', {
      'employeeId': employeeId,
      'leaveType': leaveType,
      'startDate': startDate,
      'endDate': endDate,
      'isHalfDay': isHalfDay,
      if (isHalfDay && halfDaySession != null) 'halfDaySession': halfDaySession,
      'reason': reason,
    });
  }

  Future<void> cancelLeave(String requestId) async {
    await api.postJson('/api/leaves/ess/requests/${Uri.encodeComponent(requestId)}/cancel', {
      'reason': 'Cancelled by employee from the mobile app',
    });
  }

  Future<void> actOnApproval(String instanceId, String action, {String? comments}) async {
    await api.postJson('/api/v1/approvals/${Uri.encodeComponent(instanceId)}/actions', {
      'action': action,
      'comments': (comments ?? '').trim().isEmpty ? null : comments!.trim(),
    });
  }
}
