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

  final possiblePaths = [
    'public/images/$name',
    'backend_food/public/images/$name',
    '../public/images/$name',
    // Hardcoded absolute path
    r'C:\Users\anhd2\StudioProjects\doanLTDD\backend_food\public\images\' + name,
  ];

  File? file;
  for (final path in possiblePaths) {
    final f = File(path);
    if (await f.exists()) {
      file = f;
      print("[IMAGE SUCCESS] Found: $path");
      break;
    }
  }

  if (file == null) {
    print("[IMAGE ERROR] Not found: $name");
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
      ...corsHeaders, // Gộp header CORS vào response ảnh
    },
  );
}
