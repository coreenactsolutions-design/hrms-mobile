import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  final TextEditingController _workspace = TextEditingController();
  bool _obscure = true;
  bool _showWorkspaceField = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _workspace.dispose();
    super.dispose();
  }

  Future<void> _submit({String? tenantSlug}) async {
    FocusScope.of(context).unfocus();
    final state = context.read<AppState>();
    await state.signIn(_email.text, _password.text, tenantSlug: tenantSlug);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final busy = state.signingIn;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: kBrandBlue,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Icon(Icons.apartment_rounded, color: Colors.white, size: 32),
                  ),
                  const SizedBox(height: 20),
                  const Text('Sign in', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Text(
                    'Use your work email and password to open emflo HRMS.',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                  ),
                  const SizedBox(height: 28),
                  if (state.workspaceChoices.isNotEmpty)
                    _WorkspacePicker(
                      workspaces: state.workspaceChoices,
                      busy: busy,
                      onPick: (slug) => _submit(tenantSlug: slug),
                      onBack: state.clearWorkspaceChoice,
                    )
                  else ...[
                    TextField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autocorrect: false,
                      decoration: const InputDecoration(
                        labelText: 'Work email',
                        prefixIcon: Icon(Icons.mail_outline),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _password,
                      obscureText: _obscure,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _submit(tenantSlug: _showWorkspaceField ? _workspace.text : null),
                      decoration: InputDecoration(
                        labelText: 'Password',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          onPressed: () => setState(() => _obscure = !_obscure),
                          icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                        ),
                      ),
                    ),
                    if (_showWorkspaceField) ...[
                      const SizedBox(height: 14),
                      TextField(
                        controller: _workspace,
                        autocorrect: false,
                        decoration: const InputDecoration(
                          labelText: 'Company code (optional)',
                          prefixIcon: Icon(Icons.business_outlined),
                          helperText: 'Only needed if your email belongs to more than one company.',
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: busy
                            ? null
                            : () => setState(() => _showWorkspaceField = !_showWorkspaceField),
                        child: Text(_showWorkspaceField ? 'Hide company code' : 'Use a company code'),
                      ),
                    ),
                    if (state.loginError != null) ...[
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFBE3E1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          state.loginError!,
                          style: const TextStyle(color: Color(0xFFB3261E), fontSize: 13),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    const SizedBox(height: 8),
                    FilledButton(
                      onPressed: busy
                          ? null
                          : () => _submit(tenantSlug: _showWorkspaceField ? _workspace.text : null),
                      child: busy
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                            )
                          : const Text('Sign in'),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Protected sign-in · emflo HRMS',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WorkspacePicker extends StatelessWidget {
  const _WorkspacePicker({
    required this.workspaces,
    required this.busy,
    required this.onPick,
    required this.onBack,
  });

  final List<WorkspaceChoice> workspaces;
  final bool busy;
  final ValueChanged<String> onPick;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Choose a workspace',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text(
          'This email is linked to more than one company.',
          style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
        ),
        const SizedBox(height: 16),
        for (final workspace in workspaces) ...[
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: const Icon(Icons.business_rounded),
              title: Text(workspace.name),
              subtitle: workspace.domain == null ? null : Text(workspace.domain!),
              trailing: const Icon(Icons.chevron_right),
              onTap: busy ? null : () => onPick(workspace.slug),
            ),
          ),
        ],
        const SizedBox(height: 4),
        TextButton(
          onPressed: busy ? null : onBack,
          child: const Text('Use a different email'),
        ),
      ],
    );
  }
}
