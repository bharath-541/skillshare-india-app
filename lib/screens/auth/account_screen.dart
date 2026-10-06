import 'package:flutter/material.dart';

import '../../providers/app_provider.dart';
import '../../config/theme.dart';

Future<void> showAccount(BuildContext context, AppStore store) =>
    showDialog<void>(
      context: context,
      builder: (_) => AccountDialog(store: store),
    );

class AccountDialog extends StatefulWidget {
  final AppStore store;
  const AccountDialog({super.key, required this.store});
  @override
  State<AccountDialog> createState() => _AccountDialogState();
}

class _AccountDialogState extends State<AccountDialog> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController(),
      email = TextEditingController(),
      password = TextEditingController();
  bool signup = false, obscure = true;
  String? error;
  @override
  void dispose() {
    name.dispose();
    email.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.store,
    builder: (context, _) {
      final s = widget.store;
      return AlertDialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        title: Text(
          s.signedIn
              ? 'Your account'
              : signup
              ? 'Join your creative community'
              : 'Welcome back',
        ),
        content: SizedBox(
          width: 380,
          child: SingleChildScrollView(
            child: s.signedIn
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.user?['name'] ?? 'Local test account',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(s.user?['email'] ?? ''),
                      const SizedBox(height: 16),
                      const Text(
                        'Your progress, projects and bookings are saved to your account.',
                      ),
                    ],
                  )
                : Form(
                    key: form,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (signup) ...[
                          TextFormField(
                            controller: name,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                              labelText: 'Your name',
                            ),
                            validator: (v) => (v?.trim().length ?? 0) < 2
                                ? 'Enter your name.'
                                : null,
                          ),
                          const SizedBox(height: 16),
                        ],
                        TextFormField(
                          controller: email,
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.email],
                          decoration: const InputDecoration(
                            labelText: 'Email address',
                          ),
                          validator: (v) =>
                              RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                                  .hasMatch(v?.trim() ?? '')
                              ? null
                              : 'Enter a valid email.',
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: password,
                          obscureText: obscure,
                          autofillHints: [
                            signup
                                ? AutofillHints.newPassword
                                : AutofillHints.password,
                          ],
                          decoration: InputDecoration(
                            labelText: 'Password',
                            helperText: 'At least 10 characters',
                            suffixIcon: IconButton(
                              tooltip: obscure
                                  ? 'Show password'
                                  : 'Hide password',
                              onPressed: () =>
                                  setState(() => obscure = !obscure),
                              icon: Icon(
                                obscure
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                            ),
                          ),
                          validator: (v) => (v?.length ?? 0) < 10
                              ? 'Use at least 10 characters.'
                              : null,
                        ),
                        if (error != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 16),
                            child: Text(
                              error!,
                              style: const TextStyle(color: Colors.red),
                            ),
                          ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: s.busy
                              ? null
                              : () => setState(() {
                                  signup = !signup;
                                  error = null;
                                }),
                          child: Text(
                            signup
                                ? 'Already a member? Sign in'
                                : 'New here? Create an account',
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: s.busy ? null : () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          FilledButton(
            onPressed: s.busy
                ? null
                : () async {
                    if (s.signedIn) {
                      if (await s.logout() && context.mounted) {
                        Navigator.pop(context);
                      }
                    } else {
                      if (!form.currentState!.validate()) return;
                      final ok = await s.authenticate(
                        email.text,
                        password.text,
                        name: signup ? name.text : null,
                      );
                      if (!mounted) return;
                      if (ok) {
                        if (context.mounted) Navigator.pop(context);
                      } else {
                        setState(() => error = s.persistenceError);
                      }
                    }
                  },
            child: s.busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: ink,
                    ),
                  )
                : Text(
                    s.signedIn
                        ? 'Sign out'
                        : signup
                        ? 'Create account'
                        : 'Sign in',
                  ),
          ),
        ],
      );
    },
  );
}
