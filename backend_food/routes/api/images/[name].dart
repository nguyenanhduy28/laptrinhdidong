import 'dart:io';
import 'package:dart_frog/dart_frog.dart';

Future<Response> onRequest(RequestContext context, String name) async {
  // --- XỬ LÝ CORS TRIỆT ĐỂ ---
  final corsHeaders = {
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Methods': 'GET, OPTIONS',
    'Access-Control-Allow-Headers': '*',
  };

  if (context.request.method == HttpMethod.options) {
    return Response(statusCode: 200, headers: corsHeaders);
  }

  // Tìm file trong thư mục public/images
  final possiblePaths = [
    'public/images/$name',
    'backend_food/public/images/$name',
    '../public/images/$name',
    // Hardcoded absolute path dự phòng
    r'C:\Users\anhd2\StudioProjects\doanLTDD\backend_food\public\images\' + name,
  ];

  File? file;
  for (final path in possiblePaths) {
    final f = File(path);
    if (await f.exists()) {
      file = f;
      print("[IMG API] Found: $path");
      break;
    }
  }

  if (file == null) {
    print("[IMG API] Not found: $name");
    return Response(statusCode: 404, body: 'Image not found', headers: corsHeaders);
  }

  final bytes = await file.readAsBytes();
  String contentType = 'image/jpeg';
  if (name.toLowerCase().endsWith('.png')) contentType = 'image/png';
  if (name.toLowerCase().endsWith('.webp')) contentType = 'image/webp';

  return Response.bytes(
    body: bytes,
    headers: {
      'Content-Type': contentType,
      'Cache-Control': 'no-cache', 
      ...corsHeaders,
    },
  );
}
