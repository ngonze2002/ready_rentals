import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:mime/mime.dart';

class StorageService {
  static const String cloudName = 'fhhex1te';
  static const String uploadPreset = 'readyrentals';

  // Your Cloudinary API credentials (needed for deletion)
  static const String apiKey = 'YOUR_API_KEY';
  static const String apiSecret = 'YOUR_API_SECRET';

  //==========================================================
  // PROPERTY IMAGES
  //==========================================================

  Future<List<String>> uploadPropertyImages({
    required String propertyId,
    required List<File> images,
  }) async {
    final List<String> urls = [];

    for (final image in images) {
      urls.add(
        await _uploadImage(
          file: image,
          propertyId: propertyId,
        ),
      );
    }

    return urls;
  }

  Future<String> _uploadImage({
    required File file,
    required String propertyId,
  }) async {
    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/$cloudName/image/upload',
    );

    final mimeType = lookupMimeType(file.path)?.split('/');

    final request = http.MultipartRequest('POST', uri);

    request.fields['upload_preset'] = uploadPreset;

    request.fields['folder'] = 'readyrentals/properties/$propertyId/images';

    request.files.add(
      await http.MultipartFile.fromPath(
        'file',
        file.path,
        contentType: mimeType != null
            ? MediaType(mimeType[0], mimeType[1])
            : MediaType('image', 'jpeg'),
      ),
    );

    final response = await request.send();

    final body = await response.stream.bytesToString();

    if (response.statusCode != 200 &&
        response.statusCode != 201) {
      throw Exception(body);
    }

    return jsonDecode(body)['secure_url'];
  }

  //==========================================================
  // PROPERTY VIDEO
  //==========================================================

  Future<String> uploadPropertyVideo({
    required String propertyId,
    required File video,
  }) async {
    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/$cloudName/video/upload',
    );

    final request = http.MultipartRequest(
      'POST',
      uri,
    );

    request.fields['upload_preset'] = uploadPreset;

    request.fields['folder'] =
    'readyrentals/properties/$propertyId/videos';

    request.files.add(
      await http.MultipartFile.fromPath(
        'file',
        video.path,
      ),
    );

    final response = await request.send();

    final body = await response.stream.bytesToString();

    if (response.statusCode != 200 &&
        response.statusCode != 201) {
      throw Exception(body);
    }

    return jsonDecode(body)['secure_url'];
  }

  //==========================================================
  // PROFILE PHOTO
  //==========================================================

  Future<String> uploadProfileImage({
    required String uid,
    required File image,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse(
        'https://api.cloudinary.com/v1_1/$cloudName/image/upload',
      ),
    );

    request.fields['upload_preset'] = uploadPreset;

    request.fields['folder'] =
    'readyrentals/profile_images';

    request.fields['public_id'] =
    '${uid}_${DateTime.now().millisecondsSinceEpoch}';

    request.files.add(
      await http.MultipartFile.fromPath(
        'file',
        image.path,
      ),
    );

    final response = await request.send();

    if (response.statusCode != 200 &&
        response.statusCode != 201) {
      final error = await response.stream.bytesToString();
      throw Exception('Cloudinary upload failed: $error');
    }

    final body = await response.stream.bytesToString();

    return jsonDecode(body)['secure_url'];
  }

  //==========================================================
  // DELETE FILE
  //==========================================================

  /// Deletes a file from Cloudinary by its URL.
  /// Extracts the public_id from the URL and calls the destroy API.
  Future<void> deleteFile(String url) async {
    try {
      final publicId = _extractPublicId(url);
      if (publicId == null) return;

      final timestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;

      final uri = Uri.parse(
        'https://api.cloudinary.com/v1_1/$cloudName/resources/image/upload?public_ids=$publicId',
      );

      final response = await http.delete(
        uri,
        headers: {
          'Authorization': 'Basic ${base64Encode(utf8.encode('$apiKey:$apiSecret'))}',
        },
      );

      if (response.statusCode != 200) {
        developer.log('Cloudinary delete failed: ${response.body}');
      }
    } catch (e) {
      developer.log('Error deleting file: $e');
    }
  }

  /// Extracts the public_id from a Cloudinary URL.
  String? _extractPublicId(String url) {
    try {
      final uri = Uri.parse(url);
      final segments = uri.pathSegments;

      final uploadIndex = segments.indexOf('upload');
      if (uploadIndex == -1 || uploadIndex + 2 >= segments.length) return null;

      final publicIdSegments = segments.sublist(uploadIndex + 2);
      final publicIdWithExt = publicIdSegments.join('/');

      final lastDot = publicIdWithExt.lastIndexOf('.');
      if (lastDot == -1) return publicIdWithExt;

      return publicIdWithExt.substring(0, lastDot);
    } catch (e) {
      return null;
    }
  }
}