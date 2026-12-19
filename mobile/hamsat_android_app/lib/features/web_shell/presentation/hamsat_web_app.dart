import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:convert';
import 'dart:collection';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';

import '../../../core/theme/hamsat_theme.dart';

// Temporary compatibility shell. Replace feature-by-feature only after native
// Flutter implementations pass their acceptance checks.
const hamsatUrl =
    'https://hamsat-preview-git-hamsat-official-hamsat.vercel.app/';

String _sessionBootstrap(Session session) {
  final ref = Uri.parse(HamsatSupabaseConfig.url).host.split('.').first;
  final key = 'sb-$ref-auth-token';
  final sessionJson = jsonEncode(session.toJson());
  final encodedKey = jsonEncode(key);
  final encodedSession = jsonEncode(sessionJson);
  return 'try { localStorage.setItem($encodedKey, $encodedSession); } catch (_) {}';
}

class HamsatWebApp extends StatefulWidget {
  const HamsatWebApp({super.key, this.session, this.initialRoute = '/home'});

  final Session? session;
  final String initialRoute;

  @override
  State<HamsatWebApp> createState() => _HamsatWebAppState();
}

class _HamsatWebAppState extends State<HamsatWebApp> {
  InAppWebViewController? controller;
  bool loading = true;
  String? error;
  late String activeRoute;

  @override
  void initState() {
    super.initState();
    activeRoute = widget.initialRoute.replaceFirst('/', '').split('?').first;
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
          backgroundColor: HamsatColors.background,
          body: SafeArea(
            child: Stack(
              children: [
                InAppWebView(
                  initialUrlRequest: URLRequest(
                    url: WebUri('$hamsatUrl#${widget.initialRoute}'),
                  ),
                  initialUserScripts: UnmodifiableListView<UserScript>([
                    if (widget.session != null)
                      UserScript(
                        source: _sessionBootstrap(widget.session!),
                        injectionTime: UserScriptInjectionTime.AT_DOCUMENT_START,
                        forMainFrameOnly: true,
                      ),
                  ]),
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
                  onWebViewCreated: (webController) =>
                      controller = webController,
                  onLoadStart: (webController, url) {
                    if (mounted) {
                      setState(() {
                        loading = true;
                        error = null;
                      });
                    }
                  },
                  onLoadStop: (webController, url) {
                    if (mounted) setState(() => loading = false);
                  },
                  onUpdateVisitedHistory: (webController, url, isReload) {
                    final fragment = url?.fragment ?? '';
                    final route = fragment.replaceFirst('/', '').split('?').first;
                    final nextRoute = route.isEmpty ? 'home' : route.split('/').first;
                    if (mounted && nextRoute != activeRoute) {
                      setState(() => activeRoute = nextRoute);
                    }
                  },
                  onReceivedError: (webController, request, webError) {
                    if (request.isForMainFrame == true && mounted) {
                      setState(() {
                        loading = false;
                        error =
                            'تعذر الاتصال بهمسات. تحققي من الإنترنت ثم أعيدي المحاولة.';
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
                  shouldOverrideUrlLoading:
                      (webController, navigationAction) async =>
                          NavigationActionPolicy.ALLOW,
                ),
                if (loading)
                  const ColoredBox(
                    color: HamsatColors.background,
                    child: Center(
                      child: CircularProgressIndicator(
                        color: HamsatColors.gold,
                      ),
                    ),
                  ),
                if (error != null)
                  ColoredBox(
                    color: HamsatColors.background,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.wifi_off,
                              color: HamsatColors.gold,
                              size: 42,
                            ),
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
          bottomNavigationBar: _bottomNavigation(),
        ),
      );

  Widget _bottomNavigation() {
    final active = activeRoute;
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF17120D),
        border: Border(top: BorderSide(color: HamsatColors.gold.withValues(alpha: .20))),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          child: Row(children: [
            _navItem(Icons.meeting_room_rounded, 'الغرف', 'home', active),
            _navItem(Icons.auto_awesome_rounded, 'لحظات', 'moments', active),
            _navItem(Icons.chat_bubble_outline_rounded, 'الرسائل', 'inbox', active),
            _navItem(Icons.person_outline_rounded, 'خاصتي', 'me', active),
          ]),
        ),
      ),
    );
  }

  Widget _navItem(IconData icon, String label, String route, String active) {
    final selected = route == active;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: selected ? null : () async {
          if (route == 'home') {
            if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
            return;
          }
          setState(() => activeRoute = route);
          final target = '$hamsatUrl#/$route';
          await controller?.loadUrl(
            urlRequest: URLRequest(url: WebUri(target)),
          );
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 22,
              color: selected ? HamsatColors.gold : const Color(0xFF9D927F)),
            const SizedBox(height: 3),
            Text(label, style: TextStyle(
              fontSize: 10,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? HamsatColors.gold : const Color(0xFFB8AA91),
            )),
          ]),
        ),
      ),
    );
  }
}
