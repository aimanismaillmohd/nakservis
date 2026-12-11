/// Malaysian mobile numbers. Mirrors `App\Support\PhoneNumber` in the API.
library;

/// Returns the number in E.164 form (`+60XXXXXXXXX`), or null when it is not
/// a Malaysian mobile number. Accepts 012-345 6789, 60123456789,
/// +60 12-345 6789 and similar.
String? normalizeMalaysianMobile(String? input) {
  if (input == null) return null;
  var digits = input.replaceAll(RegExp(r'\D+'), '');
  if (digits.startsWith('60')) {
    digits = digits.substring(2);
  } else if (digits.startsWith('0')) {
    digits = digits.substring(1);
  }
  // Mobile prefixes 10–19; 011 numbers have 8 digits after the prefix, others 7.
  if (!RegExp(r'^1(1\d{8}|[02-9]\d{7})$').hasMatch(digits)) return null;
  return '+60$digits';
}

/// `+60123456789` → `+60 12-345 6789`; `+601112345678` → `+60 11-1234 5678`.
String formatMalaysianMobile(String e164) {
  if (!e164.startsWith('+60')) return e164;
  final d = e164.substring(3);
  if (d.length == 10) return '+60 ${d.substring(0, 2)}-${d.substring(2, 6)} ${d.substring(6)}';
  if (d.length == 9) return '+60 ${d.substring(0, 2)}-${d.substring(2, 5)} ${d.substring(5)}';
  return e164;
}
