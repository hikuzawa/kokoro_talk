import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../config/app_config.dart';
import '../theme/aura_theme.dart';

/// 表示する法務ドキュメントの種類。
enum LegalDocument { privacyPolicy, termsOfUse, purchaseTerms }

/// プライバシーポリシー・利用規約・購入条件の表示画面。
///
/// ストア審査（Apple App Store Review Guideline 3.1.2 / Google Play）では、
/// これらをアプリ内から参照できることが求められます。
/// オフラインでも必ず読めるよう、通信を必要としないアプリ内テキストとして同梱しています。
class LegalScreen extends StatelessWidget {
  final LegalDocument document;

  const LegalScreen({super.key, required this.document});

  static Future<void> open(BuildContext context, LegalDocument document) {
    return Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => LegalScreen(document: document)),
    );
  }

  String get _title {
    switch (document) {
      case LegalDocument.privacyPolicy:
        return 'プライバシーポリシー';
      case LegalDocument.termsOfUse:
        return '利用規約';
      case LegalDocument.purchaseTerms:
        return 'ココロプレミアムの購入について';
    }
  }

  String get _body {
    switch (document) {
      case LegalDocument.privacyPolicy:
        return _privacyPolicyText;
      case LegalDocument.termsOfUse:
        return _termsOfUseText;
      case LegalDocument.purchaseTerms:
        return _purchaseTermsText;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_title, style: const TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.copy_outlined),
            tooltip: '本文をコピー',
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: _body));
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('本文をコピーしました。')),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
          child: SelectableText(
            _body,
            style: const TextStyle(
              fontSize: 14,
              height: 1.75,
              color: AuraTheme.pastelTextPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

const String _privacyPolicyText = '''
【こころトーク プライバシーポリシー】

本アプリ「こころトーク」（以下「本アプリ」）における、利用者の情報の取り扱いについて説明します。

■ 1. 個人情報の取得について
本アプリは、氏名・住所・電話番号・メールアドレスなどの個人を直接特定する情報を取得しません。アカウント登録も不要です。

■ 2. アプリ内で作成したデータ
作成した絵カード、写真、カードのタップ回数などのデータは、すべてお使いの端末内にのみ保存されます。開発者のサーバーへ送信されることはありません。アプリを削除すると、これらのデータも端末から削除されます。

■ 3. 写真・カメラへのアクセス
オリジナルの絵カードを作成する目的でのみ、カメラおよび写真ライブラリへのアクセスを求めます。選択された画像は端末内のアプリ専用領域にコピーされ、外部へ送信されることはありません。許可しない場合でも、絵文字カードや文字カードの作成、およびその他すべての機能をご利用いただけます。

■ 4. 広告について
本アプリは、お子様が使うことを前提としているため、誤タップによる意図しない遷移を防ぐ目的で、
アプリ内に広告を一切表示しません。広告配信のためのSDKも組み込んでいません。

■ 5. 第三者サービスの利用
本アプリが利用する第三者サービスは、以下のみです。

・Google Firebase Analytics（利用状況の分析）
　どの画面が使われているか等の統計情報を、個人を特定しない形で取得します。

アプリ内課金は Apple（App Store）および Google（Google Play）の仕組みのみを利用しています。決済情報はApple / Googleが管理し、開発者が受け取ることはありません。課金管理のための外部サービスは利用していません。

各サービスにおける情報の取り扱いは、それぞれの提供事業者のプライバシーポリシーをご確認ください。

■ 6. お子様の利用について
本アプリは、意思伝達に支援が必要なお子様とその保護者・支援者の方の利用を想定しています。設定・課金・分析機能には保護者確認（計算問題）を設けており、お子様が誤って操作できないようにしています。

■ 7. お問い合わせ
本ポリシーに関するお問い合わせは、下記のサポートページからご連絡ください。

${AppConfig.supportUrl}

■ 8. 本ポリシーの変更
本ポリシーの内容は、必要に応じて変更されることがあります。重要な変更を行う場合は、アプリ内またはストアの説明文にてお知らせします。
''';

const String _termsOfUseText = '''
【こころトーク 利用規約】

■ 第1条（適用）
本規約は、本アプリ「こころトーク」の利用条件を定めるものです。利用者は、本アプリを利用することで本規約に同意したものとみなされます。

■ 第2条（利用目的）
本アプリは、意思伝達に支援が必要なお子様のコミュニケーション（AAC：拡大・代替コミュニケーション）を補助することを目的としたツールです。医療機器ではなく、診断・治療・療育の専門的判断を代替するものではありません。専門的な支援については、医師・言語聴覚士等の専門家にご相談ください。

■ 第3条（禁止事項）
利用者は、本アプリの利用にあたり、次の行為をしてはなりません。
1. 法令または公序良俗に違反する行為
2. 本アプリの複製、改変、リバースエンジニアリング、再配布
3. 本アプリの運営を妨害する行為

■ 第4条（データの保存と責任）
本アプリで作成したデータは、すべて利用者の端末内にのみ保存されます。端末の故障・紛失・アプリの削除等によるデータの消失について、開発者は責任を負いかねます。大切なデータは、必要に応じて別途記録を残してください。

■ 第5条（免責事項）
開発者は、本アプリの内容の正確性・完全性・有用性について保証するものではありません。本アプリの利用によって生じた損害について、法令上許される範囲で責任を負わないものとします。

■ 第6条（サービスの変更・終了）
開発者は、利用者への事前の通知なく、本アプリの内容の変更または提供の終了を行うことができるものとします。

■ 第7条（準拠法）
本規約の解釈にあたっては、日本法を準拠法とします。

■ 第8条（音声合成クレジット）
本アプリのプリセット絵カードの読み上げ音声は、「VOICEVOX Nemo」を使用して生成しています。

■ お問い合わせ
サポートページ: ${AppConfig.supportUrl}
''';

const String _purchaseTermsText = '''
【ココロプレミアムについて】

■ 商品名
${AppConfig.premiumProductName}

■ 料金
${AppConfig.premiumFallbackPriceLabel}（税込）／ 買い切り（1回限りのお支払い）

※ 実際の価格はお使いの国・地域のストア表示に従います。購入画面には常にストア上の最新価格が表示されます。

■ 自動更新について
本商品は買い切りです。サブスクリプション（定期購読）ではありません。
自動更新や月額料金は一切発生しません。一度ご購入いただければ、追加のお支払いなくそのままお使いいただけます。

■ 含まれる機能
・自分でつくるカードが無制限（無料版は5枚まで）
・こころ分析レポート（よく使う言葉・カテゴリ比率の可視化）
・カードの表示／非表示の切り替え

■ 購入の復元
機種変更や再インストールを行った場合は、プレミアムのご案内画面にある「復元する」ボタンから、購入済みの状態を復元できます。
購入時と同じApple ID / Googleアカウントでサインインしている必要があります。追加の料金はかかりません。

■ 返金について
購入後の返金は、Apple および Google の定めるポリシーに従います。開発者側で個別に返金の手続きを行うことはできません。

・iPhone / iPad の場合
　reportaproblem.apple.com から返金を申請できます。

・Android の場合
　Google Play ヘルプの「払い戻しをリクエストする」から申請できます。

■ ご購入前のご確認のお願い
プレミアムの各機能は、無料の状態でもアプリ内でご確認いただけます（鍵アイコンの項目をタップすると内容が表示されます）。
お使いの環境に合うかご確認のうえ、ご購入をご検討ください。

■ お問い合わせ
サポートページ: ${AppConfig.supportUrl}
''';
