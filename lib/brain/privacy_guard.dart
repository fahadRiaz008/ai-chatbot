import '../data/models.dart';

/// Privacy Shield: everything the owner teaches the bot travels
/// inside the copied embed code, so anything private pasted into an
/// answer — a CNIC number, a bank IBAN, a card number, a password,
/// an internal staff note — would be readable by every visitor.
/// This scans exactly the text that gets published (website details
/// + switched-on answers; contact email, phone and WhatsApp are
/// meant to be public and are never flagged) and names each risky
/// item in plain English, masked so the shield itself never shows
/// the secret. One tap hides the item from visitors.
///
/// Pure logic; evaluating never mutates owner data. Only [hide]
/// changes text, and only the exact risky item.
enum PrivacySeverity { critical, warning }

enum PrivacyKind { cnic, iban, card, secret, accountNumber, internalNote }

extension PrivacyKindLabel on PrivacyKind {
  String get label => switch (this) {
    PrivacyKind.cnic => 'CNIC / ID number',
    PrivacyKind.iban => 'Bank IBAN',
    PrivacyKind.card => 'Card number',
    PrivacyKind.secret => 'Password or secret code',
    PrivacyKind.accountNumber => 'Long account number',
    PrivacyKind.internalNote => 'Internal note',
  };

  String get advice => switch (this) {
    PrivacyKind.cnic =>
      'An ID number should never be public. Hide it before publishing.',
    PrivacyKind.iban =>
      'Visitors can read this bank account in your embed code. '
          'Share payment details privately instead.',
    PrivacyKind.card =>
      'A full card number must never sit in a public bot answer.',
    PrivacyKind.secret =>
      'A password or code in the bot can be read by anyone who '
          'opens your website code.',
    PrivacyKind.accountNumber =>
      'This long number looks like an account number. Check it '
          'is really meant for visitors.',
    PrivacyKind.internalNote =>
      'This reads like a note for your own team, not for visitors.',
  };
}

class PrivacyFinding {
  const PrivacyFinding({
    required this.kind,
    required this.severity,
    required this.sourceLabel,
    required this.masked,
    required this.match,
    this.entryId,
    this.field = '',
  });

  final PrivacyKind kind;
  final PrivacySeverity severity;

  /// Where it was found, e.g. 'Important information' or the
  /// question whose answer holds it.
  final String sourceLabel;

  /// The risky item with its middle hidden — safe to show.
  final String masked;

  /// The exact text to remove when the owner taps hide. Never
  /// displayed in full.
  final String match;

  /// Set when the item lives in a Q&A entry.
  final String? entryId;

  /// Which field holds it: a business field name ('about',
  /// 'importantInfo', …) or an entry field ('answer', 'question').
  final String field;
}

class PrivacyReport {
  const PrivacyReport({required this.findings, required this.scannedCount});

  final List<PrivacyFinding> findings;

  /// How many published text pieces were scanned.
  final int scannedCount;

  int get criticalCount =>
      findings.where((f) => f.severity == PrivacySeverity.critical).length;
  int get warningCount =>
      findings.where((f) => f.severity == PrivacySeverity.warning).length;

  int get score {
    final raw = 100 - criticalCount * 25 - warningCount * 10;
    return raw < 0 ? 0 : raw;
  }

  String get grade => findings.isEmpty
      ? 'Safe to publish'
      : criticalCount > 0
      ? 'Do not publish yet'
      : 'Check before publishing';
}

class _Source {
  const _Source(this.label, this.field, this.text, [this.entryId]);
  final String label;
  final String field;
  final String text;
  final String? entryId;
}

abstract final class PrivacyGuard {
  static const hiddenMark = '[hidden for privacy]';

  static final _cnic = RegExp(r'\b\d{5}-\d{7}-\d\b');
  static final _iban = RegExp(
    r'\bPK\d{2}\s?[A-Z]{4}(?:\s?\d{4}){4}\b',
    caseSensitive: false,
  );
  static final _groupedDigits = RegExp(
    r'\b\d{4}(?:[ -]\d{4}){2,3}(?:[ -]\d{1,4})?\b',
  );
  static final _longDigits = RegExp(r'\b\d{14,}\b');
  static final _secret = RegExp(
    r'\b(password|passcode|pin code|otp|secret key|api key)\b\s*(?:is|:|=)?\s*([A-Za-z0-9@#_.\-]{3,})',
    caseSensitive: false,
  );
  static final _internal = RegExp(
    r'\b(do not share|don.t share|internal only|staff only|private note|for internal use)\b',
    caseSensitive: false,
  );

  static PrivacyReport evaluate({
    required Business business,
    required List<KnowledgeEntry> knowledge,
  }) {
    final sources = <_Source>[
      _Source('About your website', 'about', business.about),
      _Source('Welcome message', 'greeting', business.greeting),
      _Source('Important information', 'importantInfo', business.importantInfo),
      _Source('Location & hours', 'locationHours', business.locationHours),
      _Source('Useful links', 'links', business.links),
      _Source('Fallback message', 'fallback', business.fallback),
      for (final e in knowledge.where((e) => e.enabled)) ...[
        _Source('"${e.question}"', 'answer', e.answer, e.id),
        _Source('"${e.question}"', 'question', e.question, e.id),
      ],
    ];

    final findings = <PrivacyFinding>[];
    var scanned = 0;
    for (final source in sources) {
      if (source.text.trim().isEmpty) continue;
      scanned++;
      findings.addAll(_scan(source));
    }
    findings.sort((a, b) => a.severity.index.compareTo(b.severity.index));
    return PrivacyReport(findings: findings, scannedCount: scanned);
  }

