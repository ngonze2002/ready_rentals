import 'dart:io';

import 'package:dio/dio.dart';

class CloudinaryService {
  static const String cloudName = "fhhex1te";
  static const String uploadPreset = "readyrentals";

  final Dio _dio = Dio();

  Future<String> uploadImage(File file) async {
    final url =
        "https://api.cloudinary.com/v1_1/$cloudName/image/upload";

    final formData = FormData.fromMap({
      "file": await MultipartFile.fromFile(file.path),
      "upload_preset": uploadPreset,
    });

    final response = await _dio.post(
      url,
      data: formData,
    );

    return response.data["secure_url"];
  }

  Future<String> uploadVideo(File file) async {
    final url =
        "https://api.cloudinary.com/v1_1/$cloudName/video/upload";

    final formData = FormData.fromMap({
      "file": await MultipartFile.fromFile(file.path),
      "upload_preset": uploadPreset,
    });

    final response = await _dio.post(
      url,
      data: formData,
    );

    return response.data["secure_url"];
  }
}