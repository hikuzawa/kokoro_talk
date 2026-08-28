import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../config/app_config.dart';
import '../theme/aura_theme.dart';

/// 表示する法務ドキュメントの種類。
enum LegalDocument { privacyPolicy, termsOfUse, subscriptionTerms }

/// プライバシーポリシー・利用規約・サブスクリプション条件の表示画面。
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
      case LegalDocument.subscriptionTerms:
        return 'サブスクリプションについて';
    }
  }

  String get _body {
    switch (document) {
      case LegalDocument.privacyPolicy:
        return _privacyPolicyText;
      case LegalDocument.termsOfUse:
        return _termsOfUseText;
      case LegalDocument.subscriptionTerms:
        return _subscriptionTermsText;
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

■ 4. 第三者サービスの利用
本アプリでは、以下の第三者サービスを利用しています。各サービスは、広告配信や利用状況の分析のために、端末の識別子等の情報を取得する場合があります。

・Google AdMob（広告配信）
　無料プランでのみ画面下部にバナー広告を表示します。プレミアムプランに加入すると広告は表示されません。
・Google Firebase Analytics（利用状況の分析）
　どの画面が使われているか等の統計情報を、個人を特定しない形で取得します。
・RevenueCat（サブスクリプションの管理）
　プレミアムプランの購入・更新状態の管理に利用します。決済情報そのものはApple / Googleが管理し、開発者が受け取ることはありません。

各サービスにおける情報の取り扱いは、それぞれの提供事業者のプライバシーポリシーをご確認ください。

■ 5. お子様の利用について
本アプリは、意思伝達に支援が必要なお子様とその保護者・支援者の方の利用を想定しています。設定・課金・分析機能には保護者確認（計算問題）を設けており、お子様が誤って操作できないようにしています。

■ 6. お問い合わせ
本ポリシーに関するお問い合わせは、下記までご連絡ください。

${AppConfig.supportEmail}

■ 7. 本ポリシーの変更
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

■ お問い合わせ
${AppConfig.supportEmail}
''';

const String _subscriptionTermsText = '''
【ココロプレミアムについて】

■ プラン名
${AppConfig.premiumProductName}

■ 料金
${AppConfig.premiumPriceLabel}（税込）

■ 期間
${AppConfig.premiumPeriodLabel}

■ 含まれる機能
・自分でつくるカードが無制限（無料プランは5枚まで）
・こころ分析レポート（よく使う言葉・カテゴリ比率の可視化）
・カードの表示／非表示の切り替え
・広告の完全非表示

■ 自動更新について
サブスクリプションは自動更新されます。現在の期間が終了する24時間以上前に自動更新をオフにしない限り、同じ期間・同じ料金で自動的に更新され、期間終了の24時間以内にアカウントへ課金されます。

■ 解約方法
解約はいつでも可能です。アプリを削除しただけでは解約されませんのでご注意ください。

・iPhone / iPad の場合
　「設定」アプリ →（画面上部のご自身の名前）→「サブスクリプション」→「こころトーク」→「サブスクリプションをキャンセルする」

・Android の場合
　「Google Play ストア」アプリ →（右上のプロフィールアイコン）→「お支払いと定期購入」→「定期購入」→「こころトーク」→「定期購入を解約」

解約後も、支払い済みの期間が終了するまではプレミアム機能をご利用いただけます。期間途中の解約による日割りでの返金は行われません。

■ 購入の復元
機種変更や再インストールを行った場合は、プレミアムのご案内画面にある「復元する」ボタンから、購入済みの状態を復元できます（購入時と同じApple ID / Googleアカウントでのサインインが必要です）。

■ お問い合わせ
${AppConfig.supportEmail}
''';
