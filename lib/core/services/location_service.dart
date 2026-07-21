import 'dart:convert';
import 'package:flutter/services.dart';

class LocationService {
  static Future<Map<String, dynamic>> loadLocations() async {
    final String jsonString =
    await rootBundle.loadString('assets/data/kenya_locations.json');

    return json.decode(jsonString);
  }
}