import 'dart:async';

import '../data/seed/first_aid_repo.dart';
import '../data/seed/first_aid_repo_provider.dart';
import '../domain/triage/triage_engine.dart';
import '../domain/triage/triage_engine_assets.dart';
import '../ml/model_paths.dart';
import '../ml/mt.dart';
import '../ml/mt_onnx.dart';
import 'chat_agent.dart';
import 'llm.dart';
import 'symptom_agent.dart';
import 'symptom_extractor.dart';
import 'tool_dispatch_agent.dart';
import 'tools/clinical_tools.dart';
import 'translating_symptom_agent.dart';
import 'verbalizer.dart';

/// Filename (without extension) Sema looks for under
/// `<models>/llm/<variant>.task`. Matches the dev-time push convention
/// in `ModelPaths.llmPushHint`. Override via [overrideLlmVariant] for
/// experiments without a rebuild.
const String _defaultGemmaVariant = 'gemma_3n_e2b_int4';

/// Test/integration override.
String? overrideLlmVariant;

/// Locales for which we route through the NLLB MT bridge instead of
/// asking Gemma to think directly in the user's language. Per product
/// decision: Gemma stays English-only and we translate at the seams.
/// Other locales (en, fr, yo, ga) keep using the inner pipeline as-is
/// — for `ga` because NLLB has no Ga vocabulary, for `yo`/`fr` because
/// the deterministic content already speaks their language.
const Set<String> _mtBridgedLocales = {'sw', 'tw'};

/// Per-locale cache. We rebuild the agent when the user switches
/// language because the wrapper, the tokenizer, and the MT model are
/// all bound to a specific source/target pair.
final Map<String, Future<ChatAgent>> _cached = {};

/// Build (or fetch from cache) the chat agent appropriate for [localeCode].
///
/// `localeCode` is Sema's UI code (`'en'`, `'sw'`, `'tw'`, ...). For
/// MT-bridged locales we build the deterministic agent in English mode
/// and wrap it with [TranslatingSymptomAgent]; for everything else we
/// return the deterministic agent directly.
Future<ChatAgent> symptomAgentFuture({String localeCode = 'en'}) {
  return _cached.putIfAbsent(localeCode, () => _build(localeCode));
}

/// Test hook: drop the cached agents (e.g. between locale changes in
/// integration tests). Production code shouldn't need this — the cache
/// is keyed by locale.
void resetSymptomAgentCache() {
  _cached.clear();
}

Future<ChatAgent> _build(String localeCode) async {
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

  final inner = SymptomAgent(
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

  // Direct-passthrough locales: the deterministic agent answers in
  // English (with whatever native Gemma the device is running).
  if (!_mtBridgedLocales.contains(localeCode)) {
    return inner;
  }

  // MT-bridged locales (sw / tw). If the NLLB bundle is present we
  // wrap; if it isn't, fall back to the inner agent so the chat keeps
  // working in English rather than dead-ending.
  final translator = await _resolveTranslator();
  if (translator == null) return inner;

  final nllbLang = semaCodeToNllb(localeCode);
  if (nllbLang == null) return inner; // belt + braces

  // Cold-load the MT sessions in the background so the first turn
  // doesn't eat the encoder/decoder mmap latency. Failures here are
  // swallowed — the wrapper catches load errors per-turn and falls
  // through to its passthrough path.
  unawaited(translator.load().catchError((_) {}));

  return TranslatingSymptomAgent(
    inner: inner,
    translator: translator,
    userLang: nllbLang,
  );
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

/// Probe the device for the NLLB MT bundle (encoder + decoder +
/// tokenizer). Returns null when any file is missing — the agent
/// builder then drops the wrapper and the chat stays English-only.
Future<Translator?> _resolveTranslator() async {
  try {
    final paths = await ModelPaths.resolve();
    final files = await Future.wait([
      paths.mtEncoder(),
      paths.mtDecoder(),
      paths.mtTokenizer(),
    ]);
    if (files.any((f) => f == null)) return null;
    return OnnxNllbTranslator(paths: paths);
  } catch (_) {
    return null;
  }
}
