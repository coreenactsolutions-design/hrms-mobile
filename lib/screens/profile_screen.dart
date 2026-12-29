import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/formatters.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final me = state.me;
    final user = state.user;

    return Scaffold(
      appBar: AppBar(title: const Text('My profile')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Center(
            child: Column(
              children: [
                InitialsAvatar(me?.initials ?? '?', radius: 34),
                const SizedBox(height: 10),
                Text(
                  me?.name ?? user?.name ?? 'User',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                if ((me?.designation ?? '').isNotEmpty)
                  Text(me!.designation, style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
              ],
            ),
          ),
          const SizedBox(height: 20),
          if (me != null) ...[
            SectionCard(
              child: Column(
                children: [
                  _Row(label: 'Employee code', value: me.code),
                  _Row(label: 'Email', value: me.email),
                  _Row(label: 'Department', value: me.department),
                  _Row(label: 'Designation', value: me.designation),
                  _Row(label: 'Location', value: me.location),
                  _Row(label: 'Joined', value: formatDate(me.joiningDate)),
                  _Row(label: 'Phone', value: me.phone),
                  _Row(label: 'Status', value: me.status),
                  if ((me.reportingManager ?? '').isNotEmpty)
                    _Row(label: 'Reports to', value: me.reportingManager!),
                ],
              ),
            ),
          ] else
            SectionCard(
              child: Text(
                'No employee record is linked to this login. Ask your HR administrator to link your account to an employee master record.',
                style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
              ),
            ),
          const SizedBox(height: 12),
          if (user != null)
            SectionCard(
              child: Column(
                children: [
                  _Row(label: 'Sign-in email', value: user.email),
                  _Row(label: 'Role', value: user.role),
                  if ((user.companyName ?? '').isNotEmpty)
                    _Row(label: 'Company', value: user.companyName!),
                  if ((user.tenantSlug ?? '').isNotEmpty)
                    _Row(label: 'Workspace', value: user.tenantSlug!),
                ],
              ),
            ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: state.signOut,
            icon: const Icon(Icons.logout),
            label: const Text('Sign out'),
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
            width: 120,
            child: Text(label, style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
          ),
          Expanded(
            child: Text(
              value.trim().isEmpty ? '—' : value,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}
