import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../config/app_config.dart';
import 'storage_service.dart';

/// ストアとのやり取りだけを担当する薄いラッパー。
/// 状態管理は [PremiumController] が持ちます。
class PurchaseService {
  final InAppPurchase _iap = InAppPurchase.instance;

  Future<bool> isAvailable() => _iap.isAvailable();

  Stream<List<PurchaseDetails>> get purchaseStream => _iap.purchaseStream;

  Future<ProductDetails?> queryProduct() async {
    final response = await _iap.queryProductDetails({AppConfig.premiumProductId});
    if (response.error != null) {
      debugPrint('queryProductDetails error: ${response.error}');
      return null;
    }
    if (response.productDetails.isEmpty) {
      debugPrint('商品 ${AppConfig.premiumProductId} がストアに見つかりませんでした。');
      return null;
    }
    return response.productDetails.first;
  }

  /// 買い切り（非消費型）商品の購入を開始します。
  Future<void> buy(ProductDetails product) {
    return _iap.buyNonConsumable(purchaseParam: PurchaseParam(productDetails: product));
  }

  Future<void> restorePurchases() => _iap.restorePurchases();

  Future<void> completePurchase(PurchaseDetails purchase) =>
      _iap.completePurchase(purchase);
}

/// 購入処理の進行状態。
enum PurchaseFlowStatus { idle, loading, purchasing, error }

/// プレミアム（買い切り）の購入・復元と、解放状態を管理するコントローラー。
///
/// 購入結果はストアからの `purchaseStream` 経由で非同期に届くため、
/// 購入ボタンの完了を待つのではなく、このストリームを購読して状態を確定させます。
class PremiumController extends ChangeNotifier {
  final PurchaseService _purchaseService;
  final StorageService _storageService;

  StreamSubscription<List<PurchaseDetails>>? _subscription;

  PurchaseFlowStatus _status = PurchaseFlowStatus.idle;
  ProductDetails? _product;
  String? _errorMessage;

  /// 直前の操作で購入・復元が成立したか（UIの通知表示に使用）。
  bool _lastActionUnlocked = false;

  PremiumController(this._purchaseService, this._storageService);

  PurchaseFlowStatus get status => _status;
  ProductDetails? get product => _product;
  String? get errorMessage => _errorMessage;
  bool get isPremium => _storageService.isPremium();
  bool get isBusy =>
      _status == PurchaseFlowStatus.loading || _status == PurchaseFlowStatus.purchasing;

  /// 画面に表示する価格。
  ///
  /// ストアから取得できた価格をそのまま表示します。
  /// これは StoreKit がサインイン中のアカウントの国に合わせて整形した文字列なので、
  /// アカウントの国が日本以外なら、その国の通貨で表示されます
  /// （実際に請求される金額と一致させるため、通貨を勝手に置き換えることはしません）。
  ///
  /// 日本円のときだけ、日本での一般的な表記に合わせて「600円」の形にします。
  String get priceLabel {
    final product = _product;
    if (product == null) return AppConfig.premiumFallbackPriceLabel;

    if (product.currencyCode.toUpperCase() == 'JPY') {
      final amount = product.rawPrice;
      final rounded = amount.roundToDouble();
      final text = amount == rounded
          ? rounded.toInt().toString()
          : amount.toString();
      return '$text円';
    }

    return product.price;
  }

  /// 表示中の価格が日本円かどうか（案内文の出し分けに使用）。
  bool get isJapaneseYen => _product?.currencyCode.toUpperCase() == 'JPY';

  /// ストアが返した通貨コード（例: JPY, USD）。原因の切り分け用に画面へ出します。
  String? get currencyCode => _product?.currencyCode.toUpperCase();

  /// ストアの購読を開始し、商品情報を取得します。
  Future<void> init() async {
    // テスト実行時や非対応プラットフォームではストアに接続しません。
    if (Platform.environment.containsKey('FLUTTER_TEST')) return;
    if (!Platform.isAndroid && !Platform.isIOS) return;

    _subscription = _purchaseService.purchaseStream.listen(
      _onPurchaseUpdate,
      onError: (Object e) => debugPrint('purchaseStream error: $e'),
    );

    await loadProduct();
  }

  /// ストアから商品情報を取得します。
  Future<void> loadProduct() async {
    _setStatus(PurchaseFlowStatus.loading);
    try {
      if (!await _purchaseService.isAvailable()) {
        _fail('ストアに接続できませんでした。');
        return;
      }
      _product = await _purchaseService.queryProduct();
      _errorMessage = _product == null ? '商品情報を取得できませんでした。' : null;
      _setStatus(PurchaseFlowStatus.idle);
    } catch (e) {
      debugPrint('loadProduct failed: $e');
      _fail('商品情報の取得に失敗しました。');
    }
  }

  /// 購入を開始します。結果は [_onPurchaseUpdate] で確定します。
  Future<void> buy() async {
    final product = _product;
    if (product == null) {
      _fail('商品情報を取得できていないため購入できません。');
      return;
    }
    _setStatus(PurchaseFlowStatus.purchasing);
    try {
      await _purchaseService.buy(product);
    } catch (e) {
      debugPrint('buy failed: $e');
      _fail('購入手続きを開始できませんでした。');
    }
  }

  /// 購入の復元。Appleの審査要件として購入導線には必ず復元も置きます。
  Future<void> restore() async {
    _lastActionUnlocked = false;
    _setStatus(PurchaseFlowStatus.purchasing);
    try {
      await _purchaseService.restorePurchases();
      // 復元結果もストリームで届くため、少し待ってから状態を確定させます。
      await Future<void>.delayed(const Duration(seconds: 2));
      if (_status == PurchaseFlowStatus.purchasing) {
        _setStatus(PurchaseFlowStatus.idle);
      }
    } catch (e) {
      debugPrint('restore failed: $e');
      _fail('購入情報の復元に失敗しました。');
    }
  }

  /// 直前の購入・復元で解放されたかどうかを読み取り、フラグを消費します。
  bool consumeUnlockedFlag() {
    final unlocked = _lastActionUnlocked;
    _lastActionUnlocked = false;
    return unlocked;
  }

  Future<void> _onPurchaseUpdate(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      if (purchase.productID != AppConfig.premiumProductId) continue;

      switch (purchase.status) {
        case PurchaseStatus.pending:
          _setStatus(PurchaseFlowStatus.purchasing);
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          await _storageService.savePremium(true);
          _lastActionUnlocked = true;
          _errorMessage = null;
          _setStatus(PurchaseFlowStatus.idle);
        case PurchaseStatus.error:
          debugPrint('purchase error: ${purchase.error}');
          _fail('購入手続きでエラーが発生しました。');
        case PurchaseStatus.canceled:
          _errorMessage = null;
          _setStatus(PurchaseFlowStatus.idle);
      }

      // ストアへ処理完了を通知しないと、購入が保留のままになります。
      if (purchase.pendingCompletePurchase) {
        await _purchaseService.completePurchase(purchase);
      }
    }
  }

  void _setStatus(PurchaseFlowStatus status) {
    _status = status;
    notifyListeners();
  }

  void _fail(String message) {
    _errorMessage = message;
    _setStatus(PurchaseFlowStatus.error);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
