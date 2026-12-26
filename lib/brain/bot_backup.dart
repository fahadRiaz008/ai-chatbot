import 'dart:convert';

import '../data/models.dart';

/// Bot Backup Vault: a portable, checksummed copy of one bot.
///
/// The owner copies the backup text and keeps it anywhere (a note,
/// an email to themselves, a file). Pasting it back — on this
/// device or a new one — restores the website details, every Q&A
/// and the widget look. Leads and conversations are deliberately
/// NOT included: a backup is the bot itself, not visitor data.
class BotBackup {
  const BotBackup._();

  static const format = 'botstudio-backup';
  static const version = 1;

  /// Builds the backup text for [business] with its [knowledge]
  /// and widget [settings]. Pretty-printed so a human can read it.
  static String create({
    required Business business,
    required List<KnowledgeEntry> knowledge,
    required WidgetSettings settings,
    DateTime? now,
  }) {
    final payload = <String, Object?>{
      'business': _businessMap(business),
      'knowledge': [for (final e in knowledge) _knowledgeMap(e)],
      'widget': _widgetMap(settings),
    };
    final envelope = <String, Object?>{
      'format': format,
      'version': version,
      'exportedAt': (now ?? DateTime.now()).toIso8601String(),
      'checksum': checksumOf(payload),
      ...payload,
    };
    return const JsonEncoder.withIndent('  ').convert(envelope);
  }

