import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:webview_flutter/webview_flutter.dart';

class HealthMapScreen extends StatefulWidget {
  const HealthMapScreen({super.key});

  @override
  State<HealthMapScreen> createState() => _HealthMapScreenState();
}

class _HealthMapScreenState extends State<HealthMapScreen> {
  late final WebViewController _controller;
  bool _ready = false;
  String? _loadedFile;
  bool _injecting = false;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(NavigationDelegate(
        onPageFinished: (_) => setState(() => _ready = true),
      ));
    _loadHtml();
  }

  Future<void> _loadHtml() async {
    // Copy all map assets to a temp directory so relative file references
    // (leaflet.js, leaflet.css, etc.) resolve correctly in the WebView.
    final dir = await getTemporaryDirectory();
    final mapDir = Directory('${dir.path}/map');
    await mapDir.create(recursive: true);

    for (final name in [
      'health_centers_map.html',
      'leaflet.js',
      'leaflet.css',
      'leaflet-routing-machine.js',
      'leaflet-routing-machine.css',
    ]) {
      final bytes = await rootBundle.load('assets/map/$name');
      await File('${mapDir.path}/$name')
          .writeAsBytes(bytes.buffer.asUint8List());
    }

    await _controller.loadFile('${mapDir.path}/health_centers_map.html');
  }

  Future<void> _pickJson() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (result == null || result.files.single.path == null) return;

    setState(() => _injecting = true);

    try {
      final raw = await File(result.files.single.path!).readAsString();
      // Validate and re-encode to strip any BOM / trailing commas.
      final parsed = jsonDecode(raw);
      final clean = jsonEncode(parsed);
      // Inject as a JS value (not a string literal) — avoids escaping issues.
      await _controller.runJavaScript('window.injectRaw($clean)');
      setState(() => _loadedFile = result.files.single.name);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Invalid JSON file — please try another.')),
        );
      }
    } finally {
      if (mounted) setState(() => _injecting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0f172a),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1e293b),
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          _loadedFile != null ? _loadedFile! : 'Health Centers Map',
          style: const TextStyle(
            fontFamily: 'Plus Jakarta Sans',
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: Color(0xFF38bdf8),
          ),
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (_injecting)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Color(0xFF38bdf8),
                  ),
                ),
              ),
            )
          else
            IconButton(
              icon: const Icon(Icons.folder_open_rounded),
              tooltip: 'Load JSON',
              onPressed: _ready ? _pickJson : null,
              color: _ready ? const Color(0xFF38bdf8) : const Color(0xFF475569),
            ),
        ],
      ),
      body: _ready
          ? WebViewWidget(controller: _controller)
          : Stack(
              children: [
                WebViewWidget(controller: _controller),
                const Center(
                  child: CircularProgressIndicator(color: Color(0xFF38bdf8)),
                ),
              ],
            ),
    );
  }
}
