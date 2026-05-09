import 'dart:io';

import 'package:flutter_gemma/flutter_gemma.dart';

import '../ml/model_paths.dart';

/// Streaming generation interface — model-agnostic. Today only [GemmaLlm]
/// implements it; a future ONNX-Runtime variant could swap in without
/// touching callers.
abstract class Llm {
  bool get isLoaded;

  /// Idempotent. Loads the model into the runtime. Slow on first call
  /// (model can be 1+ GB), instant on repeat.
  Future<void> load();

  /// Streams tokens (or token chunks) for [prompt]. Caller can `await for`
  /// or `.listen`. The returned stream completes when the model emits its
  /// stop token or [maxTokens] is reached.
  Stream<String> generate(
    String prompt, {
    int maxTokens,
    String? systemPrompt,
    double? temperature,
  });

  /// Release native resources. Call when switching variants or on app
  /// background if memory is tight.
  Future<void> dispose();
}

/// Gemma backed by `flutter_gemma` (MediaPipe LLM Inference). Loads from
/// a local `.task` file (no copy) — same dev-time push-via-run-as
/// procedure we use for the ONNX models.
class GemmaLlm implements Llm {
  GemmaLlm({
    required this.variant,
    this.maxContextTokens = 1024,
    this.defaultTemperature = 0.8,
    this.topK = 40,
    this.topP,
    this.preferredBackend,
    ModelPaths? paths,
  }) : _paths = paths;

  /// Filename (no extension) — e.g. `gemma_3n_e2b_int4`. Resolves to
  /// `<root>/llm/<variant>.task`.
  final String variant;

  /// Max context window the session is built with. Bigger = more memory
  /// but supports longer conversations.
  final int maxContextTokens;
  final double defaultTemperature;
  final int topK;
  final double? topP;
  final PreferredBackend? preferredBackend;

  ModelPaths? _paths;
  InferenceModel? _model;
  bool _initialized = false;

  @override
  bool get isLoaded => _model != null;

  @override
  Future<void> load() async {
    if (_model != null) return;

    if (!_initialized) {
      // Idempotent in flutter_gemma; safe to call once per app session.
      await FlutterGemma.initialize();
      _initialized = true;
    }

    _paths ??= await ModelPaths.resolve();
    final modelFile = await _paths!.llmFor(variant);
    if (modelFile == null) {
      throw StateError(
        'Gemma model "$variant.task" missing on device. '
        'Push it via run-as. App-side root: ${_paths!.root}',
      );
    }

    // Register the .task at its current path. flutter_gemma's FileSource
    // does NOT copy the file — keeps the 1+ GB blob in one place.
    await FlutterGemma.installModel(
      modelType: ModelType.gemmaIt,
      fileType: ModelFileType.task,
    ).fromFile(modelFile.path).install();

    _model = await FlutterGemma.getActiveModel(
      maxTokens: maxContextTokens,
      preferredBackend: preferredBackend,
    );
  }

  @override
  Stream<String> generate(
    String prompt, {
    int maxTokens = 256,
    String? systemPrompt,
    double? temperature,
  }) async* {
    if (_model == null) {
      throw StateError('Llm.load() must be called before generate().');
    }

    final session = await _model!.createSession(
      temperature: temperature ?? defaultTemperature,
      topK: topK,
      topP: topP,
      systemInstruction: systemPrompt,
    );
    try {
      await session.addQueryChunk(Message.text(text: prompt, isUser: true));
      yield* session.getResponseAsync();
    } finally {
      await session.close();
    }
  }

  @override
  Future<void> dispose() async {
    final m = _model;
    _model = null;
    await m?.close();
  }
}

/// Helper: returns `true` if the .task file is present at the expected
/// path. Used by the inspector before attempting a load.
Future<File?> resolveLlmFile(String variant) async {
  final paths = await ModelPaths.resolve();
  return paths.llmFor(variant);
}
