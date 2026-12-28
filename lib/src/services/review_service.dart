import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';

import '../config/app_config.dart';
import 'storage_service.dart';

/// 保護者確認後の設定画面でのみアプリレビューを静かに依頼するサービス。
/// お子様が操作する絵カード画面には一切表示しません。
class ReviewService {
  ReviewService(
    this._storageService, {
    Future<bool> Function()? isAvailable,
    Future<void> Function()? requestReview,
    Future<void> Function(String appStoreId)? openStoreListing,
    DateTime Function()? now,
  })  : _isAvailable = isAvailable ?? (() => InAppReview.instance.isAvailable()),
        _requestReview =
            requestReview ?? (() => InAppReview.instance.requestReview()),
        _openStoreListing = openStoreListing ??
            ((id) => InAppReview.instance.openStoreListing(appStoreId: id)),
        _now = now ?? DateTime.now;

  static const int minSettingsOpens = 3;
  static const Duration cooldown = Duration(days: 90);

  final StorageService _storageService;
  final Future<bool> Function() _isAvailable;
  final Future<void> Function() _requestReview;
  final Future<void> Function(String appStoreId) _openStoreListing;
  final DateTime Function() _now;

  /// 設定画面（保護者確認後）を開いた際に呼び出し、条件を満たせば1度だけ依頼します。
  Future<bool> maybeRequestReview() async {
    try {
      final opens = await _storageService.incrementSettingsOpenCount();
      if (opens < minSettingsOpens) return false;

      final nowMs = _now().millisecondsSinceEpoch;
      final lastMs = _storageService.getReviewLastRequestedMs();
      if (lastMs > 0 && nowMs - lastMs < cooldown.inMilliseconds) {
        return false;
      }

      if (!await _isAvailable()) return false;
      await _requestReview();
      await _storageService.saveReviewLastRequestedMs(nowMs);
      return true;
    } catch (e) {
      debugPrint('ReviewService.maybeRequestReview skipped: $e');
      return false;
    }
  }

  /// App Store のレビュー画面を明示的に開きます。
  Future<bool> openStoreReview() async {
    try {
      await _openStoreListing(AppConfig.appStoreId);
      return true;
    } catch (e) {
      debugPrint('ReviewService.openStoreReview failed: $e');
      return false;
    }
  }
}
