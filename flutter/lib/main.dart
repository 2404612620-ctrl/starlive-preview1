import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'star_live_bridge.dart';
import 'cosmetics_gifts_page.dart';

void main() => runApp(const StarLiveApp());

class StarLiveApp extends StatelessWidget {
  const StarLiveApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'StarLive',
    debugShowCheckedModeBanner: false,
    theme: ThemeData.dark(useMaterial3: true),
    home: const StarLiveHome(),
  );
}

class StarLiveHome extends StatefulWidget {
  const StarLiveHome({super.key});
  @override
  State<StarLiveHome> createState() => _StarLiveHomeState();
}

class _StarLiveHomeState extends State<StarLiveHome> {
  late final WebViewController _controller;
  late final StarLiveBridge _bridge;
  bool _loading = true;
  String? _error;
  int _selectedTab = 0;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController();
    _bridge = StarLiveBridge(_controller);
    _controller
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF090914))
      ..addJavaScriptChannel('StarLiveNative', onMessageReceived: _bridge.handle)
      ..setNavigationDelegate(NavigationDelegate(
        onPageStarted: (_) { if (mounted) setState(() { _loading = true; _error = null; }); },
        onPageFinished: (_) { if (mounted) setState(() => _loading = false); },
        onWebResourceError: (e) { if (e.isForMainFrame == true && mounted) setState(() { _loading = false; _error = e.description; }); },
        onNavigationRequest: (r) {
          final uri = Uri.tryParse(r.url);
          if (uri != null && (uri.scheme == 'snssdk1128' || (uri.scheme == 'https' && !r.url.startsWith('file:')))) {
            _bridge.openDouyin(r.url);
            return NavigationDecision.prevent;
          }
          return NavigationDecision.navigate;
        },
      ))
      ..loadFlutterAsset('assets/web/index.html');
  }

  Future<bool> _handleBack() async {
    if (await _controller.canGoBack()) { await _controller.goBack(); return false; }
    return true;
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, result) async {
      if (!didPop && await _handleBack() && mounted) Navigator.of(context).maybePop();
    },
    child: Scaffold(
      backgroundColor: const Color(0xFF090914),
      body: SafeArea(
        top: false, bottom: false,
        child: IndexedStack(index: _selectedTab, children: [
          Stack(fit: StackFit.expand, children: [
            WebViewWidget(controller: _controller),
            if (_loading) const ColoredBox(color: Color(0xFF090914), child: Center(child: CircularProgressIndicator(color: Color(0xFFB58CFF)))),
            if (_error != null) ColoredBox(color: const Color(0xFF090914), child: Center(child: Padding(
              padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.error_outline, size: 42, color: Colors.redAccent),
                const SizedBox(height: 12), const Text('StarLive 页面加载失败'),
                const SizedBox(height: 8), Text(_error!, textAlign: TextAlign.center),
                const SizedBox(height: 18), FilledButton(onPressed: () => _controller.loadFlutterAsset('assets/web/index.html'), child: const Text('重新加载')),
              ]),
            ))),
          ]),
          const CosmeticsGiftsPage(),
        ]),
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: const Color(0xFF151226), selectedIndex: _selectedTab,
        onDestinationSelected: (i) => setState(() => _selectedTab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.live_tv_outlined), selectedIcon: Icon(Icons.live_tv), label: '直播间'),
          NavigationDestination(icon: Icon(Icons.card_giftcard_outlined), selectedIcon: Icon(Icons.card_giftcard), label: '礼物与装扮'),
        ],
      ),
    ),
  );
}