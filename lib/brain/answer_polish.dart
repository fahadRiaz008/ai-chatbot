import '../data/models.dart';

/// Answer Polish Studio: a friendly editor for the owner's own words.
///
/// The bot replies in the owner's exact words, so messy typing goes
/// straight to visitors: "yes we deliver same day!!", ALL-CAPS
/// shouting, a question with no question mark, a one-word answer, or
/// a long wall of text with no next step. This checker finds those
/// weak spots and prepares a *safe* polished version — spacing,
/// punctuation, capital letters, repeated words — shown as a
/// preview first. Meaning is never invented: short, long, or
/// next-step problems are advice for the owner, not auto-edits.
///
/// Fully local and deterministic — no paid API, no network.
enum PolishKind {
  /// Safe automatic fix is ready in the preview.
  fixable,

  /// Owner should improve this by hand; nothing auto-changed.
  advice,
}

class PolishIssue {
  const PolishIssue(this.kind, this.message);
  final PolishKind kind;
  final String message;
}

class PolishItem {
  const PolishItem({
    required this.entryId,
    required this.question,
    required this.answer,
    required this.polishedQuestion,
    required this.polishedAnswer,
    required this.issues,
  });

  final String entryId;
  final String question;
  final String answer;
  final String polishedQuestion;
  final String polishedAnswer;
  final List<PolishIssue> issues;

  bool get hasSafeFix =>
      polishedQuestion != question || polishedAnswer != answer;
  bool get hasAdvice => issues.any((i) => i.kind == PolishKind.advice);
  bool get isClean => issues.isEmpty;
}

class PolishReport {
  const PolishReport({required this.items});

  final List<PolishItem> items;

  int get total => items.length;
  int get cleanCount => items.where((i) => i.isClean).length;
  int get fixableCount => items.where((i) => i.hasSafeFix).length;
  int get adviceCount => items.where((i) => i.hasAdvice).length;

  /// 0–100 friendliness score: clean answers earn full marks,
  /// a safe-fixable answer half, advice-only a quarter.
  int get score {
    if (items.isEmpty) return 0;
    var points = 0.0;
    for (final item in items) {
      if (item.isClean) {
        points += 1;
      } else if (item.hasSafeFix && !item.hasAdvice) {
        points += 0.5;
      } else {
        points += 0.25;
      }
    }
    return (points / items.length * 100).round();
  }

  String get grade => switch (score) {
    >= 90 => 'Visitor-ready',
    >= 70 => 'Nearly there',
    >= 45 => 'Needs a polish',
    _ => 'Rough draft',
  };
}

abstract final class AnswerPolish {
  static const _nextStepWords = [
    'whatsapp',
    'call',
    'contact',
    'leave your',
    'visit',
    'book',
    'order',
    'message',
    'email',
    'tap',
    'click',
    'reply',
    'number',
    'get started',
    'sign up',
    'apply',
  ];

  static PolishReport check(List<KnowledgeEntry> entries) {
    final answerCounts = <String, int>{};
    for (final e in entries) {
      final key = e.answer.trim().toLowerCase();
      if (key.isNotEmpty) answerCounts[key] = (answerCounts[key] ?? 0) + 1;
    }
    return PolishReport(
      items: [
        for (final e in entries)
          _checkOne(
            e,
            duplicateAnswer:
                (answerCounts[e.answer.trim().toLowerCase()] ?? 0) > 1,
          ),
      ],
    );
  }

