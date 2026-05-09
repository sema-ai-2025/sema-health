import 'dart:async';

import '../data/seed/first_aid_repo.dart';
import '../data/seed/first_aid_repo_provider.dart';
import '../domain/triage/triage_engine.dart';
import '../domain/triage/triage_engine_assets.dart';
import '../ml/model_paths.dart';
import 'llm.dart';
import 'symptom_agent.dart';
import 'symptom_extractor.dart';
import 'tool_dispatch_agent.dart';
import 'tools/clinical_tools.dart';
import 'verbalizer.dart';

/// Filename (without extension) Sema looks for under
/// `<models>/llm/<variant>.task`. Matches the dev-time push convention
/// in `ModelPaths.llmPushHint`. Override via [overrideLlmVariant] for
/// experiments without a rebuild.
const String _defaultGemmaVariant = 'gemma_3n_e2b_int4';

/// Test/integration override.
String? overrideLlmVariant;

/// Process-wide cached future for the [SymptomAgent].
///
/// The agent is cheap to build but loads three YAMLs from the asset
/// bundle on first call, plus probes the device for the Gemma model
/// file. We share the same [SymptomAgent] across the chat screen and
/// any other surface that wants to run a turn (e.g. the home-screen
/// quick-action). When Riverpod lands this becomes a
/// `FutureProvider<SymptomAgent>` and the singleton goes away.
Future<SymptomAgent>? _cached;

Future<SymptomAgent> symptomAgentFuture() {
  return _cached ??= _build();
}

Future<SymptomAgent> _build() async {
  final results = await Future.wait([
    firstAidRepoFuture(),
    loadTriageEngineFromAssets(),
  ]);
  final repo = results[0] as FirstAidRepo;
  final engine = results[1] as TriageEngine;
  final extractor = SymptomExtractor.fromSymptoms(repo.allSymptoms);

  // Gemma is optional. If the model file isn't on the device yet, we
  // still ship the deterministic agent — it's a complete symptom
  // checker on its own. The verbalizer + tool-dispatch agent add
  // warmth and off-script reach, not safety.
  final llm = await _resolveLlm();
  final verbalizer =
      llm == null ? const NullVerbalizer() : GemmaVerbalizer(llm: llm);
  final fallback = llm == null
      ? null
      : ToolDispatchAgent(
          llm: llm,
          tools: defaultClinicalTools(repo: repo, engine: engine),
        );

  final agent = SymptomAgent(
    engine: engine,
    repo: repo,
    extractor: extractor,
    verbalizer: verbalizer,
    fallbackAgent: fallback,
  );

  // TTFT win: kick off the model load now, so the first user turn
  // doesn't pay the cold-load tax (mmap'ing the 1GB+ .task file +
  // MediaPipe session init — measured at 2–5 s on mid-tier Android).
  // Fire-and-forget; the verbalizer's catch-all falls back to the
  // deterministic reply if the load eventually fails.
  if (llm != null) unawaited(llm.load());

  return agent;
}

/// Probe the device for the Gemma `.task` file. Returns a single shared
/// [Llm] — we don't `load()` it eagerly: the first verbalize / fallback
/// call triggers the load, so cold-start of the chat stays fast.
///
/// Both the verbalizer and the tool-dispatch agent share this instance
/// so MediaPipe holds the model in memory once, not twice.
Future<Llm?> _resolveLlm() async {
  final variant = overrideLlmVariant ?? _defaultGemmaVariant;
  try {
    final paths = await ModelPaths.resolve();
    final modelFile = await paths.llmFor(variant);
    if (modelFile == null) return null;
    return GemmaLlm(variant: variant);
  } catch (_) {
    return null;
  }
}
