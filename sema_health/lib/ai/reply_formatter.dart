import '../data/seed/first_aid_models.dart';
import '../domain/triage/severity.dart';
import '../domain/triage/triage_input.dart';
import '../domain/triage/triage_outcome.dart';
import 'sema_reply.dart';

/// Turns a [TriageOutcome] (+ matched first-aid entry, + active bio
/// profile) into a structured [SemaReply] ready for the chat bubble.
///
/// Why a deterministic formatter
/// -----------------------------
/// The architecture is explicit: "the LLM does **not** drive triage;
/// it drives expression. By the time it runs, severity and retrieved
/// context are already decided." This formatter is the safe-default
/// expression layer that runs even without Gemma loaded — every
/// emergency reply is correct and on-rails before the LLM is asked to
/// add warmth.
///
/// When Gemma is wired in (step 9), the verbalizer takes the
/// formatted [SemaReply] as structured context and may rewrite the
/// `body` field for tone. Steps and don'ts stay verbatim from the KG.
class ReplyFormatter {
  const ReplyFormatter();

  /// Build the user-facing reply.
  ///
  /// [outcome] is required; if `null`, callers should use [fallback]
  /// instead. [userText] and [vitalsExtracted] flow into the audit
  /// trail so clinicians can see exactly what Sema saw.
  SemaReply format({
    required TriageOutcome outcome,
    required FirstAidEntry? entry,
    required BioProfile? profile,
    required Set<String> symptomsExtracted,
    required String userText,
    Map<String, num> vitalsExtracted = const {},
  }) {
    final tone = ReplyTone.fromSeverity(outcome.severity);
    final headline = _headlineFor(outcome, entry, profile);
    final body = outcome.recommendation;

    // Steps/don'ts come from the KG entry verbatim. Cap step count so
    // an emergency bubble doesn't become a wall of text — the user can
    // tap into the full first-aid guide for the rest.
    final steps = entry == null
        ? const <SemaReplyStep>[]
        : _stepsFor(entry, outcome.severity);
    final donts = entry?.donts ?? const <String>[];

    final cta = _ctaFor(outcome, entry);

    return SemaReply(
      tone: tone,
      headline: headline,
      body: body,
      steps: steps,
      donts: donts,
      cta: cta,
      entryRef: outcome.entryRef ?? entry?.id,
      citation: outcome.citation,
      audit: ReplyAudit(
        ruleId: outcome.ruleId,
        severity: outcome.severity,
        escalation: outcome.escalation,
        userText: userText,
        symptomsExtracted: symptomsExtracted,
        vitalsExtracted: vitalsExtracted,
        profileAtDecision: profile,
        entryRef: outcome.entryRef ?? entry?.id,
        references: outcome.citation,
      ),
    );
  }

  /// Greeting shown after the bio-profile sheet closes for the first
  /// time. Personalized when [profile.displayName] is set.
  SemaReply greeting(BioProfile? profile) {
    final name = profile?.displayName?.trim();
    final hello = (name != null && name.isNotEmpty)
        ? "Hey — I'm Sema, and I'm here for $name."
        : "Hey — I'm Sema. Glad you're here.";
    return SemaReply(
      tone: ReplyTone.calm,
      headline: hello,
      body: "Just tell me what's going on in your own words — what "
          "hurts, when it started, how it feels. We'll figure it out "
          "together. If something's bleeding or burnt, I can walk you "
          "through first aid step by step.",
    );
  }

  /// Used when the triage engine returns null (extracted slugs didn't
  /// match any rule). Mirrors the YAML's `no-match-fallback` rule but
  /// gives us a place to inject conversational variations later.
  SemaReply fallback({String? hint}) {
    return SemaReply(
      tone: ReplyTone.calm,
      headline: 'Walk me through that',
      body: hint ??
          "I want to make sure I understand. What's hurting, when did "
              "it start, and how does it feel — sharp, dull, getting "
              "worse? Take your time.",
    );
  }

  // ─── Helpers ────────────────────────────────────────────────────

  String _headlineFor(
    TriageOutcome outcome,
    FirstAidEntry? entry,
    BioProfile? profile,
  ) {
    if (outcome.severity == Severity.emergency) {
      // Pregnancy bleeding has a special headline — not in the KG
      // entry's title.
      if (outcome.ruleId == 'pregnancy-vaginal-bleeding') {
        return "Okay — this is a pregnancy emergency";
      }
      if (outcome.ruleId == 'infant-fever') {
        return "Let's get the baby to a clinic now";
      }
      if (entry != null) return 'Sounds like ${_lc(entry.title)}.';
      return "This is urgent — let's get help now";
    }
    if (outcome.severity == Severity.high) {
      if (entry != null) {
        return "Sounds like ${_lc(entry.title)} — let's get you to a clinician";
      }
      return "Best to see a clinician for this one";
    }
    if (entry != null) return entry.title;
    return _capitalize(_titleFromRule(outcome.ruleId));
  }

  /// Turn the title-case KG title into sentence case ("Severe bleeding"
  /// → "severe bleeding") so it flows into "This looks like ..." naturally.
  String _lc(String s) {
    if (s.isEmpty) return s;
    return s[0].toLowerCase() + s.substring(1);
  }

  String _capitalize(String s) {
    if (s.isEmpty) return s;
    return s[0].toUpperCase() + s.substring(1);
  }

  String _titleFromRule(String ruleId) =>
      ruleId.replaceAll('-', ' ').replaceAll('_', ' ');

  List<SemaReplyStep> _stepsFor(FirstAidEntry e, Severity severity) {
    // Emergency bubbles show all critical steps + up to 2 supporting
    // steps; lower severities show up to 5 steps total. The full guide
    // is one tap away on the bubble.
    final critical = <SemaReplyStep>[];
    final supporting = <SemaReplyStep>[];
    for (final s in e.steps) {
      final step = SemaReplyStep(
        order: s.order,
        text: s.action,
        critical: s.critical,
      );
      (s.critical ? critical : supporting).add(step);
    }
    if (severity == Severity.emergency) {
      return [
        ...critical,
        ...supporting.take(2),
      ];
    }
    return e.steps
        .take(5)
        .map((s) => SemaReplyStep(
              order: s.order,
              text: s.action,
              critical: s.critical,
            ))
        .toList();
  }

  ReplyCta? _ctaFor(TriageOutcome outcome, FirstAidEntry? entry) {
    return switch (outcome.escalation) {
      Escalation.callEmergency =>
        const ReplyCta(kind: ReplyCtaKind.callEmergency, label: 'Call emergency'),
      Escalation.goToEr => const ReplyCta(
          kind: ReplyCtaKind.findHospital,
          label: 'Find nearest hospital',
        ),
      Escalation.nearestClinic => const ReplyCta(
          kind: ReplyCtaKind.findClinic,
          label: 'Find nearest clinic',
        ),
      Escalation.selfCare => entry == null
          ? null
          : ReplyCta(
              kind: ReplyCtaKind.openFirstAidEntry,
              label: 'Open full guide',
              entryRef: entry.id,
            ),
    };
  }

}
