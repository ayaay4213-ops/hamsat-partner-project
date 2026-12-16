import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:permission_handler/permission_handler.dart';

// Android shell for Hamsat web experience; native Flutter migration remains incremental.
const hamsatUrl = 'https://hamsat-preview-git-hamsat-official-hamsat.vercel.app/';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Color(0xFF120E0A),
    systemNavigationBarColor: Color(0xFF120E0A),
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarIconBrightness: Brightness.light,
  ));
  runApp(const HamsatApp());
}

class HamsatApp extends StatelessWidget {
  const HamsatApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'همسات',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: const Color(0xFF120E0A),
      colorScheme: const ColorScheme.dark(
        primary: Color(0xFFC9A45C),
        surface: Color(0xFF120E0A),
      ),
    ),
    home: const HamsatWebApp(),
  );
}

class HamsatWebApp extends StatefulWidget {
  const HamsatWebApp({super.key});

  @override
  State<HamsatWebApp> createState() => _HamsatWebAppState();
}

class _HamsatWebAppState extends State<HamsatWebApp> {
  InAppWebViewController? controller;
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    _requestDevicePermissions();
  }

  Future<void> _requestDevicePermissions() async {
    await [Permission.microphone, Permission.camera].request();
  }

  Future<bool> _handleBack() async {
    if (controller != null && await controller!.canGoBack()) {
      await controller!.goBack();
      return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, result) async {
      if (!didPop && await _handleBack() && mounted) {
        SystemNavigator.pop();
      }
    },
    child: Scaffold(
      backgroundColor: const Color(0xFF120E0A),
      body: SafeArea(
        child: Stack(
          children: [
            InAppWebView(
              initialUrlRequest: URLRequest(url: WebUri(hamsatUrl)),
              initialSettings: InAppWebViewSettings(
                javaScriptEnabled: true,
                domStorageEnabled: true,
                mediaPlaybackRequiresUserGesture: false,
                allowsInlineMediaPlayback: true,
                supportZoom: false,
                transparentBackground: false,
                useShouldOverrideUrlLoading: true,
                thirdPartyCookiesEnabled: true,
              ),
              onWebViewCreated: (webController) => controller = webController,
              onLoadStart: (webController, url) {
                if (mounted) setState(() { loading = true; error = null; });
              },
              onLoadStop: (webController, url) {
                if (mounted) setState(() => loading = false);
              },
              onReceivedError: (webController, request, webError) {
                if (request.isForMainFrame == true && mounted) {
                  setState(() {
                    loading = false;
                    error = 'تعذر الاتصال بهمسات. تحققي من الإنترنت ثم أعيدي المحاولة.';
                  });
                }
              },
              onPermissionRequest: (webController, request) async {
                await _requestDevicePermissions();
                return PermissionResponse(
                  resources: request.resources,
                  action: PermissionResponseAction.GRANT,
                );
              },
              shouldOverrideUrlLoading: (webController, navigationAction) async {
                return NavigationActionPolicy.ALLOW;
              },
            ),
            if (loading)
              const ColoredBox(
                color: Color(0xFF120E0A),
                child: Center(child: CircularProgressIndicator(color: Color(0xFFC9A45C))),
              ),
            if (error != null)
              ColoredBox(
                color: const Color(0xFF120E0A),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.wifi_off, color: Color(0xFFC9A45C), size: 42),
                        const SizedBox(height: 16),
                        Text(error!, textAlign: TextAlign.center),
                        const SizedBox(height: 18),
                        FilledButton(
                          onPressed: () => controller?.reload(),
                          child: const Text('إعادة المحاولة'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
