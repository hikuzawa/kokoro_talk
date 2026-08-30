#!/usr/bin/env python3
"""App Store Connect の申請フォーム項目を設定する。

GarageNote が1回目の審査提出で「埋まっていなかった」と記録している項目
（価格・カテゴリ・コンテンツ配信権・年齢制限）をまとめて設定します。

1. 価格（無料）
2. カテゴリ（プライマリ／セカンダリ）
3. コンテンツ配信権の申告
4. 年齢制限（レーティング）の申告

なお「アプリのプライバシー（データ収集の申告）」はAPIが無く、
App Store Connect の画面での作業になります。

使い方:
    python tool/setup_app_settings.py --dry-run
    python tool/setup_app_settings.py
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path
from typing import Any

sys.path.insert(0, str(Path(__file__).resolve().parent))

from asc_client import AscClient, AscError, find_app, log  # noqa: E402

BASE_TERRITORY = 'JPN'

# 無料アプリ
PRICE_CUSTOMER = '0'

# カテゴリ（App Store Connect のカテゴリID）
PRIMARY_CATEGORY = 'EDUCATION'
SECONDARY_CATEGORY = 'MEDICAL'

# 第三者のコンテンツを含まない（絵文字とユーザー自身の写真のみ）
CONTENT_RIGHTS = 'DOES_NOT_USE_THIRD_PARTY_CONTENT'

# 年齢制限の申告。
# 頻度を答える項目は NONE、はい/いいえの項目は False を基本とする。
# 唯一 parentalControls だけは True（保護者確認を実装しているため）。
AGE_RATING = {
    # 頻度で答える項目
    'alcoholTobaccoOrDrugUseOrReferences': 'NONE',
    'contests': 'NONE',
    'gamblingSimulated': 'NONE',
    'gunsOrOtherWeapons': 'NONE',
    'horrorOrFearThemes': 'NONE',
    'matureOrSuggestiveThemes': 'NONE',
    'medicalOrTreatmentInformation': 'NONE',
    'profanityOrCrudeHumor': 'NONE',
    'sexualContentGraphicAndNudity': 'NONE',
    'sexualContentOrNudity': 'NONE',
    'violenceCartoonOrFantasy': 'NONE',
    'violenceRealistic': 'NONE',
    'violenceRealisticProlongedGraphicOrSadistic': 'NONE',
    # はい / いいえ で答える項目
    'advertising': False,          # 広告は一切入れていない
    'healthOrWellnessTopics': False,
    'ageAssurance': False,
    'gambling': False,
    'lootBox': False,
    'messagingAndChat': False,     # 利用者どうしのやり取りは無い
    'parentalControls': True,      # 設定の手前に保護者確認がある
    'socialMedia': False,
    'unrestrictedWebAccess': False,  # アプリ内ブラウザは無い
    'userGeneratedContent': False,   # 作ったカードは端末内のみで共有されない
}


def setup_price(client: AscClient, app_id: str, dry_run: bool) -> None:
    """アプリ本体の価格を「無料・基準地域は日本」に設定します。

    基準地域が日本以外のままだと、その国の通貨が基準として扱われます。
    「設定済みかどうか」だけでなく、基準地域まで確認します。
    """
    current_base = None
    try:
        payload = client.request(
            'GET',
            f'/v1/apps/{app_id}/appPriceSchedule',
            params={'include': 'baseTerritory'},
        )
        for item in payload.get('included', []):
            if item.get('type') == 'territories':
                current_base = item.get('id')
    except AscError:
        pass

    log(f'  現在の基準地域: {current_base}')
    if current_base == BASE_TERRITORY:
        log('  設定済みです。')
        return

    points = client.get_all(
        f'/v1/apps/{app_id}/appPricePoints',
        {'filter[territory]': BASE_TERRITORY, 'limit': 200},
    )
    target = next(
        (p for p in points if p.get('attributes', {}).get('customerPrice') == PRICE_CUSTOMER),
        None,
    )
    if target is None:
        available = sorted({p.get('attributes', {}).get('customerPrice') for p in points})
        raise AscError(f'無料の価格ポイントが見つかりません。候補: {list(available)[:10]}')

    log(f'  基準地域を {BASE_TERRITORY}、価格を「無料」に設定します。')
    if dry_run:
        return

    client.request(
        'POST',
        '/v1/appPriceSchedules',
        body={
            'data': {
                'type': 'appPriceSchedules',
                'relationships': {
                    'app': {'data': {'type': 'apps', 'id': app_id}},
                    'baseTerritory': {
                        'data': {'type': 'territories', 'id': BASE_TERRITORY}
                    },
                    'manualPrices': {
                        'data': [{'type': 'appPrices', 'id': '${price1}'}]
                    },
                },
            },
            'included': [
                {
                    'id': '${price1}',
                    'type': 'appPrices',
                    'attributes': {'startDate': None, 'endDate': None},
                    'relationships': {
                        'appPricePoint': {
                            'data': {'type': 'appPricePoints', 'id': target['id']}
                        }
                    },
                }
            ],
        },
    )
    log('  設定しました。')


def editable_app_info(client: AscClient, app_id: str) -> dict[str, Any]:
    infos = client.get_all(f'/v1/apps/{app_id}/appInfos')
    editable = [
        i for i in infos
        if i.get('attributes', {}).get('appStoreState')
        not in {'READY_FOR_SALE', 'REPLACED_WITH_NEW_INFO'}
    ] or infos
    if not editable:
        raise AscError('App情報を取得できませんでした。')
    return editable[0]


def setup_categories(client: AscClient, app_info: dict[str, Any], dry_run: bool) -> None:
    # 一覧レスポンスにはリレーションの中身が含まれないため、個別に取得し直す
    detail = client.request(
        'GET',
        f"/v1/appInfos/{app_info['id']}",
        params={'include': 'primaryCategory,secondaryCategory'},
    )
    app_info = detail.get('data', app_info)
    rels = app_info.get('relationships', {})
    current_primary = (rels.get('primaryCategory', {}).get('data') or {}).get('id')
    current_secondary = (rels.get('secondaryCategory', {}).get('data') or {}).get('id')
    log(f'  現在のカテゴリ: プライマリ={current_primary} セカンダリ={current_secondary}')

    if current_primary == PRIMARY_CATEGORY and current_secondary == SECONDARY_CATEGORY:
        log('  設定済みです。')
        return

    log(f'  {PRIMARY_CATEGORY} / {SECONDARY_CATEGORY} を設定します。')
    if dry_run:
        return

    client.request(
        'PATCH',
        f"/v1/appInfos/{app_info['id']}",
        body={
            'data': {
                'type': 'appInfos',
                'id': app_info['id'],
                'relationships': {
                    'primaryCategory': {
                        'data': {'type': 'appCategories', 'id': PRIMARY_CATEGORY}
                    },
                    'secondaryCategory': {
                        'data': {'type': 'appCategories', 'id': SECONDARY_CATEGORY}
                    },
                },
            }
        },
    )
    log('  設定しました。')


def setup_content_rights(client: AscClient, app_id: str, dry_run: bool) -> None:
    app = client.request('GET', f'/v1/apps/{app_id}')
    current = app.get('data', {}).get('attributes', {}).get('contentRightsDeclaration')
    log(f'  現在のコンテンツ配信権: {current}')

    if current == CONTENT_RIGHTS:
        log('  設定済みです。')
        return

    log(f'  {CONTENT_RIGHTS} を設定します。')
    if dry_run:
        return

    client.request(
        'PATCH',
        f'/v1/apps/{app_id}',
        body={
            'data': {
                'type': 'apps',
                'id': app_id,
                'attributes': {'contentRightsDeclaration': CONTENT_RIGHTS},
            }
        },
    )
    log('  設定しました。')


def setup_age_rating(client: AscClient, app_info: dict[str, Any], dry_run: bool) -> None:
    try:
        payload = client.request(
            'GET', f"/v1/appInfos/{app_info['id']}/ageRatingDeclaration"
        )
    except AscError as exc:
        log(f'  年齢制限の情報を取得できませんでした: {exc}')
        return

    declaration = payload.get('data')
    if not declaration:
        log('  年齢制限の申告が見つかりませんでした。')
        return

    current = declaration.get('attributes', {})
    if dry_run:
        log('  現在の申告内容:')
        for key in sorted(current):
            log(f'    {key} = {current[key]!r}')

    unset = [k for k, v in AGE_RATING.items() if current.get(k) != v]
    if not unset:
        log('  設定済みです。')
        return

    log(f'  {len(unset)}項目を設定します（すべて「なし」→ 4+）。')
    if dry_run:
        return

    client.request(
        'PATCH',
        f"/v1/ageRatingDeclarations/{declaration['id']}",
        body={
            'data': {
                'type': 'ageRatingDeclarations',
                'id': declaration['id'],
                'attributes': AGE_RATING,
            }
        },
    )
    log('  設定しました。')


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--dry-run', action='store_true', help='変更せず現状だけ表示します。')
    args = parser.parse_args()

    try:
        client = AscClient.from_environment()
        app = find_app(client)
        app_id = app['id']
        log(f"アプリ: {app['attributes'].get('name')} / id={app_id}")

        app_info = editable_app_info(client, app_id)

        log('\n[1] 価格')
        setup_price(client, app_id, args.dry_run)

        log('\n[2] カテゴリ')
        setup_categories(client, app_info, args.dry_run)

        log('\n[3] コンテンツ配信権')
        setup_content_rights(client, app_id, args.dry_run)

        log('\n[4] 年齢制限')
        setup_age_rating(client, app_info, args.dry_run)

        log('\n完了しました。')
        log('※「アプリのプライバシー（データ収集の申告）」はAPIが無いため、')
        log('  App Store Connect の画面で入力してください。')
        return 0

    except AscError as exc:
        log(f'\nエラー: {exc}')
        return 1


if __name__ == '__main__':
    sys.exit(main())
