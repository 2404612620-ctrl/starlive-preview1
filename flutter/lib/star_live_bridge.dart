import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Native bridge for the StarLive web UI. It intentionally does not fake
/// authorized livestream capture or Douyin gift/comment events.
class StarLiveBridge {
  StarLiveBridge(this.controller);
  final WebViewController controller;
  static const _historyKey = 'starlive.roomHistory.v1';

  Future<void> handle(JavaScriptMessage message) async {
    String? requestId;
    try {
      final payload = jsonDecode(message.message) as Map<String, dynamic>;
      requestId = payload['id'] as String?;
      final method = payload['method'] as String? ?? '';
      final data = (payload['data'] as Map?)?.cast<String, dynamic>() ?? {};
      final result = await _dispatch(method, data);
      await _resolve(requestId, result: result);
    } catch (error) {
      await _resolve(requestId, error: error.toString());
    }
  }

  Future<Map<String, dynamic>> _dispatch(String method, Map<String, dynamic> data) async {
    switch (method) {
      case 'status':
        final prefs = await SharedPreferences.getInstance();
        final history = prefs.getStringList(_historyKey) ?? <String>[];
        return {'configured': false, 'rooms': history.map((url) => {'url': url, 'seen': 0}).toList()};
      case 'room':
        final url = _parseDouyinRoom((data['text'] ?? '').toString());
        if (data['remember'] == true) {
          final prefs = await SharedPreferences.getInstance();
          final history = prefs.getStringList(_historyKey) ?? <String>[];
          history.remove(url); history.insert(0, url);
          await prefs.setStringList(_historyKey, history.take(8).toList());
        }
        return {'url': url};
      case 'clear':
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove(_historyKey);
        return {'ok': true};
      case 'jump':
        throw const FormatException('尚未配置抖音开放平台应用，暂不能生成主播跳转链接。');
      case 'capture/start':
      case 'capture/poll':
      case 'capture/stop':
        throw const UnsupportedError('真实直播采集尚未迁移：需要可授权使用的直播播放源或官方 SDK。当前版本不会伪造直播画面、声音或评论。');
      default:
        throw FormatException('未知操作：$method');
    }
  }

  String _parseDouyinRoom(String raw) {
    if (raw.length > 4096) throw const FormatException('分享内容过长，请重新复制抖音直播链接。');
    final candidates = RegExp(r'https://[^\\s<>"，。！？、【】《》）]+', caseSensitive: false)
      .allMatches(raw).map((m) => m.group(0)!.replaceAll(RegExp(r'[),.!]+$'), ''));
    for (final candidate in candidates) {
      final uri = Uri.tryParse(candidate);
      if (uri == null || uri.scheme != 'https' || uri.userInfo.isNotEmpty || uri.hasPort) continue;
      final host = uri.host.toLowerCase(); final path = uri.path;
      final valid = (host == 'live.douyin.com' && RegExp(r'^/[\\w-]+/?$').hasMatch(path)) ||
        (host == 'v.douyin.com' && RegExp(r'^/[\\w-]+/?$').hasMatch(path)) ||
        ((host == 'www.douyin.com' || host == 'douyin.com') &&
          (RegExp(r'^/(live|share/live)/[\\w-]+/?$').hasMatch(path) || path.startsWith('/root/live/') || uri.queryParameters.containsKey('webRid'))) ||
        (host == 'webcast.amemv.com' && RegExp(r'^/douyin/webcast/reflow/\\d+').hasMatch(path));
      if (valid) return uri.toString();
    }
    throw const FormatException('未找到支持的抖音直播链接，请粘贴抖音分享文案或 live.douyin.com 地址。');
  }

  Future<void> _resolve(String? id, {Map<String, dynamic>? result, String? error}) async {
    if (id == null) return;
    final payload = jsonEncode({'result': result, 'error': error});
    await controller.runJavaScript('window.__starLiveResolve(${jsonEncode(id)}, ${jsonEncode(payload)});');
  }

  Future<bool> openDouyin(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || !{'https', 'snssdk1128'}.contains(uri.scheme)) return false;
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}