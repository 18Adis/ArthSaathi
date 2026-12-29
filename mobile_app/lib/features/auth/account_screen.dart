// Arth Saathi account data integration v1
import 'account_data_screen.dart';

import 'package:material_ui/material_ui.dart';

import '../../core/services/auth_service.dart';
import '../../core/widgets/saathi_widgets.dart';
import '../../l10n/chat_copy.dart';
import '../../l10n/generated/app_localizations.dart';

class AccountScreen extends StatefulWidget {
  final Future<void> Function(String) onLanguageChanged;
  final Future<void> Function(Map<String, bool>) onAccessibilityChanged;
  final bool startup;
  const AccountScreen({
    super.key,
    required this.onLanguageChanged,
    required this.onAccessibilityChanged,
    this.startup = false,
  });

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _registering = false;
  bool _busy = false;
  bool _hidePassword = true;
  AuthFailure? _error;

  AppLocalizations get l => AppLocalizations.of(context);

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _switchMode(bool registering) {
    _password.clear();
    _confirm.clear();
    setState(() {
      _registering = registering;
      _hidePassword = true;
      _error = null;
    });
  }

  Future<void> _submit() async {
    if (_busy || !(_form.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_registering) {
        await AuthService.register(
          name: _name.text.trim(),
          email: _email.text.trim(),
          password: _password.text,
        );
        if (!mounted) return;
        _switchMode(false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.authRegistered)));
      } else {
        await AuthService.signIn(
          email: _email.text.trim(),
          password: _password.text,
        );
        if (!mounted) return;
        _password.clear();
        _confirm.clear();
      }
    } on AuthException catch (error) {
      if (mounted) setState(() => _error = error.failure);
    } catch (_) {
      if (mounted) setState(() => _error = AuthFailure.request);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _errorMessage(AuthFailure error) {
    switch (error) {
      case AuthFailure.credentials:
        return l.authInvalidCredentials;
      case AuthFailure.registration:
        return l.authRegisterError;
      case AuthFailure.network:
        return l.authNetworkError;
      case AuthFailure.request:
        return l.authRequestError;
    }
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) return l.authRequired;
    final length = value.runes.length;
    if (length > 128 || (_registering && length < 12)) {
      return l.authPasswordHint;
    }
    return null;
  }

  Widget _formView() {
    final colors = Theme.of(context).colorScheme;
    return AutofillGroup(
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _registering ? l.authCreateAccount : l.authSignIn,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 12),
            if (widget.startup)
              Text(l.onboardSubtitle)
            else
              Text(l.authGuestInfo),
            const SizedBox(height: 24),
            if (_registering) ...[
              TextFormField(
                controller: _name,
                enabled: !_busy,
                autofillHints: const [AutofillHints.name],
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: l.authName,
                  border: const OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return l.authRequired;
                  }
                  if (value.trim().runes.length > 100) return l.authNameTooLong;
                  return null;
                },
              ),
              const SizedBox(height: 16),
            ],
            TextFormField(
              controller: _email,
              enabled: !_busy,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autocorrect: false,
              autofillHints: const [AutofillHints.email],
              decoration: InputDecoration(
                labelText: l.authEmail,
                border: const OutlineInputBorder(),
              ),
              validator: (value) {
                final email = value?.trim() ?? '';
                if (email.isEmpty) return l.authRequired;
                if (email.length > 254 ||
                    !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
                  return l.authInvalidEmail;
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _password,
              enabled: !_busy,
              obscureText: _hidePassword,
              autocorrect: false,
              enableSuggestions: false,
              autofillHints: _registering
                  ? const [AutofillHints.newPassword]
                  : const [AutofillHints.password],
              textInputAction: _registering
                  ? TextInputAction.next
                  : TextInputAction.done,
              onFieldSubmitted: (_) {
                if (!_registering) _submit();
              },
              decoration: InputDecoration(
                labelText: l.authPassword,
                helperText: _registering ? l.authPasswordHint : null,
                helperMaxLines: 3,
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  tooltip: _hidePassword
                      ? l.authShowPassword
                      : l.authHidePassword,
                  onPressed: _busy
                      ? null
                      : () => setState(() => _hidePassword = !_hidePassword),
                  icon: Icon(
                    _hidePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
              validator: _validatePassword,
            ),
            if (_registering) ...[
              const SizedBox(height: 16),
              TextFormField(
                controller: _confirm,
                enabled: !_busy,
                obscureText: _hidePassword,
                autocorrect: false,
                enableSuggestions: false,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  labelText: l.authConfirmPassword,
                  border: const OutlineInputBorder(),
                ),
                validator: (value) =>
                    value != _password.text ? l.authMismatch : null,
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 16),
              Semantics(
                liveRegion: true,
                child: Text(
                  _errorMessage(_error!),
                  style: TextStyle(color: colors.error),
                ),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 52),
                backgroundColor: colors.secondary,
                foregroundColor: colors.onSecondary,
              ),
              onPressed: _busy ? null : _submit,
              child: Text(
                _busy
                    ? l.authProcessing
                    : (_registering ? l.authCreateAccount : l.authSignIn),
                textAlign: TextAlign.center,
              ),
            ),
            if (_busy) ...[
              const SizedBox(height: 12),
              const LinearProgressIndicator(),
            ],
            const SizedBox(height: 8),
            TextButton(
              onPressed: _busy ? null : () => _switchMode(!_registering),
              child: Text(
                _registering ? l.authExistingAccount : l.authNewAccount,
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _profileView(AuthSession session) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.authSignedIn, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 20),
        Icon(
          Icons.account_circle_outlined,
          size: 68,
          color: Theme.of(context).colorScheme.primary,
        ),
        const SizedBox(height: 12),
        Text(
          session.profile.name,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 8),
        Text(session.profile.email, textAlign: TextAlign.center),
        const SizedBox(height: 24),
        Text(l.authSessionInfo),
        const SizedBox(height: 24),
        FilledButton.icon(
          icon: const Icon(Icons.settings_outlined),
          label: Text(l.accountDataTitle),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => AccountDataScreen(
                onLanguageChanged: widget.onLanguageChanged,
                onAccessibilityChanged: widget.onAccessibilityChanged,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          icon: const Icon(Icons.logout),
          label: Text(l.authSignOut),
          onPressed: AuthService.signOut,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final language = '${Localizations.localeOf(context).languageCode}-IN';
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !widget.startup,
        title: widget.startup
            ? const Row(
                children: [
                  SaathiMark(),
                  SizedBox(width: 8),
                  Flexible(child: Text('Arth Saathi')),
                ],
              )
            : Text(l.authAccount),
        actions: widget.startup
            ? [
                PopupMenuButton<String>(
                  tooltip: l.changeLanguage,
                  initialValue: language,
                  enabled: !_busy,
                  onSelected: (value) async {
                    try {
                      await widget.onLanguageChanged(value);
                    } catch (_) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(l.saveLanguageError)),
                        );
                      }
                    }
                  },
                  itemBuilder: (_) => [
                    for (final entry in ChatCopy.languages.entries)
                      PopupMenuItem(value: entry.key, child: Text(entry.value)),
                  ],
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.language, size: 18),
                        const SizedBox(width: 6),
                        Text(ChatCopy.languages[language] ?? 'English'),
                        const Icon(Icons.keyboard_arrow_down, size: 18),
                      ],
                    ),
                  ),
                ),
              ]
            : null,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: ValueListenableBuilder<AuthSession?>(
                valueListenable: AuthService.session,
                builder: (context, session, _) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (widget.startup) ...[
                      const SizedBox(height: 18),
                      Center(
                        child: SaathiMark(
                          size: 54,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Arth Saathi',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineLarge,
                      ),
                      const SizedBox(height: 24),
                    ],
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: session == null
                            ? _formView()
                            : _profileView(session),
                      ),
                    ),
                    if (!widget.startup) ...[
                      const SizedBox(height: 12),
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () => Navigator.of(context).pop(),
                        child: Text(l.authGoHome),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
