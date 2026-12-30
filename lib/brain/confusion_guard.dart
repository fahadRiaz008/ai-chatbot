import '../data/models.dart';
import 'chat_brain.dart';

/// Confusion Guard: answers that steal each other's questions.
///
/// Two answers can both look fine on their own and still fight:
/// a visitor asks about home delivery and gets the delivery-charges
/// answer, because both share the word "delivery" and the wrong one
/// shouts louder. This guard asks the real [ChatBrain] every
/// question the owner taught it — plus each "other ways to ask"
/// phrase — and checks the reply lands on the answer it belongs to.
/// Stolen and lost questions are named in plain English, with the
/// shared words that caused the mix-up and the distinguishing words
/// that can fix it in one tap.
///
/// Fully local and deterministic — no paid API, no network.
enum ProbeOutcome { home, stolen, lost }

class ConfusionProbe {
  const ConfusionProbe({
    required this.entryId,
    required this.question,
    required this.probe,
    required this.outcome,
    required this.winnerQuestion,
    required this.winnerId,
    required this.sharedWords,
    required this.distinguishingWords,
  });

  /// The answer this probe belongs to.
  final String entryId;

  /// That answer's own question, for display.
  final String question;

  /// What was actually asked to the bot.
  final String probe;
  final ProbeOutcome outcome;

  /// When stolen: the question of the answer that wrongly won.
  final String winnerQuestion;
  final String winnerId;

  /// Trigger words both answers share — the cause of the mix-up.
  final List<String> sharedWords;

  /// Words only this answer has; adding them as extra trigger
  /// words helps the bot tell the two apart.
  final List<String> distinguishingWords;

  bool get canStrengthen =>
      outcome != ProbeOutcome.home && distinguishingWords.isNotEmpty;
}

class ConfusionReport {
  const ConfusionReport({required this.probes, required this.score});

  final List<ConfusionProbe> probes;
  final int score;

  int get total => probes.length;
  int get homeCount =>
      probes.where((p) => p.outcome == ProbeOutcome.home).length;
  int get stolenCount =>
      probes.where((p) => p.outcome == ProbeOutcome.stolen).length;
  int get lostCount =>
      probes.where((p) => p.outcome == ProbeOutcome.lost).length;

  List<ConfusionProbe> get problems =>
      probes.where((p) => p.outcome != ProbeOutcome.home).toList();

  /// One problem row per answer, worst first (stolen before lost),
  /// so the owner fixes answers, not individual probes.
  List<ConfusionProbe> get problemAnswers {
    final seen = <String>{};
    final rows = <ConfusionProbe>[];
    final sorted = [...problems]..sort((a, b) {
        int rank(ProbeOutcome o) => o == ProbeOutcome.stolen ? 0 : 1;
        return rank(a.outcome).compareTo(rank(b.outcome));
      });
    for (final probe in sorted) {
      if (seen.add(probe.entryId)) rows.add(probe);
    }
    return rows;
  }

  String get grade => switch (score) {
        >= 95 => 'No mix-ups',
        >= 80 => 'Mostly clear',
        >= 55 => 'Some answers fight',
        _ => 'Visitors get wrong answers',
      };
}

abstract final class ConfusionGuard {
  static ConfusionReport evaluate({
    required Business business,
    required List<KnowledgeEntry> knowledge,
  }) {
    const brain = ChatBrain();
    final active = knowledge
        .where(
          (e) =>
              e.enabled &&
              e.question.trim().isNotEmpty &&
              e.answer.trim().isNotEmpty,
        )
        .toList();

    final probes = <ConfusionProbe>[];
    for (final entry in active) {
      for (final probe in _probesFor(entry)) {
        final reply = brain.respond(
          probe,
          business: business,
          knowledge: knowledge,
        );
        final winner = reply.matchedEntry;
        final outcome = winner == null
            ? ProbeOutcome.lost
            : winner.id == entry.id
                ? ProbeOutcome.home
                : ProbeOutcome.stolen;
        probes.add(
          ConfusionProbe(
            entryId: entry.id,
            question: entry.question.trim(),
            probe: probe,
            outcome: outcome,
            winnerQuestion:
                outcome == ProbeOutcome.stolen ? winner!.question.trim() : '',
            winnerId: outcome == ProbeOutcome.stolen ? winner!.id : '',
            sharedWords: outcome == ProbeOutcome.stolen
                ? _sharedWords(entry, winner!)
                : const [],
            distinguishingWords: outcome == ProbeOutcome.home
                ? const []
                : _distinguishingWords(entry, winner),
          ),
        );
      }
    }

    final score = probes.isEmpty
        ? 0
        : (probes.where((p) => p.outcome == ProbeOutcome.home).length /
                probes.length *
                100)
            .round()
            .clamp(0, 100);
    return ConfusionReport(probes: probes, score: score);
  }

