#!/usr/bin/env python3
"""App Store Connect のストア掲載情報を登録する。

登録済みの App Store Connect API キーを使って、以下を冪等に実行します。

1. App情報（表示名・サブタイトル・プライバシーポリシーURL）の設定
2. バージョン 1.0.0 の作成（既にあればそのまま利用）
3. 説明文・キーワード・プロモーション文・サポートURLの設定
4. スクリーンショットのアップロード（6.9インチ / 6.5インチ）

使い方:
    python tool/setup_app_metadata.py --dry-run   # 変更せず現状確認
    python tool/setup_app_metadata.py             # 実際に登録する
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path
from typing import Any

sys.path.insert(0, str(Path(__file__).resolve().parent))

from asc_client import AscClient, AscError, find_app, log, repo_root  # noqa: E402

LOCALE = 'ja'
VERSION_STRING = '1.0.0'
PLATFORM = 'IOS'

PRIVACY_POLICY_URL = 'https://hikuzawa.github.io/kokorotalk.html'
SUPPORT_URL = 'https://hikuzawa.github.io/kokorotalk-support.html'

# --- App情報（バージョンに依存しない） ---
# ASC に登録済みの表示名をそのまま維持する（短縮せず、既存の値と一致させている）
APP_NAME = 'こころトーク - 絵カードでおしゃべりサポート'  # 上限30文字
# 「こども」「お子様」など、主な対象が子どもだと示す語をここに入れないこと。
# 2026-09-04 に `こどものための絵カード会話アプリ` でガイドライン 2.3.8 で却下された。
# 「Kids カテゴリで出していないのに、子ども向けと読める」という理由。
# 名前・サブタイトル・アイコン・スクリーンショットが対象（概要は対象外だった）。
# 子ども向けと明示したい場合は Kids カテゴリが必要で、
# その場合はサードパーティ解析（firebase_analytics）を積めない。
APP_SUBTITLE = 'ことばの練習と意思疎通をサポート'  # 上限30文字

# --- バージョンごとの掲載情報 ---
# アプリ名にある語をここに入れない。Apple は 名前・サブタイトル・キーワードを
# まとめて索引するので、重複させると枠を捨てるだけになる。
# 2026-09-20 に `こころトーク` `絵カード` `おしゃべり` の3語が名前と重複していた
# （10語のうち実質7語しか効いていなかった）。
#
# キーワードは表示されないので、2.3.8 で指摘された「こども」系の語も入れられる
# （指摘対象は 名前・サブタイトル・アイコン・スクリーンショット）。
# AAC は成人（失語症など）でも使われるため、対象を子どもに限定しない語も入れる。
#
# **公開中のバージョンでは編集できない**（`cannot be edited at this time`）。
# 変更は次のバージョンに載る。
KEYWORDS = ('発達障害,自閉症,療育,言葉の練習,AAC,発語,知育,'
            '意思伝達,特別支援,ことばの遅れ,言語聴覚,失語症,コミュニケーション')  # 上限100文字
PROMOTIONAL_TEXT = (
    '広告は一切なし。タップするだけで言葉の練習ができる、'
    '絵カードコミュニケーション（AAC）アプリ。'
    '声のキャラクター選択も無料でお使いいただけます。'
)  # 上限170文字

DESCRIPTION = '''「こころトーク」は、言葉での意思伝達やコミュニケーションが難しいお子様（自閉症スペクトラム、発達障害、言葉の遅れなど）のために開発された、シンプルで直感的な絵カードおしゃべりサポート（AAC）アプリです。

お子様が「きほん」「きもち」「たべもの」「あくしょん」「ばしょ」のカテゴリから絵カードをタップするだけで、音声がその言葉を優しく読み上げます。絵カードを並べてセンテンス（文）を作ることもできるため、自分の要求や気持ちを相手に伝える練習に最適です。

◆ 特徴とこだわり

・広告は一切表示しません
お子様が誤ってタップしてしまう心配がないよう、このアプリには広告を一切入れていません。無料のままでも広告は出ません。

・すぐ使える40枚のプリセットカード
「はい」「いや」「たすけて」「ちょうだい」「もっと」「おわり」といったコミュニケーションの中核となる言葉を『きほん』カテゴリにまとめました。まずここから始められます。

・保護者確認つきの安全設計
設定・課金・分析の画面は、計算問題による保護者確認の後ろにあります。お子様が誤って設定を変えたり、購入操作をしてしまう心配がありません。

・シンプルで美しいパステルデザイン
お子様の視覚的な負担にならず、直感的に操作できるUI。カードの並び順は常に一定なので、位置で覚えることができます。

・こえのキャラクター選択（全ユーザー無料）
「おねえさん」「おにいさん」「アニメ声」「落ち着いたお兄さん」など、お子様が親しみやすい声のトーンを自由に変更できます。話速やピッチの調整も可能です。

・自分でカードをつくる
写真やイラストを使って、お気に入りの絵カードを新しく作ることができます（絵文字やテキストのみのカード作成にも対応）。

・しんどうフィードバック
タップしたときに心地よい振動が指先に伝わるため、操作の楽しさを引き立てます。

◆ ココロプレミアム（買い切り）でさらに便利に

一度のお支払いだけで、月額料金はかかりません。広告の有無はプランに関係ありません（無料でも広告なしです）。

・作成カード数無制限: 自分でつくるカスタムカードを制限なく何枚でも追加できます（無料版は5枚まで）。
・こころ分析レポート: お子様がどの言葉（カード）を多く使ったかを分析し、カテゴリの比率やよく使う言葉を可視化します。
・カードの表示・非表示: 使わないプリセットカードを非表示にし、画面の情報量を減らしてお子様の認知負荷を軽減できます。

「伝えたい」気持ちを大切にし、家族や学校、療育の現場でのコミュニケーションをサポートします。'''

WHATS_NEW = '初回リリースです。'

# 上限（App Store Connect の制約）
LIMITS = {
    'APP_NAME': (APP_NAME, 30),
    'APP_SUBTITLE': (APP_SUBTITLE, 30),
    'KEYWORDS': (KEYWORDS, 100),
    'PROMOTIONAL_TEXT': (PROMOTIONAL_TEXT, 170),
    'DESCRIPTION': (DESCRIPTION, 4000),
    'WHATS_NEW': (WHATS_NEW, 4000),
}

# スクリーンショットの表示タイプと、対応する画像フォルダ
SCREENSHOT_SETS = {
    'APP_IPHONE_67': 'store_assets/6.9-inch',
    'APP_IPHONE_65': 'store_assets/6.5-inch',
    # universal app のため iPad の登録も必須
    'APP_IPAD_PRO_3GEN_129': 'store_assets/ipad-13inch',
}


def validate_lengths() -> None:
    for name, (value, limit) in LIMITS.items():
        if len(value) > limit:
            raise AscError(f'{name} が長すぎます（{len(value)}文字 / 上限{limit}文字）')
        log(f'  {name}: {len(value)}文字 / 上限{limit}文字')


# --------------------------------------------------------------------------
# App情報（バージョンに依存しない項目）
# --------------------------------------------------------------------------

def update_app_info(client: AscClient, app_id: str, dry_run: bool) -> None:
    app_infos = client.get_all(f'/v1/apps/{app_id}/appInfos')
    # 編集可能なのは、まだ配信していない App情報
    editable = [
        info for info in app_infos
        if info.get('attributes', {}).get('appStoreState') not in {'READY_FOR_SALE', 'REPLACED_WITH_NEW_INFO'}
    ] or app_infos
    if not editable:
        raise AscError('App情報を取得できませんでした。')

    app_info_id = editable[0]['id']
    localizations = client.get_all(f'/v1/appInfos/{app_info_id}/appInfoLocalizations')
    target = next(
        (loc for loc in localizations if loc.get('attributes', {}).get('locale') == LOCALE),
        None,
    )

    if target is None:
        log(f'  App情報のローカライズ({LOCALE})が見つかりません。')
        return

    current = target.get('attributes', {})
    log(f'  現在の表示名: {current.get("name")!r}')
    log(f'  現在のプライバシーポリシーURL: {current.get("privacyPolicyUrl")!r}')

    if dry_run:
        return

    client.request(
        'PATCH',
        f"/v1/appInfoLocalizations/{target['id']}",
        body={
            'data': {
                'type': 'appInfoLocalizations',
                'id': target['id'],
                'attributes': {
                    'name': APP_NAME,
                    'subtitle': APP_SUBTITLE,
                    'privacyPolicyUrl': PRIVACY_POLICY_URL,
                },
            }
        },
    )
    log('  App情報（表示名・サブタイトル・プライバシーポリシーURL）を更新しました。')


# --------------------------------------------------------------------------
# バージョンと掲載文
# --------------------------------------------------------------------------

def ensure_version(client: AscClient, app_id: str, dry_run: bool) -> dict[str, Any] | None:
    """編集可能なバージョンを取得します。無ければ作成します。

    アプリ枠を作った時点で ASC 側がバージョンを自動生成していることがあり、
    その状態で新規作成しようとすると 409 になります。
    既存の編集可能なバージョンがあればそれを使い、
    バージョン番号が pubspec と違う場合だけ揃えます。
    """
    versions = client.get_all(
        f'/v1/apps/{app_id}/appStoreVersions',
        {'filter[platform]': PLATFORM, 'limit': 200},
    )

    for version in versions:
        attrs = version.get('attributes', {})
        log(f'  既存バージョン: {attrs.get("versionString")} (state={attrs.get("appStoreState")})')

    # 提出前で編集できる状態のもの
    editable_states = {
        'PREPARE_FOR_SUBMISSION',
        'DEVELOPER_REJECTED',
        'REJECTED',
        'METADATA_REJECTED',
        'INVALID_BINARY',
    }
    editable = [
        v for v in versions
        if v.get('attributes', {}).get('appStoreState') in editable_states
    ]

    if editable:
        version = editable[0]
        current_string = version.get('attributes', {}).get('versionString')
        if current_string == VERSION_STRING:
            log(f'  バージョン {VERSION_STRING} を使用します。')
            return version

        log(f'  バージョン番号を {current_string} → {VERSION_STRING} に変更します。')
        if dry_run:
            return version
        client.request(
            'PATCH',
            f"/v1/appStoreVersions/{version['id']}",
            body={
                'data': {
                    'type': 'appStoreVersions',
                    'id': version['id'],
                    'attributes': {'versionString': VERSION_STRING},
                }
            },
        )
        return version

    log(f'  編集可能なバージョンがありません。{VERSION_STRING} を作成します。')
    if dry_run:
        return None

    created = client.request(
        'POST',
        '/v1/appStoreVersions',
        body={
            'data': {
                'type': 'appStoreVersions',
                'attributes': {
                    'platform': PLATFORM,
                    'versionString': VERSION_STRING,
                },
                'relationships': {
                    'app': {'data': {'type': 'apps', 'id': app_id}},
                },
            }
        },
    )['data']
    log(f'  バージョン {VERSION_STRING} を作成しました。')
    return created


def update_version_localization(client: AscClient, version_id: str, dry_run: bool) -> None:
    localizations = client.get_all(
        f'/v1/appStoreVersions/{version_id}/appStoreVersionLocalizations'
    )
    target = next(
        (loc for loc in localizations if loc.get('attributes', {}).get('locale') == LOCALE),
        None,
    )

    attributes = {
        'description': DESCRIPTION,
        'keywords': KEYWORDS,
        'promotionalText': PROMOTIONAL_TEXT,
        'supportUrl': SUPPORT_URL,
        'whatsNew': WHATS_NEW,
    }

    if dry_run:
        log(f'  掲載文のローカライズ: {"あり" if target else "なし"}')
        return

    if target is None:
        client.request(
            'POST',
            '/v1/appStoreVersionLocalizations',
            body={
                'data': {
                    'type': 'appStoreVersionLocalizations',
                    'attributes': {'locale': LOCALE, **attributes},
                    'relationships': {
                        'appStoreVersion': {
                            'data': {'type': 'appStoreVersions', 'id': version_id}
                        },
                    },
                }
            },
        )
        log('  掲載文を作成しました。')
    else:
        # whatsNew は初回リリースでは設定できないことがあるため、失敗したら外して再試行
        try:
            client.request(
                'PATCH',
                f"/v1/appStoreVersionLocalizations/{target['id']}",
                body={
                    'data': {
                        'type': 'appStoreVersionLocalizations',
                        'id': target['id'],
                        'attributes': attributes,
                    }
                },
            )
        except AscError as exc:
            if 'whatsNew' not in str(exc):
                raise
            attributes.pop('whatsNew')
            client.request(
                'PATCH',
                f"/v1/appStoreVersionLocalizations/{target['id']}",
                body={
                    'data': {
                        'type': 'appStoreVersionLocalizations',
                        'id': target['id'],
                        'attributes': attributes,
                    }
                },
            )
        log('  掲載文を更新しました。')


# --------------------------------------------------------------------------
# スクリーンショット
# --------------------------------------------------------------------------

def upload_screenshots(
    client: AscClient, version_id: str, dry_run: bool, replace: bool = False
) -> None:
    localizations = client.get_all(
        f'/v1/appStoreVersions/{version_id}/appStoreVersionLocalizations'
    )
    target = next(
        (loc for loc in localizations if loc.get('attributes', {}).get('locale') == LOCALE),
        None,
    )
    if target is None:
        log('  掲載文のローカライズが無いため、スクリーンショットは登録できません。')
        return

    existing_sets = client.get_all(
        f"/v1/appStoreVersionLocalizations/{target['id']}/appScreenshotSets"
    )
    by_type = {
        s.get('attributes', {}).get('screenshotDisplayType'): s for s in existing_sets
    }

    for display_type, folder in SCREENSHOT_SETS.items():
        directory = repo_root() / folder
        images = sorted(directory.glob('*.png'))
        if not images:
            log(f'  {display_type}: 画像が見つかりません（{folder}）')
            continue

        screenshot_set = by_type.get(display_type)
        if screenshot_set is not None:
            current = client.get_all(
                f"/v1/appScreenshotSets/{screenshot_set['id']}/appScreenshots"
            )
            if current and not replace:
                log(f'  {display_type}: 登録済み（{len(current)}枚）のためスキップします。')
                continue
            if current and replace:
                log(f'  {display_type}: 既存の{len(current)}枚を差し替えます。')
                if not dry_run:
                    for shot in current:
                        client.request('DELETE', f"/v1/appScreenshots/{shot['id']}")

        log(f'  {display_type}: {len(images)}枚を登録します（{folder}）')
        if dry_run:
            continue

        if screenshot_set is None:
            screenshot_set = client.request(
                'POST',
                '/v1/appScreenshotSets',
                body={
                    'data': {
                        'type': 'appScreenshotSets',
                        'attributes': {'screenshotDisplayType': display_type},
                        'relationships': {
                            'appStoreVersionLocalization': {
                                'data': {
                                    'type': 'appStoreVersionLocalizations',
                                    'id': target['id'],
                                }
                            },
                        },
                    }
                },
            )['data']

        for image_path in images:
            content = image_path.read_bytes()
            reservation = client.request(
                'POST',
                '/v1/appScreenshots',
                body={
                    'data': {
                        'type': 'appScreenshots',
                        'attributes': {
                            'fileName': image_path.name,
                            'fileSize': len(content),
                        },
                        'relationships': {
                            'appScreenshotSet': {
                                'data': {
                                    'type': 'appScreenshotSets',
                                    'id': screenshot_set['id'],
                                }
                            },
                        },
                    }
                },
            )['data']

            client.upload_asset(reservation, content)
            client.request(
                'PATCH',
                f"/v1/appScreenshots/{reservation['id']}",
                body={
                    'data': {
                        'type': 'appScreenshots',
                        'id': reservation['id'],
                        'attributes': {
                            'uploaded': True,
                            'sourceFileChecksum': client.checksum(content),
                        },
                    }
                },
            )
            log(f'    {image_path.name} をアップロードしました。')


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--dry-run', action='store_true', help='変更せず現状だけ表示します。')
    parser.add_argument(
        '--replace-screenshots',
        action='store_true',
        help='登録済みのスクリーンショットを削除してから入れ直します。',
    )
    args = parser.parse_args()

    try:
        log('文字数の確認:')
        validate_lengths()

        client = AscClient.create()
        app = find_app(client)
        app_id = app['id']
        log(f"\nアプリ: {app['attributes'].get('name')} / id={app_id}")

        log('\n[1] App情報')
        update_app_info(client, app_id, args.dry_run)

        log(f'\n[2] バージョン {VERSION_STRING}')
        version = ensure_version(client, app_id, args.dry_run)
        if version is None:
            log('  バージョンが無いため、掲載文とスクリーンショットはスキップします。')
            return 0

        log('\n[3] 掲載文')
        update_version_localization(client, version['id'], args.dry_run)

        log('\n[4] スクリーンショット')
        upload_screenshots(
            client, version['id'], args.dry_run, replace=args.replace_screenshots
        )

        log('\n完了しました。')
        return 0

    except AscError as exc:
        log(f'\nエラー: {exc}')
        return 1


if __name__ == '__main__':
    sys.exit(main())