  /// Parses and validates backup [text] without changing anything,
  /// so the owner sees exactly what would be restored first.
  /// Throws [FormatException] with a plain-English reason.
  static BackupPreview inspect(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      throw const FormatException(
        'Paste your backup text first, then tap Check backup.',
      );
    }
    Object? decoded;
    try {
      decoded = jsonDecode(trimmed);
    } catch (_) {
      throw const FormatException(
        'This does not look like a BotStudio backup. Copy the whole backup text, from the first { to the last }, and paste it again.',
      );
    }
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException(
        'This does not look like a BotStudio backup. Copy the whole backup text and paste it again.',
      );
    }
    if (decoded['format'] != format) {
      throw const FormatException(
        'This text is not a BotStudio backup, so nothing was changed. Paste the backup you copied from the Backup Vault.',
      );
    }
    final backupVersion = decoded['version'];
    if (backupVersion is! int || backupVersion > version) {
      throw const FormatException(
        'This backup was made by a newer version of BotStudio. Update BotStudio first, then restore it.',
      );
    }
    final businessRaw = decoded['business'];
    if (businessRaw is! Map<String, dynamic>) {
      throw const FormatException(
        'This backup is missing the website details, so nothing was changed.',
      );
    }
    final name = _str(businessRaw['name']);
    final botName = _str(businessRaw['botName']);
    if (name.isEmpty || botName.isEmpty) {
      throw const FormatException(
        'This backup is missing the website name or bot name, so nothing was changed.',
      );
    }
    final knowledgeRaw = decoded['knowledge'];
    if (knowledgeRaw is! List) {
      throw const FormatException(
        'This backup is missing the questions and answers, so nothing was changed.',
      );
    }
    final entries = <Map<String, dynamic>>[];
    for (final item in knowledgeRaw) {
      if (item is Map<String, dynamic> && _str(item['question']).isNotEmpty) {
        entries.add(item);
      }
    }
    final widgetRaw = decoded['widget'];
    final widget = widgetRaw is Map<String, dynamic>
        ? widgetRaw
        : <String, dynamic>{};

    // A checksum mismatch means the text was edited or damaged in
    // copying — refuse rather than restore a half-broken bot.
    final storedChecksum = _str(decoded['checksum']);
    var checksumOk = true;
    if (storedChecksum.isNotEmpty) {
      final payload = <String, Object?>{
        'business': businessRaw,
        'knowledge': knowledgeRaw,
        'widget': widget,
      };
      checksumOk = checksumOf(payload) == storedChecksum;
      if (!checksumOk) {
        throw const FormatException(
          'This backup looks damaged or edited (its safety code does not match), so nothing was changed. Copy the original backup text again.',
        );
      }
    }

    final answered = entries.where((e) => _str(e['answer']).isNotEmpty).length;
    final seen = <String>{};
    var duplicates = 0;
    for (final e in entries) {
      final key = _str(e['question']).toLowerCase();
      if (!seen.add(key)) duplicates++;
    }
    final warnings = <String>[
      if (answered < 3)
        'Only $answered answered question${answered == 1 ? '' : 's'} — a bot needs at least 3 to publish.',
      if (entries.length > answered)
        '${entries.length - answered} question${entries.length - answered == 1 ? ' has' : 's have'} no answer yet.',
      if (duplicates > 0)
        '$duplicates duplicate question${duplicates == 1 ? '' : 's'} in this backup.',
      if (_str(businessRaw['ownerWhatsapp']).isEmpty &&
          _str(businessRaw['contactEmail']).isEmpty)
        'No WhatsApp number or email in this backup — visitors will have no way to reach you.',
      if (storedChecksum.isEmpty) 'This backup has no safety code, so it could not be checked for damage.',
    ];

    return BackupPreview(
      business: businessRaw,
      knowledge: entries,
      widget: widget,
      websiteName: name,
      botName: botName,
      mascotVariant: MascotVariants.normalize(
        _str(businessRaw['mascotVariant'], fallback: 'bubble'),
      ),
      platform: _str(businessRaw['platform'], fallback: 'Custom HTML'),
      exportedAt: DateTime.tryParse(_str(decoded['exportedAt'])),
      questionCount: entries.length,
      answeredCount: answered,
      quickQuestionCount: _strList(businessRaw['suggestedQuestions']).length,
      hasWhatsapp: _str(businessRaw['ownerWhatsapp']).isNotEmpty,
      hasEmail: _str(businessRaw['contactEmail']).isNotEmpty,
      checksumOk: checksumOk,
      warnings: warnings,
    );
  }

  /// Short safety code over the payload. FNV-1a — enough to catch
  /// a truncated paste or a hand edit; it is not a password.
  static String checksumOf(Map<String, Object?> payload) {
    final text = jsonEncode(payload);
    var hash = 0x811c9dc5;
    for (final unit in text.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return hash.toRadixString(16).padLeft(8, '0');
  }

  static Map<String, Object?> _businessMap(Business b) => {
    'name': b.name,
    'botName': b.botName,
    'type': b.type.name,
    'customTypeName': b.customTypeName,
    'tagline': b.tagline,
    'greeting': b.greeting,
    'ownerName': b.ownerName,
    'ownerWhatsapp': b.ownerWhatsapp,
    'mascotVariant': b.mascotVariant,
    'colorValue': b.colorValue,
    'websiteUrl': b.websiteUrl,
    'about': b.about,
    'importantInfo': b.importantInfo,
    'contactEmail': b.contactEmail,
    'phone': b.phone,
    'locationHours': b.locationHours,
    'links': b.links,
    'fallback': b.fallback,
    'platform': b.platform,
    'suggestedQuestions': b.suggestedQuestions,
  };

  static Map<String, Object?> _knowledgeMap(KnowledgeEntry e) => {
    'category': e.category,
    'question': e.question,
    'answer': e.answer,
    'keywords': e.keywords,
    'enabled': e.enabled,
    'altPhrasings': e.altPhrasings,
    'buttonLabel': e.buttonLabel,
    'buttonUrl': e.buttonUrl,
  };

  static Map<String, Object?> _widgetMap(WidgetSettings s) => {
    'position': s.position.name,
    'launcherLabel': s.launcherLabel,
    'welcomeText': s.welcomeText,
    'accentColorValue': s.accentColorValue,
    'enabled': s.enabled,
  };

  static String _str(Object? value, {String fallback = ''}) =>
      value is String ? value.trim() : fallback;

  static List<String> _strList(Object? value) => value is List
      ? [
          for (final v in value)
            if (v is String && v.trim().isNotEmpty) v.trim(),
        ]
      : const [];
}

/// What a pasted backup contains — shown before anything changes.
class BackupPreview {
  const BackupPreview({
    required this.business,
    required this.knowledge,
    required this.widget,
    required this.websiteName,
    required this.botName,
    required this.mascotVariant,
    required this.platform,
    required this.exportedAt,
    required this.questionCount,
    required this.answeredCount,
    required this.quickQuestionCount,
    required this.hasWhatsapp,
    required this.hasEmail,
    required this.checksumOk,
    required this.warnings,
  });

  final Map<String, dynamic> business;
  final List<Map<String, dynamic>> knowledge;
  final Map<String, dynamic> widget;
  final String websiteName;
  final String botName;
  final String mascotVariant;
  final String platform;
  final DateTime? exportedAt;
  final int questionCount;
  final int answeredCount;
  final int quickQuestionCount;
  final bool hasWhatsapp;
  final bool hasEmail;
  final bool checksumOk;
  final List<String> warnings;

  /// One-line summary, e.g. for a snackbar after restoring.
  String get summary =>
      '$botName for $websiteName — $answeredCount of $questionCount answers';
}
