import 'package:flutter/material.dart';
import '../models/dashboard_models.dart';
import '../services/auth_service.dart';
import '../services/dashboard_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/gradient_button.dart';

/// Secure Check Balance screen accessed from Profile.
///
/// Keeps the sandbox virtual balance hidden until the user verifies their
/// current mock account password, then displays the live local sandbox balance.
class CheckBalanceScreen extends StatefulWidget {
  CheckBalanceScreen({
    super.key,
    DashboardRepository? repository,
  }) : _repository = repository ?? MockDashboardRepository.instance;

  final DashboardRepository _repository;

  @override
  State<CheckBalanceScreen> createState() => _CheckBalanceScreenState();
}

class _CheckBalanceScreenState extends State<CheckBalanceScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _isVerified = false;
  String? _authError;

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }
    return null;
  }

  void _handleVerify() {
    setState(() => _authError = null);
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    final isMatch =
        AuthService.verifyCurrentPassword(_passwordController.text);

    if (isMatch) {
      _passwordController.clear();
      setState(() {
        _isVerified = true;
        _obscurePassword = true;
        _authError = null;
      });
    } else {
      setState(() {
        _isVerified = false;
        _authError = 'Incorrect password. Please try again.';
      });
    }
  }

  void _handleHideBalance() {
    _passwordController.clear();
    setState(() {
      _isVerified = false;
      _obscurePassword = true;
      _authError = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.deepPurple),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Check Balance',
          style: TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
      ),
      body: SafeArea(
        child: ValueListenableBuilder<UserProfileState>(
          valueListenable: widget._repository.profile,
          builder: (context, profile, _) {
            return SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              child: _isVerified
                  ? _VerifiedBalanceView(
                      profile: profile,
                      onHideBalance: _handleHideBalance,
                    )
                  : _PasswordVerificationView(
                      formKey: _formKey,
                      passwordController: _passwordController,
                      obscurePassword: _obscurePassword,
                      authError: _authError,
                      validator: _validatePassword,
                      onToggleObscure: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                      onPasswordChanged: () {
                        if (_authError != null) {
                          setState(() => _authError = null);
                        }
                      },
                      onVerify: _handleVerify,
                    ),
            );
          },
        ),
      ),
    );
  }
}

class _PasswordVerificationView extends StatelessWidget {
  const _PasswordVerificationView({
    required this.formKey,
    required this.passwordController,
    required this.obscurePassword,
    required this.authError,
    required this.validator,
    required this.onToggleObscure,
    required this.onPasswordChanged,
    required this.onVerify,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController passwordController;
  final bool obscurePassword;
  final String? authError;
  final String? Function(String?) validator;
  final VoidCallback onToggleObscure;
  final VoidCallback onPasswordChanged;
  final VoidCallback onVerify;

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.softLavender,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: AppColors.accentLavender.withValues(alpha: 0.7),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.lock_outline_rounded,
                    color: AppColors.deepPurple,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Verification Required',
                        style: TextStyle(
                          color: AppColors.deepPurple,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'For your privacy, enter your account password to view your RewindPay sandbox virtual balance.',
                        style: TextStyle(
                          color: AppColors.text,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.cardBorder),
              boxShadow: [
                BoxShadow(
                  color: AppColors.deepPurple.withValues(alpha: 0.04),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.visibility_off_outlined,
                      size: 18,
                      color: AppColors.secondaryText,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Virtual Balance: ••••••',
                      style: TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                AuthTextField(
                  controller: passwordController,
                  label: 'Account password',
                  hintText: 'Enter your password',
                  obscureText: obscurePassword,
                  icon: Icons.lock_outline,
                  validator: validator,
                  onChanged: (_) => onPasswordChanged(),
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: onVerify,
                  suffixIcon: IconButton(
                    tooltip: obscurePassword
                        ? 'Show password'
                        : 'Hide password',
                    icon: Icon(
                      obscurePassword
                          ? Icons.visibility_off
                          : Icons.visibility,
                      size: 20,
                      color: AppColors.secondaryText,
                    ),
                    onPressed: onToggleObscure,
                  ),
                ),
                if (authError != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.dangerRedBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          size: 18,
                          color: AppColors.dangerRed,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            authError!,
                            style: const TextStyle(
                              color: AppColors.dangerRed,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                GradientPrimaryButton(
                  label: 'Verify',
                  icon: const Icon(
                    Icons.verified_user_outlined,
                    size: 18,
                    color: Colors.white,
                  ),
                  onPressed: onVerify,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _VerifiedBalanceView extends StatelessWidget {
  const _VerifiedBalanceView({
    required this.profile,
    required this.onHideBalance,
  });

  final UserProfileState profile;
  final VoidCallback onHideBalance;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: AppColors.headerGradient,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryViolet.withValues(alpha: 0.25),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      profile.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      'RewindPay Sandbox',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                profile.formattedSandboxBalance,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Virtual Balance',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.88),
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'RewindPay Sandbox',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.72),
                  fontSize: 12.5,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.softLavender,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.accentLavender.withValues(alpha: 0.7),
            ),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 19,
                color: AppColors.deepPurple,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'This is a simulated balance for RewindPay Sandbox testing and is not a real bank balance. Completed sandbox payments update this amount automatically.',
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 12.5,
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.deepPurple,
              backgroundColor: AppColors.white,
              side: const BorderSide(color: AppColors.cardBorder),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            onPressed: onHideBalance,
            icon: const Icon(Icons.visibility_off_outlined, size: 19),
            label: const Text(
              'Hide Balance',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
