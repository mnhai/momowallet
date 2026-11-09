import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/api_endpoints.dart';
import '../core/network/api_client.dart';
import '../models/ekyc_profile.dart';
import '../models/ekyc_session.dart';

final ekycRepositoryProvider = Provider<EkycRepository>((ref) {
  final dio = ref.watch(dioProvider);
  return EkycRepository(dio);
});

class EkycRepository {
  final Dio _dio;

  EkycRepository(this._dio);

  Future<EkycSessionModel> createSession() async {
    final response = await _dio.post(ApiEndpoints.ekycSessions);
    return EkycSessionModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<UploadImageResponseModel> uploadImage({
    required String ekycId,
    required String slot,
    String? filePath,
    String? simulatedPath,
  }) async {
    if (filePath != null && filePath.isNotEmpty) {
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(filePath, filename: '${slot.toLowerCase()}.jpg'),
      });
      final response = await _dio.put(
        ApiEndpoints.ekycImage(ekycId, slot),
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
      );
      return UploadImageResponseModel.fromJson(response.data['data'] as Map<String, dynamic>);
    } else {
      final response = await _dio.put(
        ApiEndpoints.ekycImage(ekycId, slot),
        data: {'imageUrl': simulatedPath ?? '/uploads/mock_$slot.jpg'},
        options: Options(contentType: 'application/json'),
      );
      return UploadImageResponseModel.fromJson(response.data['data'] as Map<String, dynamic>);
    }
  }

  Future<EkycProfileModel> submitVerification(String ekycId) async {
    final response = await _dio.post(ApiEndpoints.ekycSubmit(ekycId));
    return EkycProfileModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<EkycProfileModel> getProfile(String ekycId) async {
    final response = await _dio.get(ApiEndpoints.ekycProfile(ekycId));
    return EkycProfileModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<EkycProfileModel> getMyEkyc() async {
    final response = await _dio.get(ApiEndpoints.ekycMe);
    return EkycProfileModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }
}
