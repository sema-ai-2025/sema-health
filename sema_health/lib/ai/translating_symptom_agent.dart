import '../domain/triage/triage_input.dart' show BioProfile;
import '../ml/mt.dart';
import 'chat_agent.dart';
import 'sema_reply.dart';
import 'symptom_agent.dart';

/// A [SymptomAgent] wrapper that bridges a non-English UI locale to the
/// English-only inner pipeline via NLLB-200 MT.
///
/// Pipeline:
///
/// ```
/// user text (sw / tw)
///   → translator.translate(local → eng_Latn)
///     → inner SymptomAgent.respondStream  (extractor, triage, Gemma all see English)
///       ⤺ stream of progressive English AgentTurns — buffered, not surfaced
///   ← final English AgentTurn (post-guard)
///   → translator.translate(eng_Latn → local) on headline / body / steps / donts
/// ⇒ one localized AgentTurn yielded.
/// ```
///
/// Streaming caveat. We surface only the final reply to the user (with
/// a localized "thinking" placeholder up front). Per-token MT would re-
/// translate incomplete sentences and look terrible — and the no-cache
/// NLLB decoder is too slow to amortize across 30+ verbalizer chunks.
/// The user-perceived flow becomes: send → placeholder appears
/// immediately → fully-translated reply appears once Gemma + MT settle.
///
/// [activate] returns a wrapping translating agent only when the locale
/// has an NLLB language code (`sw`, `tw`, `yo`, `fr`); for `en` and
/// for unsupported codes (e.g. `ga`) callers should keep using the
/// inner agent directly.
class TranslatingSymptomAgent implements ChatAgent {
  TranslatingSymptomAgent({
    required this.inner,
    required this.translator,
    required this.userLang,
    String? thinkingHeadline,
  }) : _thinkingHeadline = thinkingHeadline ??
            _defaultThinkingHeadlineFor(userLang);

  /// English-only deterministic + Gemma agent.
  final SymptomAgent inner;

  /// NLLB translator. Loaded lazily on first turn.
  final Translator translator;

  /// NLLB language token for the user's locale, e.g. `swh_Latn`,
  /// `aka_Latn`. Always non-English — passing English here would round-
  /// trip text needlessly.
  final String userLang;

  static const String _english = 'eng_Latn';
  final String _thinkingHeadline;

  /// Greeting passes through the inner formatter (which already honours
  /// the active locale via SemaStrings) so we don't burn an MT call on
  /// the post-onboarding "Karibu" line.
  @override
  SemaReply greeting(BioProfile? profile) => inner.greeting(profile);

  /// Run a turn end-to-end. Yields exactly two events for every
  /// non-empty input:
  ///   1. A localized placeholder so the chat bubble pops immediately.
  ///   2. The fully-translated final reply (post-MT, post-guard).
  ///
  /// Empty input short-circuits to the inner agent's clarifying-question
  /// fallback, translated once.
  @override
  Stream<AgentTurn> respondStream({
    required String userText,
    required BioProfile? profile,
  }) async* {
    final trimmed = userText.trim();
    if (trimmed.isEmpty) {
      // Drain the inner clarifier (single-event stream) and translate it.
      final inner0 = await inner.respond(userText: trimmed, profile: profile);
      yield await _translateTurn(inner0);
      return;
    }

    // Cold-load the translator. We don't lazy-load it inside translate()
    // because the encoder load is multi-second and we want the user to
    // see the placeholder bubble before that latency accrues.
    if (!translator.isLoaded) {
      try {
        await translator.load();
      } catch (e) {
        // MT unavailable → degrade gracefully. Pass the raw text to
        // Gemma; reply will come back in English. Better than blocking
        // the chat entirely.
        yield* _passthrough(trimmed, profile);
        return;
      }
    }

    // 1. Placeholder — gives the chat something to render immediately
    //    while we run encode → encoder → 30-step decoder loop.
    yield AgentTurn(
      reply: SemaReply(
        tone: ReplyTone.calm,
        headline: _thinkingHeadline,
        body: '',
      ),
      extracted: const {},
    );

    // 2. Translate user input local → English.
    final String englishInput;
    try {
      englishInput = await translator.translate(
        trimmed,
        src: userLang,
        tgt: _english,
      );
    } catch (_) {
      yield* _passthrough(trimmed, profile);
      return;
    }
    if (englishInput.trim().isEmpty) {
      yield* _passthrough(trimmed, profile);
      return;
    }

    // 3. Drain the inner stream, keeping only the last (post-guard) turn.
    AgentTurn? finalTurn;
    try {
      await for (final t
          in inner.respondStream(userText: englishInput, profile: profile)) {
        finalTurn = t;
      }
    } catch (_) {
      yield* _passthrough(trimmed, profile);
      return;
    }
    if (finalTurn == null) return;

    // 4. Translate the user-visible fields back to the local language.
    yield await _translateTurn(finalTurn);
  }