  /// The one-tap fix, applied to the owner's own entries: this
  /// answer gains its distinguishing words as extra trigger words,
  /// and the shared words are trimmed out of the winning answer's
  /// extra words (its question is never touched), so the two stop
  /// shouting over each other. Keywords are rebuilt the same way
  /// the studio rebuilds them on every edit.
  static void strengthen({
    required KnowledgeEntry entry,
    required KnowledgeEntry? winner,
    required ConfusionProbe probe,
  }) {
    if (probe.distinguishingWords.isNotEmpty) {
      final extra = probe.distinguishingWords.join(', ');
      entry.altPhrasings = entry.altPhrasings.trim().isEmpty
          ? extra
          : '${entry.altPhrasings.trim()}, $extra';
    }
    entry.keywords = ChatBrain.tokenize(
      '${entry.question} ${entry.altPhrasings}',
    );
    if (winner != null && probe.sharedWords.isNotEmpty) {
      final shared = probe.sharedWords.toSet();
      final phrases = <String>[];
      for (final part in winner.altPhrasings.split(RegExp(r'[,;\n]'))) {
        final kept = part
            .trim()
            .split(RegExp(r'\s+'))
            .where(
              (w) => w.isNotEmpty && !shared.contains(ChatBrain.normalize(w)),
            )
            .toList();
        if (kept.isNotEmpty) phrases.add(kept.join(' '));
      }
      winner.altPhrasings = phrases.join(', ');
      winner.keywords = ChatBrain.tokenize(
        '${winner.question} ${winner.altPhrasings}',
      );
    }
  }

  /// The owner's own question first, then each "other ways to ask"
  /// phrase (split on commas, semicolons and new lines), de-duplicated.
  static List<String> _probesFor(KnowledgeEntry entry) {
    final probes = <String>[];
    final seen = <String>{};
    void add(String text) {
      final clean = text.trim();
      if (clean.isEmpty) return;
      if (seen.add(ChatBrain.normalize(clean))) probes.add(clean);
    }

    add(entry.question);
    for (final part in entry.altPhrasings.split(RegExp(r'[,;\n]'))) {
      add(part);
    }
    return probes;
  }

  static Set<String> _triggerWords(KnowledgeEntry entry) => {
        ...ChatBrain.tokenize(entry.question),
        ...ChatBrain.tokenize(entry.altPhrasings),
        for (final k in entry.keywords) ...ChatBrain.tokenize(k),
      };

  static List<String> _sharedWords(
    KnowledgeEntry entry,
    KnowledgeEntry winner,
  ) {
    final shared = _triggerWords(entry).intersection(_triggerWords(winner));
    return shared.toList()..sort();
  }

  /// Words this answer owns that the winner does not — up to four,
  /// longest first, so the fix reads like real visitor words.
  static List<String> _distinguishingWords(
    KnowledgeEntry entry,
    KnowledgeEntry? winner,
  ) {
    final mine = {
      ...ChatBrain.tokenize(entry.question),
      ...ChatBrain.tokenize(entry.category),
    };
    final theirs = winner == null ? <String>{} : _triggerWords(winner);
    final already = ChatBrain.tokenize(entry.altPhrasings).toSet();
    final words = mine
        .where((w) => !theirs.contains(w) && !already.contains(w))
        .toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    return words.take(4).toList();
  }
}
