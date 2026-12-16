import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers/app_providers.dart';
import '../../core/providers/auth_providers.dart';
import '../../core/theme/fahh_theme.dart';
import '../../core/utils/errors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/validators.dart';
import '../../shared/utils/feedback.dart';
import '../../shared/widgets/fahh_app_bar.dart';
import '../../shared/widgets/fahh_buttons.dart';

import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthException, OtpType;

/// Screen 02 — phone/email + OTP login. No passwords, no Google keys.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _signingInPassword = false;
  final _otpController = TextEditingController();

  String _countryCode = '+92';
  bool _sending = false;
  bool _verifying = false;
  bool _codeSent = false;
  String _destination = '';
  String _channel = 'phone';
  String? _error;
  int _secondsLeft = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this)
      ..addListener(() {
        if (_tabs.indexIsChanging) return;
        setState(() {
          _error = null;
          if (!_codeSent) {
            _channel = _tabs.index == 0 ? 'phone' : 'email';
          }
        });
      });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _tabs.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  void _startCountdown() {
    _timer?.cancel();
    setState(() => _secondsLeft = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() {
        _secondsLeft = _secondsLeft > 0 ? _secondsLeft - 1 : 0;
      });
      if (_secondsLeft == 0) timer.cancel();
    });
  }

  String get _normalisedPhone =>
      Validators.normalisePhoneNational(_phoneController.text);

  String get _normalisedEmail =>
      Validators.normaliseEmail(_emailController.text);

  Future<void> _sendCode() async {
    final isPhone = _codeSent ? _channel == 'phone' : _tabs.index == 0;
    final error = isPhone
        ? Validators.phoneNational(_phoneController.text)
        : Validators.email(_emailController.text);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    HapticFeedback.lightImpact();
    try {
      final auth = ref.read(authRepositoryProvider);
      if (isPhone) {
        final normalized = _normalisedPhone;
        await auth.sendPhoneOtp(normalized);
        _destination = FahhFormat.maskPhone(normalized);
      } else {
        final email = _normalisedEmail;
        await auth.sendEmailOtp(email, shouldCreateUser: true);
        _destination = email;
      }
      if (!mounted) return;
      setState(() {
        _codeSent = true;
        _channel = isPhone ? 'phone' : 'email';
        _otpController.clear();
      });
      _startCountdown();
      showFahhSnack(
        context,
        isPhone
            ? 'We sent a 6-digit SMS code to $_destination.'
            : 'We emailed a 6-digit code to $_destination.',
      );
    } on Object catch (error) {
      if (mounted) setState(() => _error = humanizeError(error));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _signInWithPassword() async {
    final email = _normalisedEmail;
    final password = _passwordController.text;
    if (email.isEmpty || Validators.email(email) != null) {
      setState(() => _error = 'Enter a valid email address.');
      return;
    }
    if (password.isEmpty) {
      setState(() => _error = 'Enter your password.');
      return;
    }
    setState(() {
      _signingInPassword = true;
      _error = null;
    });
    HapticFeedback.lightImpact();
    try {
      final auth = ref.read(authRepositoryProvider);
      await auth.signInWithPassword(email: email, password: password);
      if (!mounted) return;
      try {
        await auth.syncProfile(email: email);
      } on Object {
        // The database trigger may already have created the profile row.
      }
      if (!mounted) return;
      try {
        final profile = await ref.read(profileProvider.future);
        if (!mounted) return;
        context.go(
          profile != null && profile.isProfileComplete
              ? '/app/home'
              : '/profile-setup',
        );
      } on Object {
        if (mounted) context.go('/profile-setup');
      }
    } on AuthException catch (error) {
      final message = error.message.toLowerCase();
      if (message.contains('email not confirmed') ||
          message.contains('not confirmed')) {
        // Unconfirmed address: resend the signup OTP and open the code step.
        try {
          await ref.read(authRepositoryProvider).resendEmailOtp(email);
        } on Object {
          // Ignore resend cooldowns; the OTP screen still lets them retry.
        }
        if (!mounted) return;
        setState(() {
          _codeSent = true;
          _channel = 'email';
          _destination = email;
          _otpController.clear();
          _error = 'Confirm your email with the 6-digit code we sent.';
        });
        _startCountdown();
        return;
      }
      if (mounted) setState(() => _error = humanizeError(error));
    } on Object catch (error) {
      if (mounted) {
        setState(() => _error = humanizeError(error));
      }
    } finally {
      if (mounted) {
        setState(() => _signingInPassword = false);
      }
    }
  }

  Future<void> _verifyCode() async {
    final error = Validators.otp(_otpController.text.trim());
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    setState(() {
      _verifying = true;
      _error = null;
    });
    try {
      final auth = ref.read(authRepositoryProvider);
      if (_channel == 'phone') {
        await auth.verifyPhoneOtp(
          phone: _normalisedPhone,
          token: _otpController.text.trim(),
        );
      } else {
        await auth.verifyEmailOtp(
          email: _normalisedEmail,
          token: _otpController.text.trim(),
          type: OtpType.email,
        );
      }
      try {
        await auth.syncProfile(
          email: _channel == 'email' ? _normalisedEmail : null,
          phone: _channel == 'phone' ? _normalisedPhone : null,
        );
      } on Object {
        // Profile row is triggered by auth.users; sync is best-effort.
      }
      HapticFeedback.mediumImpact();
      if (!mounted) return;
      try {
        final profile = await ref.read(profileProvider.future);
        if (!mounted) return;
        context.go(
          profile != null && profile.isProfileComplete
              ? '/app/home'
              : '/profile-setup',
        );
      } on Object {
        if (mounted) context.go('/profile-setup');
      }
    } on Object catch (error) {
      if (mounted) setState(() => _error = humanizeError(error));
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Scaffold(
      backgroundColor: FahhColors.goldenYellowExact,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              flex: 4,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 18, 24, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const FahhBrandMark(fontSize: 28, ink: FahhColors.jetBlack),
                    const Spacer(),
                    Text(
                      _codeSent ? 'Check your messages.' : 'Fahh it your way.',
                      style: theme.textTheme.headlineLarge?.copyWith(
                        color: FahhColors.jetBlack,
                        fontWeight: FontWeight.w800,
                        fontSize: 30,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _codeSent
                          ? 'Enter the 6-digit code we sent to $_destination. '
                                'It expires in 10 minutes.'
                          : 'Sign in with a one-time code. Captains and Senders '
                                'share one FAHH wallet.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: FahhColors.jetBlack.withValues(alpha: 0.75),
                        height: 1.45,
                      ),
                    ),
                    const Spacer(),
                  ],
                ),
              ),
            ),
            Expanded(
              flex: 6,
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: FahhColors.daylightCanvas,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(28),
                  ),
                  boxShadow: FahhShadows.consumerFloatingPill,
                ),
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                child: AnimatedSwitcher(
                  duration: reduceMotion
                      ? Duration.zero
                      : FahhMotion.bottomSheetSnap,
                  child: SingleChildScrollView(
                    key: ValueKey(_codeSent),
                    child: _codeSent ? _buildOtp(theme) : _buildLogin(theme),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLogin(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const FahhSetupBanner(),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: FahhColors.daylightSurfaceSubtle,
            borderRadius: BorderRadius.circular(FahhRadii.pill),
          ),
          child: TabBar(
            controller: _tabs,
            dividerColor: Colors.transparent,
            indicator: BoxDecoration(
              color: FahhColors.goldenYellowExact,
              borderRadius: BorderRadius.circular(FahhRadii.pill),
            ),
            indicatorSize: TabBarIndicatorSize.tab,
            labelColor: FahhColors.jetBlack,
            unselectedLabelColor: FahhColors.mutedSlate,
            labelStyle: const TextStyle(fontWeight: FontWeight.w800),
            tabs: const [
              Tab(height: 40, text: 'Phone'),
              Tab(height: 40, text: 'Email'),
            ],
          ),
        ),
        const SizedBox(height: 18),
        if (_tabs.index == 0)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 92,
                child: DropdownButtonFormField<String>(
                  initialValue: _countryCode,
                  decoration: const InputDecoration(labelText: 'Code'),
                  isExpanded: true,
                  items: const [
                    DropdownMenuItem(value: '+92', child: Text('+92 PK')),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _countryCode = value);
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  autofillHints: const [AutofillHints.telephoneNumber],
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9 +-]')),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Phone number',
                    hintText: '0300 1234567',
                    prefixIcon: Icon(Icons.phone_iphone_rounded, size: 20),
                  ),
                  onSubmitted: (_) => _sendCode(),
                ),
              ),
            ],
          )
        else
          TextField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: InputDecoration(
              labelText: 'Email address',
              hintText: 'you@example.com',
              prefixIcon: Icon(Icons.alternate_email_rounded, size: 20),
              errorText: _emailValidatorError,
            ),
            onSubmitted: (_) => _sendCode(),
          ),
        if (_error != null) ...[
          const SizedBox(height: 10),
          Text(
            _error!,
            style: const TextStyle(
              color: FahhColors.dangerLight,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
        const SizedBox(height: 18),
        FahhPrimaryButton(
          label: 'Send one-time code',
          icon: Icons.sms_outlined,
          loading: _sending,
          onPressed: _sendCode,
        ),
        const SizedBox(height: 16),
        if (!_codeSent) ...[
          TextField(
            controller: _passwordController,
            obscureText: true,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              labelText: 'Password (for password login)',
              hintText: 'Enter password',
              prefixIcon: Icon(Icons.lock_outline_rounded, size: 20),
            ),
            onSubmitted: (_) =>
                _signingInPassword ? null : _signInWithPassword(),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: _signingInPassword ? null : _signInWithPassword,
              child: _signingInPassword
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Sign in with password'),
            ),
          ),
        ],
        const SizedBox(height: 14),
        Text(
          'By continuing you agree to FAHH\'s safety rules and privacy policy. '
          'We never share your number with other users.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: FahhColors.textMuted,
            height: 1.4,
          ),
        ),
      ],
    );
  }

  Widget _buildOtp(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            IconButton(
              tooltip: 'Back',
              onPressed: () {
                setState(() {
                  _codeSent = false;
                  _error = null;
                  _otpController.clear();
                });
                _timer?.cancel();
                setState(() => _secondsLeft = 0);
              },
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
            ),
            Expanded(
              child: Text(
                'Enter code',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            FahhStatusChipMini(
              label: _channel == 'phone' ? 'SMS' : 'Email',
              icon: _channel == 'phone'
                  ? Icons.sms_outlined
                  : Icons.alternate_email_rounded,
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Code sent to: $_destination',
          style: const TextStyle(
            color: FahhColors.jetBlack,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _otpController,
          autofocus: true,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          maxLength: 6,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(6),
          ],
          style: const TextStyle(
            fontFamily: FahhTypography.monoFontFamily,
            fontSize: 28,
            fontWeight: FontWeight.w800,
            letterSpacing: 12,
          ),
          decoration: InputDecoration(
            hintText: '••••••',
            counterText: '',
            filled: true,
            fillColor: FahhColors.daylightSurfaceSubtle,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(FahhRadii.md),
              borderSide: const BorderSide(color: FahhColors.daylightBorder),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(FahhRadii.md),
              borderSide: const BorderSide(color: FahhColors.daylightBorder),
            ),
          ),
          onSubmitted: (_) => _verifyCode(),
          onChanged: (value) {
            if (value.length == 6) _verifyCode();
          },
        ),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(
            _error!,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: FahhColors.dangerLight,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
        const SizedBox(height: 16),
        FahhPrimaryButton(
          label: 'Verify & continue',
          icon: Icons.verified_user_outlined,
          loading: _verifying,
          onPressed: _verifyCode,
        ),
        const SizedBox(height: 10),
        TextButton(
          onPressed: _secondsLeft > 0 || _sending ? null : _sendCode,
          child: Text(
            _secondsLeft > 0
                ? 'Resend code in 0:${_secondsLeft.toString().padLeft(2, '0')}'
                : 'Resend code',
          ),
        ),
        Text(
          'Codes are single-use. If nothing arrives, check your spam folder '
          'or try the other sign-in method.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: FahhColors.textMuted,
          ),
        ),
      ],
    );
  }

  String? get _emailValidatorError {
    final email = _normalisedEmail;
    if (email.isEmpty) return 'Enter your email address';
    if (Validators.email(email) != null) return 'Enter a valid email address';
    return null;
  }
}

class FahhStatusChipMini extends StatelessWidget {
  const FahhStatusChipMini({
    super.key,
    required this.label,
    required this.icon,
  });

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: FahhColors.goldenYellowTintLight,
        borderRadius: BorderRadius.circular(FahhRadii.pill),
        border: Border.all(color: FahhColors.goldenYellowRich),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: FahhColors.jetBlack),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: FahhColors.jetBlack,
            ),
          ),
        ],
      ),
    );
  }
}
