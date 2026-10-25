import 'dart:io';

void main() async {
  final file = File('d:\\Dev_nam3\\NassoMusic\\NassoMusic.apk');
  if (!file.existsSync()) {
    print('Error: NassoMusic.apk not found');
    return;
  }

  final server = await HttpServer.bind(InternetAddress.anyIPv4, 8888);
  print('HTTP Server running on port 8888');

  await for (HttpRequest request in server) {
    if (request.uri.path == '/NassoMusic.apk' || request.uri.path == '/' || request.uri.path == '/download') {
      final length = file.lengthSync();
      request.response.headers.contentType = ContentType('application', 'vnd.android.package-archive');
      request.response.headers.set('Content-Disposition', 'attachment; filename="NassoMusic.apk"');
      request.response.headers.contentLength = length;
      await file.openRead().pipe(request.response);
      print('Served NassoMusic.apk (${(length / (1024 * 1024)).toStringAsFixed(1)} MB) to ${request.connectionInfo?.remoteAddress.address}');
    } else {
      request.response.statusCode = HttpStatus.notFound;
      request.response.write('Not found');
      await request.response.close();
    }
  }
}
