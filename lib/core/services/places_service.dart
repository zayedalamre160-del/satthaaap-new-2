import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../constants.dart';

class PlacesService {
  final String _apiKey = AppConstants.googleMapsApiKey;
  final String _baseUrl = 'https://maps.googleapis.com/maps/api/place';

  /// Search for any place in UAE - supports locations, establishments,
  /// restaurants, malls, gas stations, landmarks, etc.
  Future<List<PlacePrediction>> getAutocomplete({
    required String input,
    String? sessionToken,
  }) async {
    if (input.trim().isEmpty) return [];

    // Build URL with proper encoding for Arabic text
    final queryParams = <String, String>{
      'input': input,
      'key': _apiKey,
      'language': 'ar',
      'components': 'country:ae',
      // Location bias toward UAE center (Abu Dhabi) for better results
      'location': '24.4539,54.3773',
      'radius': '300000', // 300km radius covers all UAE
      if (sessionToken != null && sessionToken.isNotEmpty)
        'sessiontoken': sessionToken,
    };

    final uri = Uri.parse(
      '$_baseUrl/autocomplete/json',
    ).replace(queryParameters: queryParams);

    try {
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        debugPrint(
          '🔍 Places API status: ${data['status']}, results: ${(data['predictions'] as List?)?.length ?? 0}',
        );

        if (data['status'] == 'OK') {
          return (data['predictions'] as List)
              .map((p) => PlacePrediction.fromJson(p))
              .toList();
        } else if (data['status'] == 'ZERO_RESULTS') {
          return [];
        } else {
          debugPrint(
            '⚠️ Places API error: ${data['status']} - ${data['error_message'] ?? ''}',
          );
        }
      }
      return [];
    } catch (e) {
      debugPrint('❌ Places autocomplete error: $e');
      return [];
    }
  }

  /// Get detailed info about a place (coordinates + address)
  Future<PlaceDetails?> getPlaceDetails(
    String placeId, {
    String? sessionToken,
  }) async {
    final queryParams = <String, String>{
      'place_id': placeId,
      'fields': 'geometry,formatted_address,name',
      'key': _apiKey,
      'language': 'ar',
      if (sessionToken != null && sessionToken.isNotEmpty)
        'sessiontoken': sessionToken,
    };

    final uri = Uri.parse(
      '$_baseUrl/details/json',
    ).replace(queryParameters: queryParams);

    try {
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 'OK') {
          return PlaceDetails.fromJson(data['result']);
        }
      }
      return null;
    } catch (e) {
      debugPrint('❌ Place details error: $e');
      return null;
    }
  }
}

class PlacePrediction {
  final String? description;
  final String? placeId;
  final String? mainText;
  final String? secondaryText;

  PlacePrediction({
    this.description,
    this.placeId,
    this.mainText,
    this.secondaryText,
  });

  factory PlacePrediction.fromJson(Map<String, dynamic> json) {
    final structured = json['structured_formatting'] as Map<String, dynamic>?;
    return PlacePrediction(
      description: json['description'],
      placeId: json['place_id'],
      mainText: structured?['main_text'],
      secondaryText: structured?['secondary_text'],
    );
  }
}

class PlaceDetails {
  final String? formattedAddress;
  final String? name;
  final double? lat;
  final double? lng;

  PlaceDetails({this.formattedAddress, this.name, this.lat, this.lng});

  factory PlaceDetails.fromJson(Map<String, dynamic> json) {
    return PlaceDetails(
      formattedAddress: json['formatted_address'],
      name: json['name'],
      lat: json['geometry']?['location']?['lat'],
      lng: json['geometry']?['location']?['lng'],
    );
  }
}
