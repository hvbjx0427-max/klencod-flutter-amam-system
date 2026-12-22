import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:permission_handler/permission_handler.dart';

const _base = 'https://appassets.androidplatform.net/assets/public/index.html';

/// حقن صغير لتحويل تحميل Blob (تصدير البيانات) إلى حفظ فعلي في Downloads
/// عبر MethodChannel بدل ما يضيع جوه WebView.
const _bridgeJs = r'''
(function(){
  if(window.__shopFlutterBridge)return;
  window.__shopFlutterBridge=true;
  function patch(d){
    if(!d||d.__shopBridgePatched)return;
    d.__shopBridgePatched=true;
    try{
      var blobs={},origCreate=d.URL.createObjectURL;
      d.URL.createObjectURL=function(b){
        var id='blob_'+Date.now().toString(36)+'_'+Math.floor(Math.random()*1e6).toString(36);
        blobs[id]=b;return 'blob:'+id;
      };
      var origClick=d.HTMLAnchorElement.prototype.click;
      d.HTMLAnchorElement.prototype.click=function(){
        var a=this,href=a.getAttribute('href')||'';
        if(a.download&&href.indexOf('blob:')===0&&d.flutter_inappwebview){
          var id=href.slice(5),b=blobs[id];
          if(b){
            var r=new d.FileReader();
            r.onload=function(){
              d.flutter_inappwebview.callHandler('saveBase64',a.download,String(r.result).split(',')[1]);
            };
            r.readAsDataURL(b);
            return;
          }
        }
        return origClick.apply(a,arguments);
      };
    }catch(e){}
  }
  try{patch(document)}catch(e){}
  try{setInterval(function(){
    var fs=document.getElementsByTagName('iframe');
    for(var i=0;i<fs.length;i++){try{patch(fs[i].contentDocument)}catch(e){}}
  },400)}catch(e){}
})();
''';

const MethodChannel _storage = MethodChannel('com.smartshop.app/storage');

String _mime(String path) {
  final p = path.toLowerCase();
  if (p.endsWith('.html') || p.endsWith('.htm')) return 'text/html';
  if (p.endsWith('.js')) return 'application/javascript';
  if (p.endsWith('.css')) return 'text/css';
  if (p.endsWith('.json') || p.endsWith('.webmanifest')) return 'application/json';
  if (p.endsWith('.png')) return 'image/png';
  if (p.endsWith('.svg')) return 'image/svg+xml';
  return 'application/octet-stream';
}

Future<void> _askStoragePermissions() async {
  if (!Platform.isAndroid) return;
  await Permission.storage.request();
  await Permission.photos.request();
  await Permission.videos.request();
  await Permission.audio.request();
  await Permission.manageExternalStorage.request();
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SmartShopApp());
}

class SmartShopApp extends StatefulWidget {
  const SmartShopApp({super.key});

  @override
  State<SmartShopApp> createState() => _SmartShopAppState();
}

class _SmartShopAppState extends State<SmartShopApp> {
  InAppWebViewController? _controller;

  @override
  void initState() {
    super.initState();
    _askStoragePermissions();
  }

  Future<void> _saveToDownloads(String name, String base64) async {
    try {
      await _storage.invokeMethod('saveBase64', {'name': name, 'base64': base64});
    } on PlatformException catch (e) {
      debugPrint('saveBase64 failed: ${e.message}');
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'المحل الذكي',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: false),
      home: Scaffold(
        backgroundColor: const Color(0xff121212),
        body: SafeArea(
          child: InAppWebView(
            initialUrlRequest: URLRequest(url: WebUri(_base)),
            initialSettings: InAppWebViewSettings(
              javaScriptEnabled: true,
              domStorageEnabled: true,
              databaseEnabled: true,
              allowFileAccess: true,
              allowContentAccess: true,
              useWideViewPort: true,
              loadWithOverviewMode: true,
              cacheMode: CacheMode.LOAD_NO_CACHE,
              supportZoom: false,
              mediaPlaybackRequiresUserGesture: false,
            ),
            onCreate: (controller, handle) async {
              _controller = controller;
              controller.addJavaScriptHandler(
                handlerName: 'saveBase64',
                callback: (args) async {
                  if (args.length >= 2) {
                    await _saveToDownloads(args[0].toString(), args[1].toString());
                  }
                },
              );
            },
            shouldInterceptRequest: (controller, request) async {
              final uri = request.url;
              if (uri.scheme != 'https' ||
                  uri.host != 'appassets.androidplatform.net') {
                return null;
              }
              final path = uri.path;
              if (!path.startsWith('/assets/')) return null;
              final assetPath = path.substring('/assets/'.length);
              try {
                final data = await rootBundle.load('assets/public/$assetPath');
                return WebResourceResponse(
                  contentType: '${_mime(assetPath)}; charset=utf-8',
                  charset: 'UTF-8',
                  data: data.buffer.asUint8List(
                    data.offsetInBytes,
                    data.lengthInBytes,
                  ),
                );
              } catch (e) {
                return WebResourceResponse(
                  contentType: 'text/plain; charset=utf-8',
                  charset: 'UTF-8',
                  statusCode: 404,
                  reasonPhrase: 'Not Found',
                  data: utf8.encode('Not found: $assetPath'),
                );
              }
            },
            onLoadStop: (controller, url) async {
              await controller.evaluateJavascript(source: _bridgeJs);
            },
          ),
        ),
      ),
    );
  }

}