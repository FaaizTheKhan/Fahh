import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

/// A user-presentable FAHH error with a stable machine code.
class FahhException implements Exception {
  const FahhException(this.code, this.message, {this.cause});

  final String code;
  final String message;
  final Object? cause;

  @override
  String toString() => 'FahhException($code): $message';
}

/// Converts PostgREST, Auth, Storage and network failures into copy that belongs
/// in the FAHH product rather than raw SQL text.
String humanizeError(Object error) {
  if (error is FahhException) return error.message;

  if (error is AuthException) {
    final message = error.message.toLowerCase();
    if (message.contains('invalid') && message.contains('token')) {
      return 'That code is incorrect or has expired. Request a new one.';
    }
    if (message.contains('rate limit') || message.contains('too many')) {
      return 'Too many attempts. Please wait a minute and try again.';
    }
    if (message.contains('phone') && message.contains('not')) {
      return 'We could not send an SMS to that number. Check it and try again.';
    }
    if (message.contains('email')) {
      return 'We could not sign in with that email. Check it and try again.';
    }
    return error.message;
  }

  if (error is PostgrestException) {
    final raw = '${error.message} ${error.details ?? ''}'.toUpperCase();
    const known = <String, String>{
      'INSUFFICIENT_WALLET_BALANCE': 'Your FAHH Wallet balance is too low for escrow. Top up or choose Cash on Delivery.',
      'COD_FLOAT_LIMIT_EXCEEDED': 'This cash-on-delivery job would exceed your COD float limit. Settle an active COD trip first.',
      'PARCEL_NOT_AVAILABLE': 'Another Captain just accepted this drop. Refresh the radar for more.',
      'CAPTAIN_KYC_NOT_APPROVED': 'Your Captain verification is still pending. You can earn once approved.',
      'ROUTE_NOT_ACTIVE':
          'This route is no longer live. Set a new route to keep earning.',
      'ROUTE_EXPIRED': 'This route has expired. Broadcast a fresh route.',
      'PARCEL_OFF_ROUTE': 'That parcel is outside your route corridor.',
      'PARCEL_BACKTRACKS_ROUTE':
          'That parcel would send you backwards along your route.',
      'DETOUR_EXCEEDS_ROUTE_LIMIT':
          'The detour is larger than your route setting allows.',
      'INVALID_PICKUP_OTP':
          'That pickup code is incorrect. Ask the Sender for the 4 digits.',
      'INVALID_DELIVERY_OTP': 'That delivery code is incorrect. Ask the recipient for the 4 digits.',
      'POD_PHOTO_REQUIRED':
          'A proof-of-delivery photo is required before completing.',
      'PARCEL_NOT_FOUND':
          'That parcel could not be found. It may have been removed.',
      'NOT_ASSIGNED_CAPTAIN': 'This trip is not assigned to your account.',
      'INVALID_PARCEL_STATE':
          'This parcel has already moved to another stage. Refresh.',
      'NOT_AUTHORIZED_TO_VIEW_OTP': 'Only the Sender can view this code.',
      'WALLET_LEDGER_IS_APPEND_ONLY': 'Wallet entries cannot be edited.',
      'INVALID_PARCEL_STATUS_TRANSITION':
          'This parcel can no longer be changed.',
    };
    for (final entry in known.entries) {
      if (raw.contains(entry.key)) return entry.value;
    }
    if (error.code == 'PGRST202') {
      return 'The FAHH database is missing an RPC. Apply the Supabase migrations and try again.';
    }
    if (error.code == '42501' || error.code == 'PGRST301') {
      return 'You do not have permission to do that yet.';
    }
    if (error.code == 'PGRST116') {
      return 'No matching record was found.';
    }
    if (raw.contains('BUCKET_NOT_FOUND') || raw.contains('BUCKET NOT FOUND')) {
      return 'Photo storage is not provisioned. Apply the FAHH Supabase migrations.';
    }
    return error.message;
  }

  if (error is StorageException) {
    final message = error.message.toLowerCase();
    if (message.contains('bucket not found')) {
      return 'Photo storage is not provisioned. Apply the FAHH Supabase migrations.';
    }
    if (message.contains('payload too large') ||
        message.contains('too large')) {
      return 'That photo is larger than 10 MB. Try again with a closer, clearer shot.';
    }
    if (message.contains('mime')) {
      return 'That file type is not supported. Use a JPG, PNG or WebP image.';
    }
    if (message.contains('duplicate')) {
      return 'This photo already exists. Retake it or continue.';
    }
    return error.message;
  }

  if (error is SocketException ||
      error is TimeoutException ||
      error is HttpException) {
    return 'No connection to FAHH. Check your internet and try again.';
  }

  final text = error.toString();
  if (text.contains('SocketException') || text.contains('Failed host lookup')) {
    return 'No connection to FAHH. Check your internet and try again.';
  }
  if (text.contains('permission') && text.contains('location')) {
    return 'FAHH needs location access for this action. Enable it in Settings.';
  }
  return 'Something went wrong. Please try again.';
}
