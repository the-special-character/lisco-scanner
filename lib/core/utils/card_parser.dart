import 'dart:math';

import 'package:lisco_scanner/features/crm/models/extracted_card_data.dart';

class CardParser {
  static final _emailRe = RegExp(r'[\w.+-]+@[\w-]+\.[a-z]{2,}', caseSensitive: false);
  static final _phoneRe = RegExp(r'\+?[\d\s\-().]{7,15}');
  static final _websiteRe = RegExp(r'(https?:\/\/)?(www\.)?[\w-]+\.[a-z]{2,}([\/\?\#]\S*)?',
      caseSensitive: false);
  static final _linkedinRe = RegExp(r'linkedin\.com\/\S+', caseSensitive: false);

  static final _companySuffixRe = RegExp(
    r'\b(inc|ltd|pvt|corp|llp|limited|co\.?)\b',
    caseSensitive: false,
  );

  static final _titleKeywordsRe = RegExp(
    r'\b(manager|director|ceo|cto|cfo|founder|owner|lead|head|engineer|developer|consultant|sales|marketing)\b',
    caseSensitive: false,
  );

  static ExtractedCardData parse(String mergedText, {String? defaultCountry}) {
    final text = mergedText.replaceAll('\r', '\n');
    final lines = text
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList(growable: false);

    String? email;
    for (final m in _emailRe.allMatches(text)) {
      email = m.group(0);
      if (email != null) break;
    }

    final phones = _phoneRe
        .allMatches(text)
        .map((m) => m.group(0)!.trim())
        .map(_normalizePhone)
        .where((p) => p.replaceAll(RegExp(r'\D'), '').length >= 7)
        .toList();

    final mobile = _pickLabeled(lines, labelHints: const ['mobile', 'cell', 'm', 'mob']) ??
        (phones.isNotEmpty ? phones.first : null);
    final work = _pickLabeled(lines, labelHints: const ['tel', 'office', 't', 'ph', 'phone']) ??
        (phones.length > 1 ? phones[1] : null);

    String? website;
    for (final m in _websiteRe.allMatches(text)) {
      final v = m.group(0);
      if (v == null) continue;
      if (_emailRe.hasMatch(v)) continue;
      if (v.toLowerCase().contains('linkedin.com')) continue;
      website = v;
      break;
    }

    String? linkedin;
    for (final m in _linkedinRe.allMatches(text)) {
      linkedin = m.group(0);
      if (linkedin != null) {
        if (!linkedin.toLowerCase().startsWith('http')) {
          linkedin = 'https://$linkedin';
        }
        break;
      }
    }

    final fullName = _guessName(lines, avoid: {email, website, linkedin}.whereType<String>().toSet());
    final jobTitle = _guessJobTitle(lines);
    final company = _guessCompany(lines, avoid: {fullName, jobTitle}.whereType<String>().toSet());

    final addressBlock = _guessAddress(lines);
    final postal = _guessPostal(addressBlock ?? text);

    final extracted = ExtractedCardData(
      fullName: ExtractedField(
        label: 'Full name',
        value: fullName,
        confidence: _confName(fullName),
      ),
      jobTitle: ExtractedField(
        label: 'Job title',
        value: jobTitle,
        confidence: _confKeyword(jobTitle, _titleKeywordsRe),
      ),
      company: ExtractedField(
        label: 'Company',
        value: company,
        confidence: _confCompany(company),
      ),
      email: ExtractedField(
        label: 'Email',
        value: email,
        confidence: email != null ? 0.95 : 0.0,
      ),
      mobilePhone: ExtractedField(
        label: 'Mobile phone',
        value: mobile,
        confidence: mobile != null ? 0.85 : 0.0,
      ),
      workPhone: ExtractedField(
        label: 'Work phone',
        value: work,
        confidence: work != null ? 0.7 : 0.0,
      ),
      website: ExtractedField(
        label: 'Website',
        value: website,
        confidence: website != null ? 0.7 : 0.0,
      ),
      linkedin: ExtractedField(
        label: 'LinkedIn',
        value: linkedin,
        confidence: linkedin != null ? 0.8 : 0.0,
      ),
      address: ExtractedField(
        label: 'Address',
        value: addressBlock,
        confidence: addressBlock != null ? 0.55 : 0.0,
      ),
      city: const ExtractedField(label: 'City', value: null, confidence: 0),
      state: const ExtractedField(label: 'State', value: null, confidence: 0),
      country: ExtractedField(
        label: 'Country',
        value: defaultCountry,
        confidence: (defaultCountry ?? '').isNotEmpty ? 0.4 : 0.0,
      ),
      postalCode: ExtractedField(
        label: 'Postal code',
        value: postal,
        confidence: postal != null ? 0.6 : 0.0,
      ),
      overallConfidence: 0,
    );

    final overall = _overall(extracted);
    return extracted.copyWith(overallConfidence: overall);
  }

