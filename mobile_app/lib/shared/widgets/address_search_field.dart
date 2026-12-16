import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../core/models/place.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/fahh_theme.dart';
import '../../core/utils/geo_utils.dart';
import '../utils/feedback.dart';

/// Photon-backed address autocomplete with a 350 ms debounce and OSM
/// `lat/lon` bias. Free, no API key, and safe on the public endpoint because
/// typing is rate-limited and stale responses are discarded by the service.
class AddressSearchField extends ConsumerStatefulWidget {
  const AddressSearchField({
    super.key,
    required this.label,
    required this.hint,
    required this.icon,
    required this.onSelected,
    this.initialValue,
    this.bias,
    this.trailing,
  });

  final String label;
  final String hint;
  final IconData icon;
  final ValueChanged<PlaceResult> onSelected;
  final String? initialValue;
  final LatLng? bias;
  final Widget? trailing;

  @override
  ConsumerState<AddressSearchField> createState() => _AddressSearchFieldState();
}

class _AddressSearchFieldState extends ConsumerState<AddressSearchField> {
  late final TextEditingController _controller;
  Timer? _debounce;
  List<PlaceResult> _results = const [];
  bool _loading = false;
  bool _searched = false;
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    if (value.trim().length < 3) {
      setState(() {
        _results = const [];
        _loading = false;
        _searched = false;
      });
      return;
    }
    setState(() => _loading = true);
    _debounce = Timer(const Duration(milliseconds: 350), () async {
      final photon = ref.read(photonServiceProvider);
      final bias = widget.bias;
      photon.setLocationBias(bias?.latitude, bias?.longitude);
      final results = await photon.search(value);
      if (!mounted) return;
      setState(() {
        _results = results;
        _loading = false;
        _searched = true;
      });
    });
  }

  void _select(PlaceResult place) {
    _controller.text = place.shortLabel;
    setState(() {
      _results = const [];
      _searched = false;
    });
    FocusScope.of(context).unfocus();
    widget.onSelected(place);
  }

  Future<void> _useCurrentLocation() async {
    setState(() => _locating = true);
    try {
      final location = ref.read(locationServiceProvider);
      final permission = await location.ensurePermission();
      if (!permission.granted) {
        if (mounted) {
          showFahhSnack(
            context,
            permission.message ?? 'Location unavailable',
            error: true,
          );
        }
        return;
      }
      final point = await location.currentPoint();
      final place =
          await ref.read(photonServiceProvider).reverse(point) ??
          PlaceResult(
            label: 'Current location (${GeoMath.distanceLabel(0)})',
            lat: point.latitude,
            lng: point.longitude,
          );
      if (mounted) _select(place);
    } on Object catch (error) {
      if (mounted) {
        showFahhSnack(
          context,
          'Could not read your location. $error',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final captain = context.isFahhDarkUi;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _controller,
          onChanged: _onChanged,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            labelText: widget.label,
            hintText: widget.hint,
            prefixIcon: Icon(widget.icon, size: 20),
            suffixIcon: _loading
                ? const Padding(
                    padding: EdgeInsets.all(14),
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : widget.trailing,
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: _locating ? null : _useCurrentLocation,
            icon: _locating
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.my_location, size: 15),
            label: Text(_locating ? 'Locating…' : 'Use current location'),
            style: TextButton.styleFrom(
              foregroundColor: captain
                  ? FahhColors.goldenYellowElectric
                  : FahhColors.jetBlack,
              textStyle: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        if (_results.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(bottom: FahhSpacing.xs),
            decoration: BoxDecoration(
              color: captain
                  ? FahhColors.stealthSurface
                  : FahhColors.daylightSurface,
              borderRadius: BorderRadius.circular(FahhRadii.md),
              border: Border.all(
                color: captain
                    ? FahhColors.stealthBorder
                    : FahhColors.daylightBorder,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final place in _results.take(4))
                  ListTile(
                    dense: true,
                    leading: Icon(
                      Icons.place_outlined,
                      size: 18,
                      color: captain
                          ? FahhColors.goldenYellowElectric
                          : FahhColors.goldenYellowRich,
                    ),
                    title: Text(
                      place.name ?? place.shortLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      [place.street, place.city, place.state]
                          .whereType<String>()
                          .where((value) => value.isNotEmpty)
                          .join(', '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                    onTap: () => _select(place),
                  ),
              ],
            ),
          )
        else if (_searched && !_loading)
          Padding(
            padding: const EdgeInsets.only(bottom: FahhSpacing.xs),
            child: Text(
              'No matches. Try a nearby landmark or street.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: captain
                    ? FahhColors.stealthTextSecondary
                    : FahhColors.mutedSlate,
              ),
            ),
          ),
      ],
    );
  }
}
