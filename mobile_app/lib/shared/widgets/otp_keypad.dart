import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/fahh_theme.dart';

/// Masked/unmasked OTP boxes for the Sender's Dual-OTP handshake card.
class OtpBoxes extends StatelessWidget {
  const OtpBoxes({
    super.key,
    required this.value,
    this.length = 4,
    this.masked = false,
    this.onTap,
    this.isDark = true,
    this.highlight = false,
    this.digitSize = 24,
  });

  final String value;
  final int length;
  final bool masked;
  final VoidCallback? onTap;
  final bool isDark;
  final bool highlight;
  final double digitSize;

  @override
  Widget build(BuildContext context) {
    final digits = value.padRight(length).split('');
    return Semantics(
      label: masked ? 'Code hidden' : 'Code $value',
      button: onTap != null,
      child: GestureDetector(
        onTap: onTap,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var index = 0; index < length; index++) ...[
              AnimatedContainer(
                duration: FahhMotion.modeSwitch,
                width: 46,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF1F2230)
                      : FahhColors.daylightSurfaceSubtle,
                  borderRadius: BorderRadius.circular(FahhRadii.sm),
                  border: Border.all(
                    color: highlight
                        ? FahhColors.successDark
                        : isDark
                        ? FahhColors.goldenYellowElectric
                        : FahhColors.daylightBorder,
                    width: 1.4,
                  ),
                ),
                child: Text(
                  masked ? '•' : (digits[index].trim().isEmpty ? '–' : digits[index]),
                  style: TextStyle(
                    fontFamily: FahhTypography.monoFontFamily,
                    fontSize: digitSize,
                    fontWeight: FontWeight.w800,
                    color: isDark
                        ? FahhColors.stealthTextPrimary
                        : FahhColors.jetBlack,
                  ),
                ),
              ),
              if (index != length - 1) const SizedBox(width: 8),
            ],
          ],
        ),
      ),
    );
  }
}

/// Editable 4-digit code + numeric keypad used on the Captain flow.
class OtpKeypad extends StatefulWidget {
  const OtpKeypad({
    super.key,
    required this.onSubmit,
    this.submitting = false,
    this.submitLabel = 'Confirm',
    this.errorText,
    this.helper,
  });

  final ValueChanged<String> onSubmit;
  final bool submitting;
  final String submitLabel;
  final String? errorText;
  final String? helper;

  @override
  State<OtpKeypad> createState() => _OtpKeypadState();
}

class _OtpKeypadState extends State<OtpKeypad> {
  String _value = '';

  void _append(String digit) {
    if (_value.length >= 4) return;
    HapticFeedback.selectionClick();
    setState(() => _value += digit);
  }

  void _backspace() {
    if (_value.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() => _value = _value.substring(0, _value.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    final captain = context.isFahhCaptainMode;
    return Column(
      children: [
        OtpBoxes(value: _value, isDark: captain),
        const SizedBox(height: 10),
        if (widget.helper != null)
          Text(
            widget.helper!,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        if (widget.errorText != null) ...[
          const SizedBox(height: 6),
          Text(
            widget.errorText!,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: captain ? FahhColors.dangerDark : FahhColors.dangerLight,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
        const SizedBox(height: 14),
        _Keypad(
          onDigit: _append,
          onBackspace: _backspace,
          captain: captain,
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          height: 54,
          child: FilledButton(
            onPressed: _value.length == 4 && !widget.submitting
                ? () {
                    HapticFeedback.mediumImpact();
                    widget.onSubmit(_value);
                  }
                : null,
            style: FilledButton.styleFrom(
              backgroundColor: captain
                  ? FahhColors.goldenYellowElectric
                  : FahhColors.goldenYellowExact,
              foregroundColor: FahhColors.jetBlack,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(FahhRadii.md),
              ),
            ),
            child: widget.submitting
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: FahhColors.jetBlack,
                    ),
                  )
                : Text(
                    widget.submitLabel,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
          ),
        ),
      ],
    );
  }
}

class _Keypad extends StatelessWidget {
  const _Keypad({
    required this.onDigit,
    required this.onBackspace,
    required this.captain,
  });

  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final bool captain;

  @override
  Widget build(BuildContext context) {
    final keys = [
      '1', '2', '3',
      '4', '5', '6',
      '7', '8', '9',
      '', '0', '⌫',
    ];
    return Column(
      children: [
        for (var row = 0; row < 4; row++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                for (var column = 0; column < 3; column++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      child: _Key(
                        label: keys[row * 3 + column],
                        captain: captain,
                        onTap: keys[row * 3 + column] == '⌫'
                            ? onBackspace
                            : keys[row * 3 + column].isEmpty
                            ? null
                            : () => onDigit(keys[row * 3 + column]),
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({required this.label, required this.captain, this.onTap});

  final String label;
  final bool captain;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    if (label.isEmpty) return const SizedBox(height: 48);
    return Material(
      color: captain
          ? FahhColors.stealthSurfaceElevated
          : FahhColors.daylightSurfaceSubtle,
      borderRadius: BorderRadius.circular(FahhRadii.sm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(FahhRadii.sm),
        child: SizedBox(
          height: 48,
          child: Center(
            child: label == '⌫'
                ? Icon(
                    Icons.backspace_outlined,
                    size: 19,
                    color: Theme.of(context).colorScheme.onSurface,
                  )
                : Text(
                    label,
                    style: TextStyle(
                      fontFamily: FahhTypography.monoFontFamily,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
