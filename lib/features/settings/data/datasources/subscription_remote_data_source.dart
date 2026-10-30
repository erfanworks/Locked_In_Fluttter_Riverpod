import 'dart:convert';
import 'package:locked_in/features/auth/data/models/user_model.dart';
import 'package:locked_in/features/settings/data/models/subscription_plan_model.dart';
import 'package:locked_in/features/settings/data/models/user_subscription_model.dart';
import 'package:locked_in/core/constants/api_endpoints.dart';
import 'package:locked_in/core/network/api_service.dart';
import 'package:locked_in/core/network/local_storage.dart';

abstract class SubscriptionRemoteDataSource {
  Future<List<SubscriptionPlanModel>> getPlans();
  Future<String> subscribeToPlan(String planId);
  Future<List<UserSubscriptionModel>> getSubscriptionHistory();
}

class SubscriptionRemoteDataSourceImpl implements SubscriptionRemoteDataSource {
  // The backend expects userId in the body; it is carried in the JWT payload
  String? _userIdFromToken() {
    final parts = LocalStorage.token?.split('.');
    if (parts == null || parts.length != 3) return null;
    try {
      final payload = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      ) as Map<String, dynamic>;
      return payload['id']?.toString();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<List<SubscriptionPlanModel>> getPlans() async {
    final response = await ApiService.get(ApiEndpoints.plan);

    if (response.isSuccess) {
      final List data = response.data['data'] ?? [];
      return data
          .map(
            (json) =>
                SubscriptionPlanModel.fromJson(json as Map<String, dynamic>),
          )
          .toList();
    } else {
      throw Exception(response.message);
    }
  }

  @override
  Future<String> subscribeToPlan(String planId) async {
    // Demo flow: backend activates the plan directly, no Stripe checkout
    final response = await ApiService.post(
      ApiEndpoints.subscriptionDemo,
      body: {
        'receipt': planId,
        'userId': _userIdFromToken() ?? LocalStorage.userId,
      },
    );

    if (response.isSuccess) {
      return response.data['message']?.toString() ??
          'Subscription created successfully';
    } else {
      throw Exception(response.message);
    }
  }

  @override
  Future<List<UserSubscriptionModel>> getSubscriptionHistory() async {
    final response = await ApiService.get(ApiEndpoints.subscriptionHistory);

    if (response.isSuccess) {
      final List data = response.data['data'] ?? [];
      return data
          .map(
            (json) =>
                UserSubscriptionModel.fromJson(json as Map<String, dynamic>),
          )
          .toList();
    } else {
      throw Exception(response.message);
    }
  }
}
