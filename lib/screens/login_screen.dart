import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../utils/app_theme.dart';
import '../widgets/auth_widgets.dart';
import 'signup_screen.dart';

/// Email and password login. After a successful login the app's AuthGate
/// (in main.dart) notices and shows Home by itself.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.authService, this.onLoggedIn});

  final AuthService authService;
  final VoidCallback? onLoggedIn; // optional extra step after login

  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  /// Null when [value] is a valid email, otherwise the error to show.
  static String? validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Please enter your email';
    if (!_emailPattern.hasMatch(email)) return 'Please enter a valid email';
    return null;
  }

  /// Null when [value] is an acceptable password (Firebase needs 6+ chars).
  static String? validatePassword(String? value) {
    final password = value ?? '';
    if (password.isEmpty) return 'Please enter your password';
    if (password.length < 6) return 'Password must be at least 6 characters';
    return null;
  }

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscure = true; // password hidden?
  bool _loading = false; // Login button spinner
  bool _sendingReset = false; // "Forgot password?" in progress
  String? _error; // red message above the button

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);
    try {
      await widget.authService.signIn(
        email: _emailController.text,
        password: _passwordController.text,
      );
      if (!mounted) return;
      widget.onLoggedIn?.call();
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Sends a password reset email to the address typed in the email field.
  Future<void> _forgotPassword() async {
    final email = _emailController.text.trim();
    final problem = LoginScreen.validateEmail(email);
    if (problem != null) {
      setState(
        () => _error =
            'Type your email above, then tap '
            '"Forgot password?" again.',
      );
      return;
    }

    setState(() {
      _error = null;
      _sendingReset = true;
    });
    final messenger = ScaffoldMessenger.of(context);
    try {
      await widget.authService.sendPasswordReset(email);
      messenger.showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.success,
          content: Text(
            'If an account exists for $email, a reset link is on its way. '
            'Check your inbox and spam folder.',
          ),
        ),
      );
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _sendingReset = false);
    }
  }

  void _openSignUp() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SignupScreen(authService: widget.authService),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            const AuthHeader(
              icon: Icons.local_fire_department_rounded,
              title: 'Welcome back',
              subtitle: 'Log in to keep your streak going',
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: FormCard(child: _buildForm()),
              ),
            ),
            _buildSignUpLink(),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildForm() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            key: const Key('emailField'),
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Email',
              prefixIcon: Icon(
                Icons.mail_outline_rounded,
                color: AppTheme.primary,
              ),
            ),
            validator: LoginScreen.validateEmail,
          ),
          const SizedBox(height: 16),
          TextFormField(
            key: const Key('passwordField'),
            controller: _passwordController,
            obscureText: _obscure,
            autofillHints: const [AutofillHints.password],
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _login(),
            decoration: InputDecoration(
              labelText: 'Password',
              prefixIcon: const Icon(
                Icons.lock_outline_rounded,
                color: AppTheme.primary,
              ),
              // Eye button: show or hide the password.
              suffixIcon: IconButton(
                tooltip: _obscure ? 'Show password' : 'Hide password',
                icon: Icon(
                  _obscure
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: AppTheme.mutedOf(context),
                ),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
            validator: LoginScreen.validatePassword,
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _sendingReset ? null : _forgotPassword,
              child: Text(
                _sendingReset ? 'Sending...' : 'Forgot password?',
                style: const TextStyle(
                  color: AppTheme.primaryDark,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          if (_error != null) ...[
            ErrorBox(_error!),
            const SizedBox(height: 16),
          ],
          GradientButton(label: 'Log In', loading: _loading, onPressed: _login),
        ],
      ),
    );
  }

  Widget _buildSignUpLink() {
    // Wrap moves the link to a new line on narrow screens.
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          "Don't have an account?",
          style: TextStyle(color: AppTheme.mutedOf(context), fontSize: 15),
        ),
        TextButton(
          onPressed: _openSignUp,
          child: const Text(
            'Sign Up',
            style: TextStyle(
              color: AppTheme.secondary,
              fontWeight: FontWeight.w800,
              fontSize: 15,
            ),
          ),
        ),
      ],
    );
  }
}
