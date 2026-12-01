import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/auth_service.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/gradient_button.dart';
import '../widgets/rewindpay_logo.dart';

/// Authentication screen supporting Login and Signup modes in one view.
///
/// Users can toggle between "Login" and "Create Account" without leaving the
/// screen. All input is validated before a real Supabase Auth call is made.
/// On success the user is navigated to the home dashboard via pushReplacement so
/// they cannot return to the auth screens with the back button. When email
/// confirmation is required the user is guided to verify their address instead
/// of entering the dashboard with an incomplete session.
class LoginSignupScreen extends StatefulWidget {
  const LoginSignupScreen({super.key, this.initialIsLoginMode = true});

  final bool initialIsLoginMode;

  @override
  State<LoginSignupScreen> createState() => _LoginSignupScreenState();
}

class _LoginSignupScreenState extends State<LoginSignupScreen> {
  late bool _isLoginMode = widget.initialIsLoginMode;
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  final GlobalKey<FormState> _loginFormKey = GlobalKey<FormState>();
  final GlobalKey<FormState> _signupFormKey = GlobalKey<FormState>();

  // Shared identifier (email / mobile) controller used by login.
  final TextEditingController _identifierController = TextEditingController();
  final TextEditingController _loginPasswordController =
      TextEditingController();

  // Signup controllers.
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _mobileController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _signupPasswordController =
      TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  @override
  void dispose() {
    _identifierController.dispose();
    _loginPasswordController.dispose();
    _nameController.dispose();
    _mobileController.dispose();
    _emailController.dispose();
    _signupPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _toggleMode() {
    setState(() => _isLoginMode = !_isLoginMode);
  }

  // ---- Validation helpers --------------------------------------------------

  String? _validateFullName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Full name is required';
    }
    if (value.trim().length < 2) {
      return 'Enter your full name';
    }
    return null;
  }

  String? _validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email address is required';
    }
    final emailRegex = RegExp(
      r'^[\w.+-]+@([\w-]+\.)+[\w-]{2,}$',
    );
    if (!emailRegex.hasMatch(value.trim())) {
      return 'Enter a valid email address';
    }
    return null;
  }

  String? _validateMobile(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Mobile number is required';
    }
    final trimmed = value.trim();
    if (!RegExp(r'^[\d\s+\-()]+$').hasMatch(trimmed)) {
      return 'Enter a valid mobile number';
    }
    final digits = trimmed.replaceAll(RegExp(r'[^\d]'), '');
    if (digits.length < 10 || digits.length > 15) {
      return 'Enter a valid mobile number';
    }
    return null;
  }

  String? _validateEmailOrMobile(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email or mobile is required';
    }
    final trimmed = value.trim();
    if (trimmed.contains('@')) {
      return _validateEmail(trimmed);
    }
    if (!RegExp(r'^[\d\s+\-()]+$').hasMatch(trimmed)) {
      return 'Enter a valid email or mobile number';
    }
    final digits = trimmed.replaceAll(RegExp(r'[^\d]'), '');
    if (digits.length < 10 || digits.length > 15) {
      return 'Enter a valid email or mobile number';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }
    if (value.length < 8) {
      return 'Password must be at least 8 characters';
    }
    return null;
  }

  String? _validateConfirmPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password';
    }
    if (value != _signupPasswordController.text) {
      return 'Passwords do not match';
    }
    return null;
  }

  // ---- Auth actions --------------------------------------------------------

  Future<void> _handleLogin() async {
    if (!_loginFormKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      final identifier = _identifierController.text.trim();
      final result = await AuthService.login(
        identifier: identifier,
        password: _loginPasswordController.text,
      );
      if (!mounted) return;
      if (result.success) {
        _showSuccess('Welcome back!');
        Navigator.of(context).pushReplacementNamed(
          '/home',
          arguments: identifier,
        );
      } else {
        _showError(_presentableError(result));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleSignup() async {
    if (!_signupFormKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      final fullName = _nameController.text.trim();
      final result = await AuthService.signup(
        fullName: fullName,
        mobile: _mobileController.text.trim(),
        email: _emailController.text.trim(),
        password: _signupPasswordController.text,
      );
      if (!mounted) return;

      if (result.success) {
        if (result.requiresEmailConfirmation) {
          // Account exists but has no session yet: do NOT enter the dashboard.
          await _showVerifyEmailDialog(_emailController.text.trim());
        } else {
          _showSuccess('Account created successfully');
          Navigator.of(context).pushReplacementNamed(
            '/home',
            arguments: fullName,
          );
        }
      } else {
        _showError(_presentableError(result));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleForgotPassword() async {
    final resetEmail = await showDialog<String>(
      context: context,
      builder: (context) => _ForgotPasswordDialog(
        emailValidator: _validateEmail,
      ),
    );

    if (mounted && resetEmail != null && resetEmail.isNotEmpty) {
      setState(() => _isLoading = true);
      try {
        final result = await AuthService.resetPassword(email: resetEmail);
        if (!mounted) return;
        setState(() => _isLoading = false);
        if (result.success) {
          _showSuccess('Reset link sent to $resetEmail');
        } else {
          _showError(_presentableError(result));
        }
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  /// Builds the message shown to the user. In development the sanitized backend
  /// detail is appended so real failures can be diagnosed; production shows
  /// only the friendly message.
  String _presentableError(AuthResult result) {
    final detail = result.debugDetail;
    if (kDebugMode && detail != null && detail.trim().isNotEmpty) {
      return '${result.message}\n($detail)';
    }
    return result.message;
  }

  Future<void> _showVerifyEmailDialog(String email) async {
    return showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Verify your email',
          style: TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
        content: Text(
          'We sent a confirmation link to $email. Please confirm your address, '
          'then log in to continue.',
          style: const TextStyle(
            color: AppColors.secondaryText,
            fontSize: 14,
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'OK',
              style: TextStyle(
                color: AppColors.primaryViolet,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.redAccent,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  // ---- Mode toggle chips ---------------------------------------------------

  Widget _modeToggle() {
    return Container(
      width: double.infinity,
      height: 44,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.secondaryText.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: _ModeChip(
              label: 'Login',
              isActive: _isLoginMode,
              onTap: _isLoginMode ? null : _toggleMode,
            ),
          ),
          Expanded(
            child: _ModeChip(
              label: 'Create Account',
              isActive: !_isLoginMode,
              onTap: _isLoginMode ? _toggleMode : null,
            ),
          ),
        ],
      ),
    );
  }

  // ---- Login form ----------------------------------------------------------

  Widget _loginForm() {
    return Form(
      key: _loginFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AuthTextField(
            controller: _identifierController,
            label: 'Email or mobile',
            hintText: 'you@example.com or +91 9xxxxxxxxx',
            keyboardType: TextInputType.emailAddress,
            icon: Icons.person_outline,
            validator: _validateEmailOrMobile,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 16),
          AuthTextField(
            controller: _loginPasswordController,
            label: 'Password',
            hintText: '••••••••',
            obscureText: _obscurePassword,
            icon: Icons.lock_outline,
            validator: _validatePassword,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: _isLoading ? null : _handleLogin,
            suffixIcon: IconButton(
              icon: Icon(
                _obscurePassword ? Icons.visibility_off : Icons.visibility,
                size: 20,
                color: AppColors.secondaryText,
              ),
              onPressed: () =>
                  setState(() => _obscurePassword = !_obscurePassword),
            ),
          ),
          const SizedBox(height: 12),
          // Forgot password
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _isLoading ? null : _handleForgotPassword,
              child: const Text(
                'Forgot Password?',
                style: TextStyle(
                  color: AppColors.primaryViolet,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          GradientPrimaryButton(
            label: _isLoading ? 'Signing in...' : 'Login',
            icon: _isLoading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation(Colors.white),
                    ),
                  )
                : const Icon(
                    Icons.login,
                    size: 18,
                    color: Colors.white,
                  ),
            onPressed: _isLoading ? null : _handleLogin,
          ),
          const SizedBox(height: 20),
          // Switch to signup
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 4,
            children: [
              const Text(
                "Don't have an account? ",
                style: TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 14,
                ),
              ),
              TextButton(
                onPressed: _isLoading ? null : _toggleMode,
                child: const Text(
                  'Create Account',
                  style: TextStyle(
                    color: AppColors.primaryViolet,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---- Signup form ---------------------------------------------------------

  Widget _signupForm() {
    return Form(
      key: _signupFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AuthTextField(
            controller: _nameController,
            label: 'Full name',
            hintText: 'Alex Rivera',
            icon: Icons.person_outline,
            validator: _validateFullName,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 16),
          AuthTextField(
            controller: _mobileController,
            label: 'Mobile number',
            hintText: '+91 9xxxxxxxxxx',
            keyboardType: TextInputType.phone,
            icon: Icons.phone_outlined,
            validator: _validateMobile,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 16),
          AuthTextField(
            controller: _emailController,
            label: 'Email address',
            hintText: 'you@example.com',
            keyboardType: TextInputType.emailAddress,
            icon: Icons.email,
            validator: _validateEmail,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 16),
          AuthTextField(
            controller: _signupPasswordController,
            label: 'Password',
            hintText: '••••••••',
            obscureText: _obscurePassword,
            icon: Icons.lock_outline,
            validator: _validatePassword,
            textInputAction: TextInputAction.next,
            suffixIcon: IconButton(
              icon: Icon(
                _obscurePassword ? Icons.visibility_off : Icons.visibility,
                size: 20,
                color: AppColors.secondaryText,
              ),
              onPressed: () =>
                  setState(() => _obscurePassword = !_obscurePassword),
            ),
          ),
          const SizedBox(height: 16),
          AuthTextField(
            controller: _confirmPasswordController,
            label: 'Confirm password',
            hintText: '••••••••',
            obscureText: _obscureConfirmPassword,
            icon: Icons.lock_outline,
            validator: _validateConfirmPassword,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: _isLoading ? null : _handleSignup,
            suffixIcon: IconButton(
              icon: Icon(
                _obscureConfirmPassword ? Icons.visibility_off : Icons.visibility,
                size: 20,
                color: AppColors.secondaryText,
              ),
              onPressed: () => setState(
                () => _obscureConfirmPassword = !_obscureConfirmPassword,
              ),
            ),
          ),
          const SizedBox(height: 24),
          GradientPrimaryButton(
            label: _isLoading ? 'Creating account...' : 'Create Account',
            icon: _isLoading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation(Colors.white),
                    ),
                  )
                : const Icon(
                    Icons.app_registration,
                    size: 18,
                    color: Colors.white,
                  ),
            onPressed: _isLoading ? null : _handleSignup,
          ),
          const SizedBox(height: 20),
          // Switch to login
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 4,
            children: [
              const Text(
                'Already have an account? ',
                style: TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 14,
                ),
              ),
              TextButton(
                onPressed: _isLoading ? null : _toggleMode,
                child: const Text(
                  'Login',
                  style: TextStyle(
                    color: AppColors.primaryViolet,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isCompact = MediaQuery.of(context).size.width < 600;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.deepPurple),
          onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
        ),
        centerTitle: false,
        title: Text(
          _isLoginMode ? 'Login' : 'Sign up',
          style: const TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: isCompact ? 24 : 40,
            ).copyWith(top: 0, bottom: 30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 16),

                // Branding
                const RewindPayLogo(size: 48),
                const SizedBox(height: 16),

                // Header
                Text(
                  _isLoginMode ? 'Welcome back' : 'Create account',
                  style: const TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w800,
                    fontSize: 28,
                    letterSpacing: -0.5,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  _isLoginMode
                      ? 'Sign in to continue protecting your payments.'
                      : 'Join RewindPay to keep your payments safe.',
                  style: const TextStyle(
                    color: AppColors.secondaryText,
                    fontWeight: FontWeight.w400,
                    fontSize: 15,
                    height: 1.5,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 28),

                // Mode toggle
                _modeToggle(),
                const SizedBox(height: 28),

                // Form (animated switch between login and signup)
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  switchInCurve: Curves.easeInOut,
                  switchOutCurve: Curves.easeInOut,
                  child: _isLoginMode ? _loginForm() : _signupForm(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Pill-shaped mode toggle chip.
class _ModeChip extends StatelessWidget {
  const _ModeChip({
    required this.label,
    required this.isActive,
    this.onTap,
  });

  final String label;
  final bool isActive;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        decoration: BoxDecoration(
          color: isActive ? AppColors.primaryViolet : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: isActive ? Colors.white : AppColors.secondaryText,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
        ),
      ),
    );
  }
}

/// Dialog for requesting a password reset link, owning its own controller
/// lifecycle so disposal happens only after the route transition completes.
class _ForgotPasswordDialog extends StatefulWidget {
  const _ForgotPasswordDialog({required this.emailValidator});

  final String? Function(String?) emailValidator;

  @override
  State<_ForgotPasswordDialog> createState() => _ForgotPasswordDialogState();
}

class _ForgotPasswordDialogState extends State<_ForgotPasswordDialog> {
  final TextEditingController _emailController = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(context, _emailController.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      title: const Text(
        'Forgot Password',
        style: TextStyle(
          color: AppColors.text,
          fontWeight: FontWeight.w700,
          fontSize: 18,
        ),
      ),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Enter your registered email address and we will send a reset link.',
              style: TextStyle(
                color: AppColors.secondaryText,
                fontSize: 14,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            AuthTextField(
              controller: _emailController,
              label: 'Email address',
              hintText: 'you@example.com',
              keyboardType: TextInputType.emailAddress,
              icon: Icons.email,
              validator: widget.emailValidator,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: _submit,
            ),
          ],
        ),
      ),
      actions: [
        Row(
          children: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'Cancel',
                style: TextStyle(color: AppColors.secondaryText),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: GradientPrimaryButton(
                label: 'Send reset link',
                height: 44,
                onPressed: _submit,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
