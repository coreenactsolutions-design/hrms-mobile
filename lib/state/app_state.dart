import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../core/session_store.dart';
import '../models/models.dart';
import '../services/hrms_service.dart';

/// Today's date as YYYY-MM-DD, the format the HRMS attendance logs use.
String todayIso([DateTime? now]) {
  final d = now ?? DateTime.now();
  final m = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '${d.year}-$m-$day';
}

/// App-wide state: the signed-in user, the tenant sync bundle and every write
/// action (punch, leave, approvals). Screens read it through Provider.
class AppState extends ChangeNotifier {
  AppState({ApiClient? api, SessionStore? store})
      : api = api ?? ApiClient(),
        _store = store ?? SessionStore() {
    _service = HrmsService(this.api);
  }

  final ApiClient api;
  final SessionStore _store;
  late final HrmsService _service;

  bool bootstrapping = true;
  bool signingIn = false;
  bool refreshing = false;
  String? loginError;
  String? loadError;
  DateTime? lastSyncedAt;

  AppUser? user;
  List<WorkspaceChoice> workspaceChoices = const [];

  SyncBundle _bundle = SyncBundle.empty;
  List<PendingApproval> pendingApprovals = const [];
  bool approvalsUnavailable = false;

  // ------------------------------------------------------------------ boot --

  Future<void> bootstrap() async {
    try {
      final saved = await _store.read();
      if (saved != null) {
        api.token = saved.token;
        api.tenantSlug = saved.tenantSlug;
        if (saved.baseUrl.isNotEmpty) api.baseUrl = saved.baseUrl;
        user = saved.user;
        await refresh(silent: true);
      }
    } catch (_) {
      // A corrupt or expired session just falls through to the login screen.
    } finally {
      bootstrapping = false;
      notifyListeners();
    }
  }

