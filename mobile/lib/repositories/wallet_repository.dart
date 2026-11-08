import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/api_endpoints.dart';
import '../core/network/api_client.dart';
import '../models/wallet.dart';

final walletRepositoryProvider = Provider<WalletRepository>((ref) {
  final dio = ref.watch(dioProvider);
  return WalletRepository(dio);
});

class WalletRepository {
  final Dio _dio;

  WalletRepository(this._dio);

  Future<WalletModel> getWallet() async {
    final response = await _dio.get(ApiEndpoints.wallet);
    return WalletModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }
}
