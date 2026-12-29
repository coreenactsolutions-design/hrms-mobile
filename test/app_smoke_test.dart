import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:hrms_mobile/app.dart';
import 'package:hrms_mobile/core/api_client.dart';
import 'package:hrms_mobile/core/session_store.dart';
import 'package:hrms_mobile/state/app_state.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response _json(Map<String, dynamic> body) =>
    http.Response(jsonEncode(body), 200, headers: {'content-type': 'application/json'});

void main() {
  testWidgets('sign in loads the dashboard with today attendance and balance', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final today = todayIso();

    final client = MockClient((request) async {
      switch (request.url.path) {
        case '/api/auth/login':
          return _json({
            'success': true,
            'token': 'jwt-1',
            'user': {
              'id': 'u1',
              'name': 'Asha Rao',
              'email': 'asha@acme.com',
              'role': 'Employee',
              'employeeId': 'COR00042',
            },
            'tenant': {'slug': 'acme', 'name': 'Acme Pvt Ltd'},
          });
        case '/api/v1/sync/bundle':
          return _json({
            'success': true,
            'data': {
              'employees': [
                {
                  'id': 'e1',
                  'employeeCode': 'COR00042',
                  'name': 'Asha Rao',
                  'email': 'asha@acme.com',
                  'department': 'Finance',
                  'designation': 'Analyst',
                }
              ],
              'attendance': [
                {
                  'employeeId': 'COR00042',
                  'presentDays': 18,
                  'payableDays': 20,
                  'dailyLogs': [
                    {'date': today, 'status': 'Present', 'inTime': '09:12'}
                  ],
                }
              ],
              'leaveBalances': [
                {'employeeId': 'COR00042', 'leaveType': 'EL', 'closing': 13}
              ],
              'salaryRows': [
                {
                  'employeeId': 'COR00042',
                  'employeeName': 'Asha Rao',
                  'salaryMonth': '2026-11',
                  'grossSalary': 60000,
                  'totalDeduction': 3000,
                  'netPayableSalary': 57000,
                  'status': 'Paid',
                }
              ],
              'holidays': [
                {'name': 'Republic Day', 'date': '2027-01-26'}
              ],
            },
          });
        case '/api/v1/approvals/pending':
          return _json({'items': []});
        default:
          return _json({'success': true});
      }
    });

    final state = AppState(
      api: ApiClient(httpClient: client, baseUrl: 'https://hrms.test'),
      store: SessionStore(),
    )..bootstrapping = false;

    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: const HrmsApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sign in'), findsWidgets);

    await tester.enterText(find.byType(TextField).at(0), 'asha@acme.com');
    await tester.enterText(find.byType(TextField).at(1), 'secret');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();

    expect(state.user?.name, 'Asha Rao');
    expect(find.textContaining('Asha'), findsWidgets);
    expect(find.text('Check out'), findsWidgets);
    expect(find.text('13'), findsOneWidget);
  });
}