  /// Future-shaped variant for non-streaming callers. Drains the stream
  /// and returns the last emission.
  @override
  Future<AgentTurn> respond({
    required String userText,
    required BioProfile? profile,
  }) async {
    AgentTurn? last;
    await for (final t in respondStream(userText: userText, profile: profile)) {
      last = t;
    }
    return last!;
  }

  /// Translate every user-visible string field on a single turn. Steps
  /// and donts go in one batched call each (joined on a marker the model
  /// won't merge across) to avoid paying the per-call encoder fixed cost
  /// for every line.
  Future<AgentTurn> _translateTurn(AgentTurn turn) async {
    final r = turn.reply;

    final headline = r.headline.isEmpty
        ? r.headline
        : await _safeTranslate(r.headline);
    final body = r.body.isEmpty ? r.body : await _safeTranslate(r.body);
    final steps = await _translateSteps(r.steps);
    final donts = await _translateLines(r.donts);
    final ctaLabel = r.cta == null ? null : await _safeTranslate(r.cta!.label);

    return AgentTurn(
      reply: r.copyWith(
        headline: headline,
        body: body,
        steps: steps,
        donts: donts,
        cta: r.cta == null
            ? null
            : ReplyCta(
                kind: r.cta!.kind,
                label: ctaLabel ?? r.cta!.label,
                entryRef: r.cta!.entryRef,
              ),
      ),
      extracted: turn.extracted,
      vitals: turn.vitals,
      guardViolation: turn.guardViolation,
    );
  }

  Future<List<SemaReplyStep>> _translateSteps(List<SemaReplyStep> steps) async {
    if (steps.isEmpty) return steps;
    final translated = await _translateLines([for (final s in steps) s.text]);
    return [
      for (var i = 0; i < steps.length; i++)
        SemaReplyStep(
          order: steps[i].order,
          text: translated[i],
          critical: steps[i].critical,
        ),
    ];
  }

  /// Translate a list of short lines individually. We considered batching
  /// via a marker token but NLLB has no guaranteed pass-through token,
  /// and the alternative (joining with a separator the model paraphrases)
  /// scrambles the round-trip. Per-line is more calls but reliable.
  Future<List<String>> _translateLines(List<String> lines) async {
    final out = <String>[];
    for (final line in lines) {
      out.add(line.isEmpty ? line : await _safeTranslate(line));
    }
    return out;
  }

  /// Best-effort translate; on failure return the English source so the
  /// user still sees content (degraded, but readable to bilingual users).
  Future<String> _safeTranslate(String english) async {
    try {
      final out = await translator.translate(
        english,
        src: _english,
        tgt: userLang,
      );
      return out.isEmpty ? english : out;
    } catch (_) {
      return english;
    }
  }

  /// MT-bypass path: emit the English-pipeline output as-is. Used when
  /// translation fails so the chat doesn't dead-end.
  Stream<AgentTurn> _passthrough(String userText, BioProfile? profile) async* {
    await for (final t
        in inner.respondStream(userText: userText, profile: profile)) {
      yield t;
    }
  }

  /// Hardcoded one-shot placeholder copy per supported NLLB locale, so
  /// the bubble pops without burning an MT call on the same string every
  /// turn. Falls back to English when we don't have a curated phrase.
  static String _defaultThinkingHeadlineFor(String nllbLang) {
    switch (nllbLang) {
      case 'swh_Latn':
        return 'Hebu nifikirie hili pamoja nawe';
      case 'aka_Latn':
        return 'Ma me ne wo nsusuw eyi ho';
      case 'yor_Latn':
        return 'Jẹ́ kí n ronú lórí èyí pẹ̀lú rẹ';
      case 'fra_Latn':
        return 'Laissez-moi y réfléchir avec vous';
      default:
        return 'Let me think this through with you';
    }
  }
}
