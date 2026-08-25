import 'dart:convert';
import 'package:crypto/crypto.dart';

/// PCI DSS Helper enforcing compliance standards:
/// 1. Requirement 3.3: Mask PAN when displayed (only first 6 and last 4 digits maximum, standard is **** 1234)
/// 2. Requirement 3.2: Do NOT store sensitive authentication data (CAV2/CVC2/CVV2/CID or PIN blocks)
/// 3. Tokenization & Hashing utilities
class PciDssHelper {
  /// Masks a Primary Account Number (PAN). Returns format '•••• •••• •••• 1234'
  static String maskCardNumber(String rawCardNumber) {
    final cleaned = rawCardNumber.replaceAll(RegExp(r'\s+|-'), '');
    if (cleaned.length < 4) return '••••';
    final last4 = cleaned.substring(cleaned.length - 4);
    return '•••• •••• •••• $last4';
  }

  /// Hashes sensitive strings (e.g. user PINs/passwords) using SHA-256 with salt
  static String hashPin(String pin, {String salt = 'OpenPOS_Secure_Salt_2026'}) {
    final bytes = utf8.encode('$salt:$pin');
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  /// Validates that sensitive authentication data is never persisted
  static bool sanitizePayloadForStorage(Map<String, dynamic> payload) {
    const forbiddenKeys = ['cvv', 'cvc', 'cvv2', 'pin', 'track2', 'magstripe'];
    for (final key in forbiddenKeys) {
      if (payload.containsKey(key)) {
        payload.remove(key);
      }
    }
    return true;
  }
}
