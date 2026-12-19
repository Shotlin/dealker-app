import 'package:dio/dio.dart';

import 'package:dealker_app/core/constants/api_constants.dart';

class DeletionBlocker {
  const DeletionBlocker({required this.type, required this.message});

  final String type;
  final String message;

  factory DeletionBlocker.fromJson(Map<String, dynamic> json) =>
      DeletionBlocker(
        type: json['type'] as String,
        message: json['message'] as String,
      );
}

class DeletionCheck {
  const DeletionCheck({required this.canDelete, required this.blockers});

  final bool canDelete;
  final List<DeletionBlocker> blockers;
}

class AccountDeletionBlocked implements Exception {
  const AccountDeletionBlocked(this.blockers);

  final List<DeletionBlocker> blockers;
}

class AccountDeletionRepository {
  const AccountDeletionRepository(this._dio);

  final Dio _dio;

  Future<DeletionCheck> check() async {
    final response = await _dio.get<Map<String, dynamic>>(
      ApiConstants.deletionCheck,
    );
    final data = response.data!;
    final blockers = _readBlockers(data);
    return DeletionCheck(
      canDelete: data['can_delete'] == true && blockers.isEmpty,
      blockers: blockers,
    );
  }

  Future<void> delete({String? reason}) async {
    try {
      final response = await _dio.delete<Map<String, dynamic>>(
        ApiConstants.deleteAccount,
        data: <String, dynamic>{if (reason != null) 'reason': reason},
      );
      if (response.data?['deleted'] != true) {
        throw const FormatException('Account deletion was not confirmed.');
      }
    } on DioException catch (error) {
      final data = error.response?.data;
      if (error.response?.statusCode == 409 &&
          data is Map<String, dynamic> &&
          data['code'] == 'DELETION_BLOCKED') {
        throw AccountDeletionBlocked(_readBlockers(data));
      }
      rethrow;
    }
  }

  List<DeletionBlocker> _readBlockers(Map<String, dynamic> data) =>
      (data['blockers'] as List<dynamic>)
          .map((item) => DeletionBlocker.fromJson(item as Map<String, dynamic>))
          .toList(growable: false);
}
