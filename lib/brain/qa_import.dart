import '../data/models.dart';
import 'chat_brain.dart';

/// Bulk Q&A Importer: the owner pastes many questions and answers at
/// once — from a note, a WhatsApp chat, a price list — and BotStudio
/// sorts them into ready-to-add answers before anything is saved.
///
/// Accepted shapes (mixing them in one paste is fine):
///   Q: How much does it cost?
///   A: Prices start from Rs 2,500.
///
///   Do you deliver? | Yes, same day inside the city.
///   What are your hours? => Mon-Sat, 9 AM to 6 PM.
///
///   Where are you located?
///   Main Road, Lahore, near the clock tower.
///
/// Nothing is added by this code: it only previews. Questions the bot
/// already knows, repeats inside the paste, and half-finished pairs
/// are named in plain English so the owner can fix them first.
/// Fully local and deterministic — no paid API, no network.
enum QaImportStatus {
  /// New question with a real answer — safe to add.
  ready,

  /// The bot already has this question, or it repeats in the paste.
  duplicate,

  /// A question with no answer, or an answer with no question.
  incomplete,
}

class QaImportItem {
  const QaImportItem({
    required this.question,
    required this.answer,
    required this.status,
    this.note,
  });

  final String question;
  final String answer;
  final QaImportStatus status;

  /// Plain-English reason, present unless [status] is ready.
  final String? note;

  bool get isReady => status == QaImportStatus.ready;
}

class QaImportPreview {
  const QaImportPreview({required this.items, required this.truncated});

  final List<QaImportItem> items;

  /// True when the paste held more pairs than one import allows.
  final bool truncated;

  int get total => items.length;
  int get readyCount => items.where((i) => i.isReady).length;
  int get duplicateCount =>
      items.where((i) => i.status == QaImportStatus.duplicate).length;
  int get incompleteCount =>
      items.where((i) => i.status == QaImportStatus.incomplete).length;

  List<QaImportItem> get readyItems =>
      items.where((i) => i.isReady).toList(growable: false);
}

abstract final class QaImporter {
  /// One paste can add at most this many pairs, so a stray huge
  /// document cannot flood the bot.
  static const maxPairs = 50;

  static final _questionPrefix = RegExp(
    r'^(?:q|question)\s*[:\-]\s*',
    caseSensitive: false,
  );
  static final _answerPrefix = RegExp(
    r'^(?:a|answer)\s*[:\-]\s*',
    caseSensitive: false,
  );
  static final _numbering = RegExp(r'^\d{1,3}[.)]\s*');

  /// Parses [raw] and checks every pair against [existing] questions.
  static QaImportPreview preview({
    required String raw,
    required List<KnowledgeEntry> existing,
  }) {
    final pairs = _parse(raw);
    final known = <String>{
      for (final e in existing)
        if (ChatBrain.normalize(e.question).isNotEmpty)
          ChatBrain.normalize(e.question),
    };
    final seenInPaste = <String>{};
    final items = <QaImportItem>[];
    var truncated = false;

    for (final pair in pairs) {
      if (items.length >= maxPairs) {
        truncated = true;
        break;
      }
      final question = _tidy(pair.$1);
      final answer = _tidy(pair.$2);
      final key = ChatBrain.normalize(question);

      if (question.isEmpty && answer.isEmpty) continue;
      if (question.isEmpty) {
        items.add(
          QaImportItem(
            question: question,
            answer: answer,
            status: QaImportStatus.incomplete,
            note: 'This answer has no question above it.',
          ),
        );
        continue;
      }
      if (answer.isEmpty) {
        items.add(
          QaImportItem(
            question: question,
            answer: answer,
            status: QaImportStatus.incomplete,
            note:
                'No answer yet — add the answer in your paste, then check again.',
          ),
        );
        continue;
      }
      if (known.contains(key)) {
        items.add(
          QaImportItem(
            question: question,
            answer: answer,
            status: QaImportStatus.duplicate,
            note: 'Your bot already knows this question.',
          ),
        );
        continue;
      }
      if (!seenInPaste.add(key)) {
        items.add(
          QaImportItem(
            question: question,
            answer: answer,
            status: QaImportStatus.duplicate,
            note: 'This question appears twice in your paste.',
          ),
        );
        continue;
      }
      items.add(
        QaImportItem(
          question: question,
          answer: answer,
          status: QaImportStatus.ready,
          note: answer.length < 12
              ? 'Short answer — visitors may want one more line.'
              : null,
        ),
      );
    }
    return QaImportPreview(items: items, truncated: truncated);
  }

  /// Splits the paste into (question, answer) pairs in paste order.
  static List<(String, String)> _parse(String raw) {
    final pairs = <(String, String)>[];
    String? question;
    final answerLines = <String>[];

    void flush() {
      if (question != null || answerLines.isNotEmpty) {
        pairs.add((question ?? '', answerLines.join('\n')));
      }
      question = null;
      answerLines.clear();
    }

    for (final rawLine in raw.replaceAll('\r\n', '\n').split('\n')) {
      var line = rawLine.trim();
      if (line.isEmpty) {
        // A blank line ends a pair only when its answer has started;
        // otherwise it is just spacing between Q and A.
        if (answerLines.isNotEmpty) flush();
        continue;
      }
      line = line.replaceFirst(_numbering, '');

      final inline = _splitInline(line);
      if (inline != null) {
        flush();
        pairs.add(inline);
        continue;
      }

      if (_questionPrefix.hasMatch(line)) {
        flush();
        question = line.replaceFirst(_questionPrefix, '');
        continue;
      }
      if (_answerPrefix.hasMatch(line)) {
        answerLines.add(line.replaceFirst(_answerPrefix, ''));
        continue;
      }

      final looksLikeQuestion = line.endsWith('?');
      if (question == null && answerLines.isEmpty) {
        // First line of a block is the question, "?" or not.
        question = line;
      } else if (looksLikeQuestion && answerLines.isNotEmpty) {
        // A new question starts right after the previous answer,
        // with no blank line between them.
        flush();
        question = line;
      } else {
        answerLines.add(line);
      }
    }
    flush();
    return pairs;
  }

  /// "Question | Answer" and "Question => Answer" on a single line.
  static (String, String)? _splitInline(String line) {
    for (final separator in const ['=>', '|']) {
      final at = line.indexOf(separator);
      if (at > 0) {
        final q = line.substring(0, at).trim();
        final a = line.substring(at + separator.length).trim();
        if (q.isNotEmpty && a.isNotEmpty) return (q, a);
      }
    }
    return null;
  }

  static String _tidy(String text) => text
      .split('\n')
      .map((l) => l.trim())
      .where((l) => l.isNotEmpty)
      .join(' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}
