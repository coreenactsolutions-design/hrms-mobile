import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/formatters.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import 'approvals_screen.dart';
import 'profile_screen.dart';
import 'team_screen.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  Future<void> _signOut(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text('You will need your work email and password to sign in again.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Stay signed in'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await context.read<AppState>().signOut();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final me = state.me;
    final user = state.user;

    return Scaffold(
      appBar: AppBar(title: const Text('More')),
      body: RefreshIndicator(
        onRefresh: state.refresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            SectionCard(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const ProfileScreen()),
              ),
              child: Row(
                children: [
                  InitialsAvatar(me?.initials ?? (user?.name.isNotEmpty ?? false ? user!.name.substring(0, 1).toUpperCase() : '?'), radius: 26),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          me?.name ?? user?.name ?? 'User',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          user?.email ?? '',
                          style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                        ),
                        if ((user?.companyName ?? '').isNotEmpty)
                          Text(
                            '${user!.companyName} · ${user.role}',
                            style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                          ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if ((user?.isManager ?? false) && !state.approvalsUnavailable)
              _MenuTile(
                icon: Icons.approval_outlined,
                title: 'Team approvals',
                subtitle: state.pendingApprovalCount == 0
                    ? 'Nothing waiting'
                    : '${state.pendingApprovalCount} waiting',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const ApprovalsScreen()),
                ),
              ),
            _MenuTile(
              icon: Icons.groups_outlined,
              title: 'My team',
              subtitle: state.directReports.isEmpty
                  ? 'No direct reports'
                  : '${state.directReports.length} direct report${state.directReports.length == 1 ? '' : 's'}',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const TeamScreen()),
              ),
            ),
            _MenuTile(
              icon: Icons.celebration_outlined,
              title: 'Holidays',
              subtitle: state.holidays.isEmpty ? 'No holidays listed' : '${state.holidays.length} this year',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const _HolidaysScreen()),
              ),
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: () => _signOut(context),
              icon: const Icon(Icons.logout),
              label: const Text('Sign out'),
            ),
            const SizedBox(height: 16),
            Text(
              state.lastSyncedAt == null
                  ? 'Not synced yet'
                  : 'Last synced ${formatDate(state.lastSyncedAt!.toIso8601String())} at '
                      '${state.lastSyncedAt!.hour.toString().padLeft(2, '0')}:${state.lastSyncedAt!.minute.toString().padLeft(2, '0')}',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: SectionCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Icon(icon),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text(subtitle, style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }
}

class _HolidaysScreen extends StatelessWidget {
  const _HolidaysScreen();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final holidays = state.holidays;

    return Scaffold(
      appBar: AppBar(title: const Text('Holidays')),
      body: holidays.isEmpty
          ? const EmptyState(
              icon: Icons.celebration_outlined,
              title: 'No holidays listed',
              message: 'Your HR team has not published the holiday calendar yet.',
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              itemCount: holidays.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final holiday = holidays[index];
                return SectionCard(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(holiday.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                            Text(
                              '${formatDate(holiday.date)} · ${holiday.type}',
                              style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
