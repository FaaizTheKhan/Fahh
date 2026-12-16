import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/providers/app_providers.dart';
import '../../core/providers/auth_providers.dart';
import '../../core/theme/fahh_theme.dart';
import '../../core/utils/errors.dart';
import '../../core/utils/validators.dart';
import '../../shared/widgets/fahh_app_bar.dart';
import '../../shared/widgets/fahh_buttons.dart';
import '../../shared/widgets/fahh_cards.dart';

/// Screen 03 — unified profile setup shared by both modes.
class ProfileSetupScreen extends ConsumerStatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  ConsumerState<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends ConsumerState<ProfileSetupScreen> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  String? _city;
  bool _agreed = false;
  bool _saving = false;
  String? _error;
  bool _seeded = false;

  @override
  void initState() {
    super.initState();
    _loadSavedCity();
  }

  Future<void> _loadSavedCity() async {
    final saved = await ref.read(preferencesServiceProvider).city();
    if (!mounted || saved == null) return;
    if (AppConfig.cities.containsKey(saved)) {
      setState(() => _city = saved);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _seed(WidgetRef ref) {
    if (_seeded) return;
    final profile = ref.read(profileProvider).value;
    final user = ref.read(currentUserProvider);
    _nameController.text = profile?.fullName ?? '';
    _phoneController.text = profile?.phone ?? user?.phone ?? '';
    _emailController.text = profile?.email ?? user?.email ?? '';
    _seeded = true;
  }

  Future<void> _save() async {
    final nameError = Validators.name(_nameController.text);
    if (nameError != null) return setState(() => _error = nameError);
    if (_city == null) {
      return setState(() => _error = 'Choose your home city to continue.');
    }
    if (!_agreed) {
      return setState(
        () => _error = 'Accept the FAHH safety rules to continue.',
      );
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(profileProvider.notifier)
          .saveProfile(
            fullName: _nameController.text,
            phone: _phoneController.text,
            email: _emailController.text,
          );
      await ref.read(preferencesServiceProvider).setCity(_city!);
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      context.go('/app/home');
    } on Object catch (error) {
      if (mounted) setState(() => _error = humanizeError(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _signOut() async {
    await ref.read(authRepositoryProvider).signOut();
    if (mounted) context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    _seed(ref);
    final theme = Theme.of(context);
    final profile = ref.watch(profileProvider).value;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const FahhBrandMark(fontSize: 22),
        actions: [
          IconButton(
            tooltip: 'Sign out',
            onPressed: _signOut,
            icon: const Icon(Icons.logout_rounded, size: 20),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            const FahhSetupBanner(),
            const FahhStepIndicator(
              current: 0,
              labels: ['Profile', 'Verify', 'Fahh'],
            ),
            const SizedBox(height: 20),
            Text(
              'Make FAHH yours.',
              style: theme.textTheme.headlineLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'One account for sending and earning. You can switch modes '
              'anytime without signing out.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: FahhColors.mutedSlate,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Full name',
                hintText: 'As on your CNIC',
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Phone number',
                hintText: '+923001234567',
                prefixIcon: Icon(Icons.phone_iphone_rounded),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email (optional)',
                hintText: 'you@example.com',
                prefixIcon: Icon(Icons.alternate_email_rounded),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              key: ValueKey('city-${_city ?? 'none'}'),
              initialValue: _city,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Home city',
                hintText: 'Select your city anywhere in Pakistan',
                prefixIcon: Icon(Icons.location_city_outlined),
              ),
              items: [
                for (final city in AppConfig.cities.keys)
                  DropdownMenuItem(value: city, child: Text(city)),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _city = value);
              },
            ),
            const SizedBox(height: 16),
            FahhCard(
              onTap: () => setState(() => _agreed = !_agreed),
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Checkbox(
                    value: _agreed,
                    onChanged: (value) =>
                        setState(() => _agreed = value ?? false),
                    activeColor: FahhColors.goldenYellowExact,
                    checkColor: FahhColors.jetBlack,
                    side: const BorderSide(color: FahhColors.daylightBorder),
                  ),
                  const Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(top: 10),
                      child: Text(
                        'I agree to the FAHH Safety Rules, fair-use policy and '
                        'privacy notice. I will not send prohibited items.',
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.45,
                          color: FahhColors.mutedSlate,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (profile?.kycStatus.isApproved ?? false) ...[
              const SizedBox(height: 12),
              FahhHighlightCard(
                child: Row(
                  children: [
                    const Icon(
                      Icons.verified_rounded,
                      color: FahhColors.successLight,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'You are a verified Captain. Captain mode is unlocked.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: const TextStyle(
                  color: FahhColors.dangerLight,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            const SizedBox(height: 20),
            FahhPrimaryButton(
              label: 'Save & enter FAHH',
              icon: Icons.arrow_forward_rounded,
              loading: _saving,
              onPressed: _save,
            ),
            const SizedBox(height: 12),
            Center(
              child: Text(
                'You can add a profile photo and public name later.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: FahhColors.textMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
