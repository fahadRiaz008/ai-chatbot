import '../data/models.dart';

/// How serious a link problem is for a visitor who taps it.
enum LinkSeverity { broken, warning }

/// The kind of problem found in a published link or contact detail.
enum LinkIssueKind {
  placeholder,
  missingScheme,
  schemeTypo,
  insecure,
  spaces,
  malformed,
  invalidEmail,
  invalidWhatsapp,
  invalidPhone,
}

extension LinkIssueKindLabel on LinkIssueKind {
  String get label => switch (this) {
    LinkIssueKind.placeholder => 'Placeholder link',
    LinkIssueKind.missingScheme => 'Missing https://',
    LinkIssueKind.schemeTypo => 'Link start is mistyped',
    LinkIssueKind.insecure => 'Not a secure (https) link',
    LinkIssueKind.spaces => 'Spaces inside the link',
    LinkIssueKind.malformed => 'Link does not look complete',
    LinkIssueKind.invalidEmail => 'Email does not look complete',
    LinkIssueKind.invalidWhatsapp => 'WhatsApp number will not open',
    LinkIssueKind.invalidPhone => 'Phone number looks too short',
  };

  String get advice => switch (this) {
    LinkIssueKind.placeholder =>
      'This is example text, not your real address. Replace it '
          'with your own link before publishing.',
    LinkIssueKind.missingScheme =>
      'Without https:// at the start, a visitor tap may go '
          'nowhere. One tap adds it.',
    LinkIssueKind.schemeTypo =>
      'The start of this link is mistyped, so browsers cannot '
          'open it. One tap corrects it.',
    LinkIssueKind.insecure =>
      'Visitors may see a "not secure" warning. One tap '
          'switches it to https.',
    LinkIssueKind.spaces =>
      'Links cannot contain spaces — the tap stops at the '
          'first space. One tap removes them.',
    LinkIssueKind.malformed =>
      'This does not look like a complete web address. Check '
          'it and type the full link.',
    LinkIssueKind.invalidEmail =>
      'Visitors cannot email an address written like this. '
          'Check it for a missing @ or ending.',
    LinkIssueKind.invalidWhatsapp =>
      'Visitor leads open in WhatsApp, but this number is too '
          'short or too long to open. Use your full number '
          'with country code.',
    LinkIssueKind.invalidPhone =>
      'This number looks too short to call. Check the digits.',
  };
}

/// One problem in one published link/contact detail.
class LinkFinding {
  const LinkFinding({
    required this.kind,
    required this.severity,
    required this.sourceLabel,
    required this.field,
    required this.found,
    this.entryId,
    this.fixed,
  });

  final LinkIssueKind kind;
  final LinkSeverity severity;

  /// Plain-English place, e.g. `your "Prices" answer button`.
  final String sourceLabel;

  /// Which field holds it: websiteUrl, links, contactEmail,
  /// ownerWhatsapp, phone, buttonUrl or answer.
  final String field;

  /// The exact text found (a whole field, or one link inside text).
  final String found;

  final String? entryId;

  /// Safe one-tap replacement, or null when only the owner can
  /// know the right value (a placeholder, a wrong number).
  final String? fixed;

  bool get fixable => fixed != null && fixed != found;
}

/// Link Doctor report for the whole bot.
class LinkReport {
  const LinkReport({required this.findings, required this.checkedCount});

  final List<LinkFinding> findings;

  /// Links and contact details actually examined.
  final int checkedCount;

  int get brokenCount =>
      findings.where((f) => f.severity == LinkSeverity.broken).length;
  int get warningCount =>
      findings.where((f) => f.severity == LinkSeverity.warning).length;
  int get fixableCount => findings.where((f) => f.fixable).length;

  int get score {
    final value = 100 - brokenCount * 25 - warningCount * 10;
    return value < 0 ? 0 : value;
  }

  String get grade {
    if (checkedCount == 0) return 'No links to check yet';
    if (findings.isEmpty) return 'Every link looks ready';
    if (brokenCount > 0) return 'Fix before publishing';
    return 'Almost ready';
  }
}