  static PolishItem _checkOne(
    KnowledgeEntry e, {
    required bool duplicateAnswer,
  }) {
    final issues = <PolishIssue>[];
    final polishedQuestion = polishQuestion(e.question);
    final polishedAnswer = polishAnswer(e.answer);

    if (e.question.trim().isEmpty) {
      issues.add(
        const PolishIssue(
          PolishKind.advice,
          'This answer has no question yet.',
        ),
      );
    } else if (polishedQuestion != e.question) {
      issues.add(
        const PolishIssue(
          PolishKind.fixable,
          'Question tidied: capitals, spacing or a missing "?" fixed.',
        ),
      );
    }

    if (e.answer.trim().isEmpty) {
      issues.add(
        const PolishIssue(
          PolishKind.advice,
          'No answer yet — visitors who ask this get the fallback.',
        ),
      );
    } else {
      if (polishedAnswer != e.answer) {
        issues.add(
          PolishIssue(
            PolishKind.fixable,
            _shouting(e.answer)
                ? 'ALL-CAPS softened to friendly sentence case.'
                : 'Answer tidied: spacing, punctuation or repeated words fixed.',
          ),
        );
      }
      final len = e.answer.trim().length;
      if (len < 25) {
        issues.add(
          const PolishIssue(
            PolishKind.advice,
            'Very short — add one helpful detail, like a price, time or place.',
          ),
        );
      }
      if (len > 420) {
        issues.add(
          const PolishIssue(
            PolishKind.advice,
            'Long wall of text — split it or keep only what visitors must know.',
          ),
        );
      }
      final lower = e.answer.toLowerCase();
      final hasNextStep =
          e.buttonUrl.trim().isNotEmpty || _nextStepWords.any(lower.contains);
      if (!hasNextStep && len >= 25) {
        issues.add(
          const PolishIssue(
            PolishKind.advice,
            'No next step — tell visitors what to do next, e.g. leave a number.',
          ),
        );
      }
      if (duplicateAnswer) {
        issues.add(
          const PolishIssue(
            PolishKind.advice,
            'Same answer as another question — make each one specific.',
          ),
        );
      }
    }

    if (!e.enabled) {
      issues.add(
        const PolishIssue(
          PolishKind.advice,
          'Switched off — visitors cannot get this answer.',
        ),
      );
    }
    return PolishItem(
      entryId: e.id,
      question: e.question,
      answer: e.answer,
      polishedQuestion: polishedQuestion,
      polishedAnswer: polishedAnswer,
      issues: issues,
    );
  }

  /// Safe tidy for a visitor question. Never changes its meaning.
  static String polishQuestion(String raw) {
    var text = _tidy(raw);
    if (text.isEmpty) return text;
    text = _capitalizeFirst(text);
    if (!RegExp(r'[?.!]$').hasMatch(text)) text = '$text?';
    return text;
  }

  /// Safe tidy for a bot answer. Never invents facts or a next step.
  static String polishAnswer(String raw) {
    var text = _tidy(raw);
    if (text.isEmpty) return text;
    if (_shouting(text)) text = _sentenceCase(text);
    text = _capitalizeFirst(text);
    if (!RegExp(r'[.!?:]$').hasMatch(text)) text = '$text.';
    return text;
  }

  static String _tidy(String raw) {
    var text = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
    // Repeated word typed twice: "the the" -> "the".
    text = text.replaceAllMapped(
      RegExp(r'\b(\w+)(\s+\1\b)+', caseSensitive: false),
      (m) => m.group(1)!,
    );
    // No space before punctuation, one space after a sentence.
    text = text.replaceAllMapped(RegExp(r'\s+([,.!?;:])'), (m) => m.group(1)!);
    text = text.replaceAllMapped(
      RegExp(r'([.!?])([A-Z])'),
      (m) => '${m.group(1)} ${m.group(2)}',
    );
    // Shouting punctuation: "!!!" -> "!", "...." -> ".".
    text = text.replaceAll(RegExp(r'!{2,}'), '!');
    text = text.replaceAll(RegExp(r'\?{2,}'), '?');
    text = text.replaceAll(RegExp(r'\.{4,}'), '.');
    return text.trim();
  }

  static bool _shouting(String text) {
    final letters = text.replaceAll(RegExp(r'[^A-Za-z]'), '');
    if (letters.length < 12) return false;
    final upper = letters.replaceAll(RegExp(r'[^A-Z]'), '').length;
    return upper / letters.length > 0.7;
  }

  static String _sentenceCase(String text) {
    var out = text.toLowerCase();
    out = out.replaceAllMapped(
      RegExp(r'(^\s*[a-z]|[.!?]\s+[a-z])'),
      (m) => m.group(0)!.toUpperCase(),
    );
    // Keep familiar names looking right after lower-casing.
    const names = {'whatsapp': 'WhatsApp', 'rs': 'Rs', 'pm': 'PM', 'am': 'AM'};
    names.forEach((from, to) {
      out = out.replaceAllMapped(RegExp('\\b$from\\b'), (_) => to);
    });
    return out;
  }

  static String _capitalizeFirst(String text) {
    if (text.isEmpty) return text;
    final first = text[0];
    if (RegExp(r'[a-z]').hasMatch(first)) {
      return first.toUpperCase() + text.substring(1);
    }
    return text;
  }
}