  static double _overall(ExtractedCardData data) {
    final fields = data.allFields;
    if (fields.isEmpty) return 0;
    final sum = fields.map((f) => f.confidence).reduce((a, b) => a + b);
    return sum / fields.length;
  }

  static String _normalizePhone(String raw) {
    return raw.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static String? _pickLabeled(List<String> lines, {required List<String> labelHints}) {
    for (final line in lines) {
      final lower = line.toLowerCase();
      if (!labelHints.any((h) => lower.startsWith(h) || lower.contains('$h:'))) continue;
      final match = _phoneRe.firstMatch(line);
      if (match != null) return _normalizePhone(match.group(0)!);
    }
    return null;
  }

  static String? _guessName(List<String> lines, {required Set<String> avoid}) {
    for (final line in lines.take(6)) {
      if (avoid.any((a) => a.isNotEmpty && line.contains(a))) continue;
      if (_emailRe.hasMatch(line) || _websiteRe.hasMatch(line) || _phoneRe.hasMatch(line)) continue;
      if (line.length < 3 || line.length > 40) continue;
      if (!_looksLikePersonName(line)) continue;
      return _toTitleCase(line);
    }
    return null;
  }

  static bool _looksLikePersonName(String s) {
    final words = s.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.length < 2 || words.length > 4) return false;
    if (words.any((w) => w.length == 1)) return false;
    if (s.toUpperCase() == s && s.length > 10) return false;
    return true;
  }

  static String _toTitleCase(String s) {
    return s
        .split(RegExp(r'\s+'))
        .map(
          (w) => w.isEmpty
              ? w
              : w[0].toUpperCase() + w.substring(1).toLowerCase(),
        )
        .join(' ');
  }

  static String? _guessJobTitle(List<String> lines) {
    for (final line in lines.take(12)) {
      if (_titleKeywordsRe.hasMatch(line)) return line;
    }
    return null;
  }

  static String? _guessCompany(List<String> lines, {required Set<String> avoid}) {
    for (final line in lines.take(12)) {
      if (avoid.contains(line)) continue;
      if (_companySuffixRe.hasMatch(line)) return line;
    }
    // fallback: take an all-caps longer line (often company)
    for (final line in lines.take(12)) {
      if (avoid.contains(line)) continue;
      if (line.length >= 6 && line == line.toUpperCase() && !RegExp(r'\d').hasMatch(line)) {
        return _toTitleCase(line);
      }
    }
    return null;
  }

  static String? _guessAddress(List<String> lines) {
    // Heuristic: longest block (2-4 lines) near the bottom with commas/digits.
    final candidates = <String>[];
    for (int i = 0; i < lines.length; i++) {
      final line = lines[i];
      final looksAddressy = line.contains(',') || RegExp(r'\d').hasMatch(line);
      if (!looksAddressy) continue;

      final block = <String>[line];
      for (int j = i + 1; j < min(lines.length, i + 4); j++) {
        final next = lines[j];
        if (next.length < 6) break;
        if (_emailRe.hasMatch(next) || _phoneRe.hasMatch(next) || _websiteRe.hasMatch(next)) break;
        block.add(next);
      }
      if (block.length >= 2) candidates.add(block.join('\n'));
    }
    if (candidates.isEmpty) return null;
    candidates.sort((a, b) => b.length.compareTo(a.length));
    return candidates.first;
  }

  static String? _guessPostal(String text) {
    final india = RegExp(r'\b\d{6}\b');
    final us = RegExp(r'\b\d{5}(-\d{4})?\b');
    return india.firstMatch(text)?.group(0) ?? us.firstMatch(text)?.group(0);
  }

  static double _confName(String? name) {
    if (name == null || name.trim().isEmpty) return 0;
    final words = name.trim().split(RegExp(r'\s+'));
    return words.length >= 2 ? 0.7 : 0.4;
  }

  static double _confCompany(String? company) {
    if (company == null || company.trim().isEmpty) return 0;
    if (_companySuffixRe.hasMatch(company)) return 0.75;
    return 0.55;
  }

  static double _confKeyword(String? value, RegExp keywords) {
    if (value == null || value.trim().isEmpty) return 0;
    return keywords.hasMatch(value) ? 0.7 : 0.45;
  }

  static Map<String, String> splitName(String? fullName) {
    final name = (fullName ?? '').trim();
    if (name.isEmpty) return const {'first_name': '', 'last_name': ''};
    final parts = name.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.length == 1) return {'first_name': parts.first, 'last_name': ''};
    return {
      'first_name': parts.sublist(0, parts.length - 1).join(' '),
      'last_name': parts.last,
    };
  }
}