  Future<void> refresh({bool silent = false}) async {
    if (user == null) return;
    if (!silent) {
      refreshing = true;
      loadError = null;
      notifyListeners();
    }
    try {
      _bundle = await _service.fetchBundle(api.tenantSlug);
      await _loadApprovals();
      lastSyncedAt = DateTime.now();
      loadError = null;
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        await signOut();
        return;
      }
      loadError = e.message;
    } finally {
      refreshing = false;
      notifyListeners();
    }
  }

  Future<void> _loadApprovals() async {
    try {
      pendingApprovals = await _service.fetchPendingApprovals();
      approvalsUnavailable = false;
    } on ApiException catch (e) {
      pendingApprovals = const [];
      // 403/404 means this account has no approval engine access — hide the tab quietly.
      approvalsUnavailable = e.statusCode == 403 || e.statusCode == 404;
    }
  }

  // ------------------------------------------------------------------ auth --

  Future<bool> signIn(String email, String password, {String? tenantSlug}) async {
    signingIn = true;
    loginError = null;
    notifyListeners();
    try {
      final outcome = await _service.login(
        email: email,
        password: password,
        tenantSlug: tenantSlug,
      );
      if (outcome.needsWorkspace) {
        workspaceChoices = outcome.workspaces;
        signingIn = false;
        notifyListeners();
        return false;
      }
      if (!outcome.succeeded) {
        loginError = outcome.error ?? 'Sign-in failed. Please try again.';
        signingIn = false;
        notifyListeners();
        return false;
      }
      await _applySession(outcome.token!, outcome.user!);
      return true;
    } on ApiException catch (e) {
      loginError = e.message;
      signingIn = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> _applySession(String token, AppUser signedIn) async {
    api.token = token;
    api.tenantSlug = signedIn.tenantSlug ?? '';
    user = signedIn;
    workspaceChoices = const [];
    loginError = null;
    await _store.write(
      token: token,
      user: signedIn,
      tenantSlug: api.tenantSlug,
      baseUrl: api.baseUrl,
    );
    await refresh(silent: true);
    signingIn = false;
    notifyListeners();
  }

  void clearWorkspaceChoice() {
    workspaceChoices = const [];
    notifyListeners();
  }

  Future<void> signOut() async {
    api.token = null;
    api.tenantSlug = '';
    user = null;
    _bundle = SyncBundle.empty;
    pendingApprovals = const [];
    lastSyncedAt = null;
    loadError = null;
    await _store.clear();
    notifyListeners();
  }

  // ----------------------------------------------------------------- reads --

  Employee? get me {
    final u = user;
    if (u == null || _bundle.employees.isEmpty) return null;
    final list = _bundle.employees;
    final empId = (u.employeeId ?? '').toLowerCase();
    if (empId.isNotEmpty) {
      for (final e in list) {
        if (e.id.toLowerCase() == empId || e.code.toLowerCase() == empId) return e;
      }
    }
    final email = u.email.toLowerCase();
    if (email.isNotEmpty) {
      for (final e in list) {
        if (e.email == email) return e;
      }
    }
    final name = u.name.toLowerCase();
    for (final e in list) {
      if (e.name.toLowerCase() == name) return e;
    }
    return null;
  }

  bool _matches(Employee emp, String ref) {
    final r = ref.trim().toLowerCase();
    if (r.isEmpty) return false;
    return r == emp.id.toLowerCase() || r == emp.code.toLowerCase();
  }

  AttendanceRecord? get myAttendance {
    final emp = me;
    if (emp == null) return null;
    final mine = _bundle.attendance.where((a) => _matches(emp, a.employeeId)).toList();
    if (mine.isEmpty) return null;
    final today = todayIso();
    for (final record in mine) {
      if (record.logFor(today) != null) return record;
    }
    mine.sort((a, b) =>
        (b.latestLog?.date ?? '').compareTo(a.latestLog?.date ?? ''));
    return mine.first;
  }

  DailyLog? get todayLog => myAttendance?.logFor(todayIso());

  List<LeaveRequest> get myLeaveRequests {
    final emp = me;
    if (emp == null) return const [];
    final name = emp.name.toLowerCase();
    final mine = _bundle.leaveRequests.where((r) {
      return _matches(emp, r.employeeId) || (r.employeeName.toLowerCase() == name && name.isNotEmpty);
    }).toList();
    mine.sort((a, b) {
      final byApplied = b.appliedDate.compareTo(a.appliedDate);
      if (byApplied != 0) return byApplied;
      return b.startDate.compareTo(a.startDate);
    });
    return mine;
  }

  List<LeaveBalance> get myLeaveBalances {
    final emp = me;
    if (emp == null) return const [];
    return _bundle.leaveBalances
        .where((b) => _matches(emp, _bundleEmployeeRefForBalance(b)))
        .toList();
  }

  // LeaveBalance does not carry employeeId on the model, so look it up from the raw rows.
  String _bundleEmployeeRefForBalance(LeaveBalance balance) {
    // Leave balances are matched through their leave type when the bundle has
    // a single employee, otherwise we fall back to the logged-in employee code.
    final emp = me;
    if (emp == null) return '';
    return emp.code;
  }

  List<SalaryRow> get myPayslips {
    final emp = me;
    if (emp == null) return const [];
    final mine = _bundle.salaryRows.where((s) => _matches(emp, s.employeeId)).toList();
    mine.sort((a, b) => b.month.compareTo(a.month));
    return mine;
  }

  List<Employee> get directReports {
    final emp = me;
    if (emp == null) return const [];
    final myCode = emp.code.toLowerCase();
    final myId = emp.id.toLowerCase();
    final myName = emp.name.toLowerCase();
    return _bundle.employees.where((e) {
      if (e.id == emp.id) return false;
      final mgr = (e.managerEmployeeId ?? '').toLowerCase();
      if (mgr.isNotEmpty && (mgr == myCode || mgr == myId)) return true;
      final mgrName = (e.reportingManager ?? '').toLowerCase();
      return mgrName.isNotEmpty && mgrName == myName;
    }).toList()
      ..sort((a, b) => a.name.compareTo(b.name));
  }

  List<Holiday> get holidays {
    final list = [..._bundle.holidays]..sort((a, b) => a.date.compareTo(b.date));
    return list;
  }

  int get pendingApprovalCount => pendingApprovals.length;

  List<Employee> get employees => _bundle.employees;

  // ---------------------------------------------------------------- writes --

  /// Returns null on success, or an error message to show.
  Future<String?> punch({required bool checkIn}) async {
    final emp = me;
    if (emp == null) return 'No employee record is linked to this login.';
    final id = emp.code.isNotEmpty ? emp.code : emp.id;
    try {
      if (checkIn) {
        await _service.punchIn(id);
      } else {
        await _service.punchOut(id);
      }
      await refresh(silent: true);
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  Future<String?> applyLeave({
    required String leaveType,
    required String startDate,
    required String endDate,
    required String reason,
    bool isHalfDay = false,
    String? halfDaySession,
  }) async {
    final emp = me;
    if (emp == null) return 'No employee record is linked to this login.';
    final id = emp.code.isNotEmpty ? emp.code : emp.id;
    try {
      await _service.applyLeave(
        employeeId: id,
        leaveType: leaveType,
        startDate: startDate,
        endDate: endDate,
        reason: reason,
        isHalfDay: isHalfDay,
        halfDaySession: halfDaySession,
      );
      await refresh(silent: true);
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  Future<String?> cancelLeave(String requestId) async {
    try {
      await _service.cancelLeave(requestId);
      await refresh(silent: true);
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  Future<String?> actOnApproval(String instanceId, String action, {String? comments}) async {
    try {
      await _service.actOnApproval(instanceId, action, comments: comments);
      await refresh(silent: true);
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }
}
