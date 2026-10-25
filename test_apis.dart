import 'dart:convert';
import 'dart:io';

void main() async {
  final client = HttpClient();
  
  // Test Piped API or Invidious
  final endpoints = [
    'https://pipedapi.kavin.rocks/streams/cthtCRmTcgA',
    'https://api.piped.privacydev.net/streams/cthtCRmTcgA',
    'https://inv.tux.pizza/api/v1/videos/cthtCRmTcgA',
    'https://invidious.nerdvpn.de/api/v1/videos/cthtCRmTcgA',
    'https://vid.puffyan.us/api/v1/videos/cthtCRmTcgA',
  ];

  for (final ep in endpoints) {
    try {
      print('Testing $ep ...');
      final req = await client.getUrl(Uri.parse(ep));
      req.headers.set('User-Agent', 'Mozilla/5.0');
      final resp = await req.close().timeout(Duration(seconds: 4));
      print('Status: ${resp.statusCode}');
      if (resp.statusCode == 200) {
        final body = await resp.transform(utf8.decoder).join();
        final json = jsonDecode(body);
        if (json['audioStreams'] != null && json['audioStreams'].isNotEmpty) {
          final audioUrl = json['audioStreams'][0]['url'];
          print('Found Piped audio URL: $audioUrl');
          // test audio stream
          final audioReq = await client.getUrl(Uri.parse(audioUrl));
          final audioResp = await audioReq.close().timeout(Duration(seconds: 4));
          print('Audio stream status: ${audioResp.statusCode}, length: ${audioResp.contentLength}');
        } else if (json['adaptiveFormats'] != null) {
          print('Found Invidious adaptive formats count: ${json['adaptiveFormats'].length}');
        }
        break;
      }
    } catch(e) {
      print('Error on $ep: $e');
    }
  }
}