  static List<PrivacyFinding> _scan(_Source source) {
    final text = source.text;
    final found = <PrivacyFinding>[];
    final claimed = <(int, int)>[];

    void add(
      PrivacyKind kind,
      PrivacySeverity severity,
      Match m, {
      String? hideText,
    }) {
      if (claimed.any((c) => m.start < c.$2 && m.end > c.$1)) return;
      claimed.add((m.start, m.end));
      found.add(
        PrivacyFinding(
          kind: kind,
          severity: severity,
          sourceLabel: source.label,
          masked: _mask(hideText ?? m.group(0)!),
          match: hideText ?? m.group(0)!,
          entryId: source.entryId,
          field: source.field,
        ),
      );
    }

    for (final m in _cnic.allMatches(text)) {
      add(PrivacyKind.cnic, PrivacySeverity.critical, m);
    }
    for (final m in _iban.allMatches(text)) {
      add(PrivacyKind.iban, PrivacySeverity.critical, m);
    }
    for (final m in _groupedDigits.allMatches(text)) {
      final digits = m.group(0)!.replaceAll(RegExp(r'\D'), '');
      if (digits.length >= 13 && digits.length <= 19 && _luhn(digits)) {
        add(PrivacyKind.card, PrivacySeverity.critical, m);
      }
    }
    for (final m in _secret.allMatches(text)) {
      // "password" in a sentence like "reset your password" has no
      // code after it; only flag when a value really follows.
      final value = m.group(2)!;
      if (_commonWords.contains(value.toLowerCase())) continue;
      add(PrivacyKind.secret, PrivacySeverity.critical, m, hideText: value);
    }
    for (final m in _longDigits.allMatches(text)) {
      add(PrivacyKind.accountNumber, PrivacySeverity.warning, m);
    }
    for (final m in _internal.allMatches(text)) {
      add(
        PrivacyKind.internalNote,
        PrivacySeverity.warning,
        m,
        hideText: _sentenceAround(text, m.start, m.end),
      );
    }
    return found;
  }

  /// Words that can follow "password" without being a secret.
  static const _commonWords = {
    'reset',
    'recovery',
    'field',
    'protected',
    'manager',
    'policy',
    'the',
    'your',
    'and',
    'for',
    'with',
  };

  static String _sentenceAround(String text, int start, int end) {
    var from = start;
    while (from > 0 && !'.!?\n'.contains(text[from - 1])) {
      from--;
    }
    var to = end;
    while (to < text.length && !'.!?\n'.contains(text[to])) {
      to++;
    }
    if (to < text.length && text[to] != '\n') to++;
    return text.substring(from, to).trim();
  }

  static String _mask(String value) {
    final v = value.trim();
    if (v.length <= 4) return '••••';
    return '${v.substring(0, 2)}••••${v.substring(v.length - 2)}';
  }

  static bool _luhn(String digits) {
    var sum = 0;
    var doubleIt = false;
    for (var i = digits.length - 1; i >= 0; i--) {
      var d = digits.codeUnitAt(i) - 48;
      if (doubleIt) {
        d *= 2;
        if (d > 9) d -= 9;
      }
      sum += d;
      doubleIt = !doubleIt;
    }
    return sum % 10 == 0;
  }

  /// Hide the risky item: numbers and secret values become
  /// [hiddenMark]; an internal-note sentence is removed whole.
  /// Returns true when something changed.
  static bool hide({
    required Business business,
    required List<KnowledgeEntry> knowledge,
    required PrivacyFinding finding,
  }) {
    String clean(String text) {
      if (!text.contains(finding.match)) return text;
      final replacement = finding.kind == PrivacyKind.internalNote
          ? ''
          : hiddenMark;
      return text
          .replaceFirst(finding.match, replacement)
          .replaceAll(RegExp(r' {2,}'), ' ')
          .trim();
    }

    if (finding.entryId != null) {
      final entry = knowledge.where((e) => e.id == finding.entryId).firstOrNull;
      if (entry == null) return false;
      if (finding.field == 'answer') {
        final next = clean(entry.answer);
        if (next == entry.answer) return false;
        entry.answer = next;
        return true;
      }
      final next = clean(entry.question);
      if (next == entry.question) return false;
      entry.question = next;
      return true;
    }

    switch (finding.field) {
      case 'about':
        return _apply(() => business.about, (v) => business.about = v, clean);
      case 'greeting':
        return _apply(
          () => business.greeting,
          (v) => business.greeting = v,
          clean,
        );
      case 'importantInfo':
        return _apply(
          () => business.importantInfo,
          (v) => business.importantInfo = v,
          clean,
        );
      case 'locationHours':
        return _apply(
          () => business.locationHours,
          (v) => business.locationHours = v,
          clean,
        );
      case 'links':
        return _apply(() => business.links, (v) => business.links = v, clean);
      case 'fallback':
        return _apply(
          () => business.fallback,
          (v) => business.fallback = v,
          clean,
        );
    }
    return false;
  }

  static bool _apply(
    String Function() get,
    void Function(String) set,
    String Function(String) clean,
  ) {
    final next = clean(get());
    if (next == get()) return false;
    set(next);
    return true;
  }
}
