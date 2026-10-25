import 'dart:io';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

void main() async {
  final yt = YoutubeExplode();
  try {
    print('Testing download of tag 140 or 251...');
    final manifest = await yt.videos.streamsClient.getManifest('cthtCRmTcgA');
    final audioStream = manifest.audioOnly.withHighestBitrate();
    print('Audio stream: itag=${audioStream.tag}, container=${audioStream.container.name}, size=${audioStream.size.totalBytes}');
    
    final file = File('temp_audio.m4a');
    final output = file.openWrite();
    int received = 0;
    try {
      final stream = yt.videos.streamsClient.get(audioStream);
      await for (final chunk in stream) {
        received += chunk.length;
        output.add(chunk);
        if (received >= audioStream.size.totalBytes) {
          print('FULL AUDIO DOWNLOADED: $received bytes!');
          break;
        }
      }
    } catch(e) {
      print('Stream error after $received bytes: $e');
    } finally {
      await output.close();
      if (await file.exists()) await file.delete();
    }
  } catch(e) {
    print('Manifest error: $e');
  }
  yt.close();
}
