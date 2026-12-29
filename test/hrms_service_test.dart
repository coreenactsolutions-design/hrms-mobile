import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:hrms_mobile/core/api_client.dart';
import 'package:hrms_mobile/services/hrms_service.dart';

ApiClient _client(MockClient mock, {String? token, String slug = 'acme'}) {
  final api = ApiClient(httpClient: mock, baseUrl: 'https://hrms.test');
  api.token = token;
  api.tenantSlug = slug;
  return api;
}

http.Response _json(Map<String, dynamic> body, [int status = 200]) =>
    http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json'});

void main() {
  group('login', () {
    test('success stores the token, user and tenant slug', () async {
      final service = HrmsService(_client(MockClient((request) async {
        expect(request.url.path, '/api/auth/login');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['email'], 'asha@acme.com');
        return _json({
          'success': true,
          'token': 'jwt-1',
          'user': {'id': 'u1', 'name': 'Asha Rao', 'email': 'asha@acme.com', 'role': 'Employee'},
          'tenant': {'slug': 'acme', 'name': 'Acme Pvt Ltd'},
        });
      })));

      final outcome = await service.login(email: 'Asha@Acme.com ', password: ' secret ');
      expect(outcome.succeeded, isTrue);
      expect(outcome.token, 'jwt-1');
      expect(outcome.user!.name, 'Asha Rao');
      expect(outcome.user!.tenantSlug, 'acme');
      expect(outcome.user!.companyName, 'Acme Pvt Ltd');
    });

    test('asks for a workspace when the email belongs to several companies', () async {
      final service = HrmsService(_client(MockClient((request) async {
        return _json({
          'requiresWorkspaceSelection': true,
          'workspaces': [
            {'name': 'Acme Pvt Ltd', 'slug': 'acme', 'domain': 'acme.com'},
            {'name': 'Acme Labs', 'slug': 'acme-labs'},
          ],
        });
      })));

      final outcome = await service.login(email: 'asha@acme.com', password: 'secret');
      expect(outcome.succeeded, isFalse);
      expect(outcome.needsWorkspace, isTrue);
      expect(outcome.workspaces.map((w) => w.slug), ['acme', 'acme-labs']);
    });

    test('sends the chosen tenant slug on the second attempt', () async {
      final seen = <Map<String, dynamic>>[];
      final service = HrmsService(_client(MockClient((request) async {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        seen.add(body);
        if (body['tenantSlug'] == 'acme-labs') {
          return _json({
            'success': true,
            'token': 'jwt-2',
            'user': {'id': 'u1', 'name': 'Asha Rao', 'email': 'asha@acme.com', 'role': 'Employee'},
            'tenantSlug': 'acme-labs',
          });
        }
        return _json({'error': 'Invalid credentials'}, 401);
      })));

      final outcome = await service.login(email: 'asha@acme.com', password: 'secret', tenantSlug: 'acme-labs');
      expect(outcome.succeeded, isTrue);
      expect(outcome.user!.tenantSlug, 'acme-labs');
      expect(seen.single['tenantSlug'], 'acme-labs');
    });

    test('surfaces the backend error on bad credentials', () async {
      final service = HrmsService(_client(MockClient((request) async {
        return _json({'error': 'Invalid work email or password.'}, 401);
      })));

      final outcome = await service.login(email: 'asha@acme.com', password: 'wrong');
      expect(outcome.succeeded, isFalse);
      expect(outcome.error, 'Invalid work email or password.');
    });

    test('retries with an Employee role hint when the backend asks for a role', () async {
      final roles = <String?>[];
      final service = HrmsService(_client(MockClient((request) async {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        roles.add(body['role'] as String?);
        if (body['role'] == 'Employee') {
          return _json({
            'success': true,
            'token': 'jwt-3',
            'user': {'id': 'u1', 'name': 'Asha Rao', 'email': 'asha@acme.com', 'role': 'Employee'},
          });
        }
        return _json({'error': 'Please choose whether this is an Employee or Admin login'}, 400);
      })));

      final outcome = await service.login(email: 'asha@acme.com', password: 'secret');
      expect(outcome.succeeded, isTrue);
      expect(roles, [null, 'Employee']);
    });
  });

  group('data calls', () {
    test('sync bundle parses employees, attendance, leaves, payslips and holidays', () async {
      final service = HrmsService(_client(MockClient((request) async {
        expect(request.url.path, '/api/v1/sync/bundle');
        expect(request.url.queryParameters['tenant'], 'acme');
        expect(request.headers['X-Tenant-Slug'], 'acme');
        expect(request.headers['Authorization'], 'Bearer tok');
        return _json({
          'success': true,
          'data': {
            'employees': [
              {'id': 'e1', 'employeeCode': 'COR00001', 'name': 'Asha Rao', 'email': 'asha@acme.com'}
            ],
            'attendance': [
              {'employeeId': 'COR00001', 'presentDays': 18, 'dailyLogs': []}
            ],
            'leaveRequests': [
              {'id': 'LV-1', 'employeeId': 'COR00001', 'leaveType': 'EL', 'status': 'Pending', 'days': 2}
            ],
            'leaveBalances': [
              {'employeeId': 'COR00001', 'leaveType': 'EL', 'closing': 10}
            ],
            'salaryRows': [
              {'employeeId': 'COR00001', 'salaryMonth': '2026-11', 'netPayableSalary': 50000, 'status': 'Paid'}
            ],
            'holidays': [
              {'name': 'Republic Day', 'date': '2027-01-26'}
            ],
          },
        });
      }), token: 'tok'));

      final bundle = await service.fetchBundle('acme');
      expect(bundle.employees.single.code, 'COR00001');
      expect(bundle.attendance.single.presentDays, 18);
      expect(bundle.leaveRequests.single.status, 'Pending');
      expect(bundle.leaveBalances.single.available, 10);
      expect(bundle.salaryRows.single.net, 50000);
      expect(bundle.holidays.single.name, 'Republic Day');
    });

    test('punch in posts employeeId and source to the check-in endpoint', () async {
      late http.Request captured;
      final service = HrmsService(_client(MockClient((request) async {
        captured = request;
        return _json({'success': true});
      }), token: 'tok'));

      await service.punchIn('COR00001');
      expect(captured.url.path, '/api/v1/attendance/check-in');
      final body = jsonDecode(captured.body) as Map<String, dynamic>;
      expect(body['employeeId'], 'COR00001');
      expect(body['source'], 'WEB_CLOCK');
    });

    test('apply leave posts the leave payload', () async {
      late http.Request captured;
      final service = HrmsService(_client(MockClient((request) async {
        captured = request;
        return _json({'success': true});
      }), token: 'tok'));

      await service.applyLeave(
        employeeId: 'COR00001',
        leaveType: 'EL',
        startDate: '2026-12-30',
        endDate: '2026-12-31',
        reason: 'Family function',
      );
      expect(captured.url.path, '/api/leaves/requests');
      final body = jsonDecode(captured.body) as Map<String, dynamic>;
      expect(body['leaveType'], 'EL');
      expect(body['startDate'], '2026-12-30');
      expect(body['endDate'], '2026-12-31');
      expect(body['isHalfDay'], isFalse);
    });

    test('approval action posts action and comments', () async {
      late http.Request captured;
      final service = HrmsService(_client(MockClient((request) async {
        captured = request;
        return _json({'success': true});
      }), token: 'tok'));

      await service.actOnApproval('inst-1', 'APPROVE', comments: ' Looks fine ');
      expect(captured.url.path, '/api/v1/approvals/inst-1/actions');
      final body = jsonDecode(captured.body) as Map<String, dynamic>;
      expect(body['action'], 'APPROVE');
      expect(body['comments'], 'Looks fine');
    });

    test('pending approvals reads the items list', () async {
      final service = HrmsService(_client(MockClient((request) async {
        expect(request.url.path, '/api/v1/approvals/pending');
        return _json({
          'items': [
            {
              'instanceId': 'inst-1',
              'moduleCode': 'LEAVE',
              'transactionType': 'LEAVE_REQUEST',
              'requesterName': 'Asha Rao',
              'submittedAt': '2026-12-28',
              'canAct': true,
            }
          ],
        });
      }), token: 'tok'));

      final pending = await service.fetchPendingApprovals();
      expect(pending.single.instanceId, 'inst-1');
    });

    test('a 401 surfaces as ApiException with statusCode 401', () async {
      final service = HrmsService(_client(MockClient((request) async {
        return _json({'error': 'Session revoked'}, 401);
      }), token: 'tok'));

      await expectLater(
        service.fetchBundle('acme'),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 401)),
      );
    });
  });
}
