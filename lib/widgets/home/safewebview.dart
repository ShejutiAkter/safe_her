import 'package:flutter/cupertino.dart';
import 'package:webview_flutter/webview_flutter.dart';

class SafeWebView extends StatelessWidget {
  final String? url;
  final WebViewController _controller;
  
  SafeWebView({this.url}) : _controller = WebViewController()..loadRequest(Uri.parse(url ?? ''));
  
  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: WebViewWidget(
        controller: _controller,
      ),
    );
  }
}