/// Link Doctor: visitors tap the links inside a bot's answers,
/// buttons and contact details — and a mistyped, placeholder or
/// scheme-less link quietly loses that visitor. This scans exactly
/// what gets published (website address, useful links, contact
/// email/phone/WhatsApp, enabled answers and their buttons) and
/// offers a safe one-tap fix wherever the correction is certain.
/// It never guesses a real address: placeholders and wrong numbers
/// are named for the owner to replace. Switched-off answers are
/// not scanned, because visitors never see them.
abstract final class LinkDoctor {
  static final _placeholder = RegExp(
    r'(example\.(com|org|net)|your[-_]?(domain|website|site|link)|'
    r'localhost|127\.0\.0\.1|placeholder|domain\.com|link-here)',
    caseSensitive: false,
  );
  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]{2,}$');
  static final _domainLike = RegExp(
    r'^(www\.)?[a-z0-9-]+(\.[a-z0-9-]+)+(/[^\s]*)?$',
    caseSensitive: false,
  );
  static final _linkToken = RegExp(
    r'(https?://[^\s<>"\)\]]+|www\.[^\s<>"\)\]]+|'
    r'[a-z0-9-]+\.(com|pk|net|org|io|co|shop|store|online|site|'
    r'info|biz|me|app|dev)(/[^\s<>"\)\]]*)?)',
    caseSensitive: false,
  );
  static final _schemeTypo = RegExp(
    r'^(htp|htps|https?;|https?:(?!//)|https?//+)',
    caseSensitive: false,
  );

  static LinkReport evaluate({
    required Business business,
    required List<KnowledgeEntry> knowledge,
  }) {
    final findings = <LinkFinding>[];
    var checked = 0;

    void checkUrl(
      String raw, {
      required String sourceLabel,
      required String field,
      String? entryId,
    }) {
      final value = raw.trim();
      if (value.isEmpty) return;
      checked++;
      final finding = _inspectUrl(
        value,
        sourceLabel: sourceLabel,
        field: field,
        entryId: entryId,
      );
      if (finding != null) findings.add(finding);
    }

    void checkTextLinks(
      String text, {
      required String sourceLabel,
      required String field,
      String? entryId,
    }) {
      for (final match in _linkToken.allMatches(text)) {
        // The domain half of an email address is not a link.
        if (match.start > 0 && text[match.start - 1] == '@') continue;
        var token = match.group(0)!;
        // A full stop ending the sentence is not part of the link.
        token = token.replaceAll(RegExp(r'[.,;:!?]+$'), '');
        if (token.isEmpty) continue;
        checkUrl(
          token,
          sourceLabel: sourceLabel,
          field: field,
          entryId: entryId,
        );
      }
    }

    checkUrl(
      business.websiteUrl,
      sourceLabel: 'your website address (step 1)',
      field: 'websiteUrl',
    );
    checkTextLinks(
      business.links,
      sourceLabel: 'your useful links (step 2)',
      field: 'links',
    );

    final email = business.contactEmail.trim();
    if (email.isNotEmpty) {
      checked++;
      if (_placeholder.hasMatch(email)) {
        findings.add(
          LinkFinding(
            kind: LinkIssueKind.placeholder,
            severity: LinkSeverity.broken,
            sourceLabel: 'your contact email (step 2)',
            field: 'contactEmail',
            found: email,
          ),
        );
      } else if (!_email.hasMatch(email)) {
        final despaced = email.replaceAll(RegExp(r'\s+'), '');
        findings.add(
          LinkFinding(
            kind: LinkIssueKind.invalidEmail,
            severity: LinkSeverity.broken,
            sourceLabel: 'your contact email (step 2)',
            field: 'contactEmail',
            found: email,
            fixed: _email.hasMatch(despaced) ? despaced : null,
          ),
        );
      }
    }

    final whatsapp = business.ownerWhatsapp.trim();
    if (whatsapp.isNotEmpty) {
      checked++;
      if (!_whatsappOpens(whatsapp)) {
        findings.add(
          LinkFinding(
            kind: LinkIssueKind.invalidWhatsapp,
            severity: LinkSeverity.broken,
            sourceLabel: 'your WhatsApp number (step 2)',
            field: 'ownerWhatsapp',
            found: whatsapp,
          ),
        );
      }
    }

    final phone = business.phone.trim();
    if (phone.isNotEmpty) {
      checked++;
      final digits = phone.replaceAll(RegExp(r'\D'), '');
      if (digits.length < 7 || digits.length > 15) {
        findings.add(
          LinkFinding(
            kind: LinkIssueKind.invalidPhone,
            severity: LinkSeverity.warning,
            sourceLabel: 'your phone number (step 2)',
            field: 'phone',
            found: phone,
          ),
        );
      }
    }

    for (final entry in knowledge) {
      if (!entry.enabled) continue;
      final short = entry.question.trim().isEmpty
          ? 'an answer'
          : 'your "${entry.question.trim()}" answer';
      checkTextLinks(
        entry.answer,
        sourceLabel: short,
        field: 'answer',
        entryId: entry.id,
      );
      checkUrl(
        entry.buttonUrl,
        sourceLabel: '$short button',
        field: 'buttonUrl',
        entryId: entry.id,
      );
    }

    // Broken first, so the worst taps are fixed first.
    findings.sort((a, b) {
      final bySeverity = a.severity.index.compareTo(b.severity.index);
      return bySeverity != 0
          ? bySeverity
          : a.sourceLabel.compareTo(b.sourceLabel);
    });
    return LinkReport(findings: findings, checkedCount: checked);
  }

  /// Applies a finding's safe fix in place. Returns false when the
  /// finding has no certain fix or its text is no longer present.
  static bool fix({
    required Business business,
    required List<KnowledgeEntry> knowledge,
    required LinkFinding finding,
  }) {
    final fixed = finding.fixed;
    if (fixed == null) return false;
    switch (finding.field) {
      case 'websiteUrl':
        business.websiteUrl = fixed;
        return true;
      case 'contactEmail':
        business.contactEmail = fixed;
        return true;
      case 'links':
        if (!business.links.contains(finding.found)) return false;
        business.links = business.links.replaceFirst(finding.found, fixed);
        return true;
      case 'answer':
      case 'buttonUrl':
        final entry = knowledge
            .where((e) => e.id == finding.entryId)
            .firstOrNull;
        if (entry == null) return false;
        if (finding.field == 'buttonUrl') {
          entry.buttonUrl = fixed;
          return true;
        }
        if (!entry.answer.contains(finding.found)) return false;
        entry.answer = entry.answer.replaceFirst(finding.found, fixed);
        return true;
      default:
        return false;
    }
  }

  static LinkFinding? _inspectUrl(
    String value, {
    required String sourceLabel,
    required String field,
    String? entryId,
  }) {
    LinkFinding make(
      LinkIssueKind kind,
      LinkSeverity severity, {
      String? fixed,
    }) => LinkFinding(
      kind: kind,
      severity: severity,
      sourceLabel: sourceLabel,
      field: field,
      found: value,
      entryId: entryId,
      fixed: fixed,
    );

    if (value == '#' || _placeholder.hasMatch(value)) {
      return make(LinkIssueKind.placeholder, LinkSeverity.broken);
    }

    // Build the certain correction step by step; the first problem
    // met names the finding, but one tap applies every safe fix.
    var candidate = value;
    LinkIssueKind? kind;
    var severity = LinkSeverity.warning;

    if (candidate.contains(RegExp(r'\s'))) {
      candidate = candidate.replaceAll(RegExp(r'\s+'), '');
      kind ??= LinkIssueKind.spaces;
      severity = LinkSeverity.broken;
    }
    if (_schemeTypo.hasMatch(candidate)) {
      candidate = candidate.replaceFirst(
        RegExp(r'^[a-z]+;?:?/+', caseSensitive: false),
        'https://',
      );
      if (!candidate.contains('://')) {
        candidate = candidate.replaceFirst(
          RegExp(r'^[a-z]+;?:', caseSensitive: false),
          'https://',
        );
      }
      kind ??= LinkIssueKind.schemeTypo;
      severity = LinkSeverity.broken;
    }
    final lower = candidate.toLowerCase();
    if (lower.startsWith('http://')) {
      candidate = 'https://${candidate.substring(7)}';
      kind ??= LinkIssueKind.insecure;
    } else if (!lower.startsWith('https://') &&
        !lower.startsWith('mailto:') &&
        !lower.startsWith('tel:')) {
      if (_domainLike.hasMatch(candidate)) {
        candidate = 'https://$candidate';
        kind ??= LinkIssueKind.missingScheme;
        severity = LinkSeverity.broken;
      } else {
        return make(LinkIssueKind.malformed, LinkSeverity.broken);
      }
    }
    // Trailing punctuation typed into a link field breaks the tap.
    final trimmed = candidate.replaceAll(RegExp(r'[.,;]+$'), '');
    if (trimmed != candidate) {
      candidate = trimmed;
      kind ??= LinkIssueKind.malformed;
    }

    // A host with no dot (https://mysite) cannot open for visitors.
    final host = candidate
        .replaceFirst(RegExp(r'^https?://', caseSensitive: false), '')
        .split('/')
        .first;
    if (!host.contains('.') || host.contains('..')) {
      return make(LinkIssueKind.malformed, LinkSeverity.broken);
    }

    if (kind == null || candidate == value) return null;
    return make(kind, severity, fixed: candidate);
  }

  /// Mirrors the embed rule: a leading 0 becomes Pakistan's 92, a
  /// leading 00 is dropped, and WhatsApp needs 10–15 digits.
  static bool _whatsappOpens(String raw) {
    var digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('00')) digits = digits.substring(2);
    if (digits.startsWith('0')) digits = '92${digits.substring(1)}';
    return digits.length >= 10 && digits.length <= 15;
  }
}
