#!/usr/bin/env python3
"""App Store Connect に買い切り（非消費型）のアプリ内課金商品を作成する。

登録済みの App Store Connect API キーを使って、以下を冪等に実行します。

1. Bundle ID からアプリを特定
2. 商品（非消費型）を作成（既にあればスキップ）
3. 日本語のローカライズ（表示名・説明）を作成／更新
4. 価格を設定（指定した日本円の価格ポイントを探して価格スケジュールを作成）
5. 審査用スクリーンショットをアップロード

前提:
    pip install pyjwt cryptography requests

環境変数は tool/asc_client.py を参照してください。

使い方:
    python tool/create_iap.py --dry-run    # 変更せず、現状の確認だけ
    python tool/create_iap.py              # 実際に作成する
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path
from typing import Any

sys.path.insert(0, str(Path(__file__).resolve().parent))

from asc_client import (  # noqa: E402
    AscClient,
    AscError,
    BUNDLE_ID,
    find_app,
    log,
    repo_root,
)

# --- こころトークの買い切り商品の定義 -------------------------------------
PRODUCT_ID = 'com.hikuzawa.kokorotalk.premium'
# ASC 内部の管理名（ユーザーには表示されない）
REFERENCE_NAME = 'Kokoro Premium'
# ストアでユーザーに表示される名前と説明
DISPLAY_LOCALE = 'ja'
# App Store Connect の上限: 表示名30文字 / 説明55文字
DISPLAY_NAME_MAX = 30
DISPLAY_DESCRIPTION_MAX = 55
DISPLAY_NAME = 'ココロプレミアム'
DISPLAY_DESCRIPTION = 'カードが無制限に。分析レポートと表示切替も使えます。買い切りです。'
REVIEW_NOTE = (
    'この商品は「設定」タブから購入できます。'
    '設定タブは保護者確認の後ろにあり、画面に漢数字で表示される2つの数の和を'
    '入力すると進めます（例: 「三 ＋ 七」なら 10）。'
    '購入画面は「ココロプレミアム (買い切り)」の項目をタップすると開きます。'
)
BASE_TERRITORY = 'JPN'
PRICE_JPY = '600'

# 審査用スクリーンショット（購入画面のキャプチャ）
REVIEW_SCREENSHOT = repo_root() / 'store_assets' / 'iap_review' / 'premium_dialog.png'


def _validate_definitions() -> None:
    """ストア側の文字数制限を、APIを呼ぶ前に確認します。"""
    if len(DISPLAY_NAME) > DISPLAY_NAME_MAX:
        raise AscError(
            f'表示名が長すぎます（{len(DISPLAY_NAME)}文字 / 上限{DISPLAY_NAME_MAX}文字）: {DISPLAY_NAME}'
        )
    if len(DISPLAY_DESCRIPTION) > DISPLAY_DESCRIPTION_MAX:
        raise AscError(
            f'説明が長すぎます（{len(DISPLAY_DESCRIPTION)}文字 / '
            f'上限{DISPLAY_DESCRIPTION_MAX}文字）: {DISPLAY_DESCRIPTION}'
        )


def find_iap(client: AscClient, app_id: str) -> dict[str, Any] | None:
    items = client.get_all(
        f'/v1/apps/{app_id}/inAppPurchasesV2',
        {'filter[productId]': PRODUCT_ID, 'limit': 200},
    )
    for item in items:
        if item.get('attributes', {}).get('productId') == PRODUCT_ID:
            return item
    return None


def create_iap(client: AscClient, app_id: str) -> dict[str, Any]:
    payload = client.request(
        'POST',
        '/v2/inAppPurchases',
        body={
            'data': {
                'type': 'inAppPurchases',
                'attributes': {
                    'name': REFERENCE_NAME,
                    'productId': PRODUCT_ID,
                    'inAppPurchaseType': 'NON_CONSUMABLE',
                    'reviewNote': REVIEW_NOTE,
                    'familySharable': False,
                },
                'relationships': {
                    'app': {'data': {'type': 'apps', 'id': app_id}},
                },
            }
        },
    )
    return payload['data']


def ensure_localization(client: AscClient, iap_id: str) -> None:
    existing = client.get_all(f'/v2/inAppPurchases/{iap_id}/inAppPurchaseLocalizations')
    for item in existing:
        if item.get('attributes', {}).get('locale') == DISPLAY_LOCALE:
            client.request(
                'PATCH',
                f"/v1/inAppPurchaseLocalizations/{item['id']}",
                body={
                    'data': {
                        'type': 'inAppPurchaseLocalizations',
                        'id': item['id'],
                        'attributes': {
                            'name': DISPLAY_NAME,
                            'description': DISPLAY_DESCRIPTION,
                        },
                    }
                },
            )
            log(f'  ローカライズ({DISPLAY_LOCALE}) を更新しました。')
            return

    client.request(
        'POST',
        '/v1/inAppPurchaseLocalizations',
        body={
            'data': {
                'type': 'inAppPurchaseLocalizations',
                'attributes': {
                    'locale': DISPLAY_LOCALE,
                    'name': DISPLAY_NAME,
                    'description': DISPLAY_DESCRIPTION,
                },
                'relationships': {
                    'inAppPurchaseV2': {'data': {'type': 'inAppPurchases', 'id': iap_id}},
                },
            }
        },
    )
    log(f'  ローカライズ({DISPLAY_LOCALE}) を作成しました。')


def find_price_point(client: AscClient, iap_id: str) -> dict[str, Any]:
    points = client.get_all(
        f'/v2/inAppPurchases/{iap_id}/pricePoints',
        {'filter[territory]': BASE_TERRITORY, 'limit': 200},
    )
    if not points:
        raise AscError('価格ポイントを取得できませんでした。')

    for point in points:
        if point.get('attributes', {}).get('customerPrice') == PRICE_JPY:
            return point

    available = sorted(
        {p.get('attributes', {}).get('customerPrice') for p in points if p.get('attributes')},
        key=lambda v: float(v) if v else 0.0,
    )
    raise AscError(
        f'{PRICE_JPY}円 の価格ポイントが見つかりませんでした。\n'
        f'選択可能な価格: {", ".join(str(v) for v in available[:40])} ...'
    )


def review_screenshot_state(client: AscClient, iap_id: str) -> str | None:
    """審査用スクリーンショットの配信状態を返します（未登録なら None）。"""
    try:
        payload = client.request('GET', f'/v2/inAppPurchases/{iap_id}/appStoreReviewScreenshot')
    except AscError:
        return None
    data = payload.get('data')
    if not data:
        return None
    return data.get('attributes', {}).get('assetDeliveryState', {}).get('state')


def has_review_screenshot(client: AscClient, iap_id: str) -> bool:
    # アップロードが途中で終わっているものは未設定として扱う
    state = review_screenshot_state(client, iap_id)
    return state is not None and state != 'AWAITING_UPLOAD'


def upload_review_screenshot(client: AscClient, iap_id: str) -> None:
    """審査用スクリーンショットを予約・アップロード・確定の3段階で登録します。"""
    if not REVIEW_SCREENSHOT.is_file():
        log(f'  審査用スクリーンショットが見つかりません: {REVIEW_SCREENSHOT}')
        return

    content = REVIEW_SCREENSHOT.read_bytes()

    # 1. アップロード枠を予約する
    reservation = client.request(
        'POST',
        '/v1/inAppPurchaseAppStoreReviewScreenshots',
        body={
            'data': {
                'type': 'inAppPurchaseAppStoreReviewScreenshots',
                'attributes': {
                    'fileName': REVIEW_SCREENSHOT.name,
                    'fileSize': len(content),
                },
                'relationships': {
                    'inAppPurchaseV2': {'data': {'type': 'inAppPurchases', 'id': iap_id}},
                },
            }
        },
    )['data']

    screenshot_id = reservation['id']

    # 2. 指定されたURLへ実データを送る
    client.upload_asset(reservation, content)

    # 3. チェックサムを添えて確定する
    client.request(
        'PATCH',
        f'/v1/inAppPurchaseAppStoreReviewScreenshots/{screenshot_id}',
        body={
            'data': {
                'type': 'inAppPurchaseAppStoreReviewScreenshots',
                'id': screenshot_id,
                'attributes': {
                    'uploaded': True,
                    'sourceFileChecksum': client.checksum(content),
                },
            }
        },
    )


def describe_price_schedule(client: AscClient, iap_id: str) -> None:
    """設定されている価格を地域つきで表示します（通貨表記の切り分け用）。"""
    try:
        payload = client.request(
            'GET',
            f'/v2/inAppPurchases/{iap_id}/iapPriceSchedule',
            params={'include': 'baseTerritory,manualPrices'},
        )
    except AscError as exc:
        log(f'  価格スケジュールを取得できませんでした: {exc}')
        return

    included = payload.get('included', [])
    for item in included:
        if item.get('type') == 'territories':
            log(f"  基準地域: {item.get('id')}")

    schedule_id = (payload.get('data') or {}).get('id')
    if not schedule_id:
        return

    try:
        prices = client.get_all(
            f'/v1/inAppPurchasePriceSchedules/{schedule_id}/manualPrices',
            {'include': 'inAppPurchasePricePoint,territory', 'limit': 200},
        )
        log(f'  手動設定された価格: {len(prices)}件')
    except AscError as exc:
        log(f'  価格の明細を取得できませんでした: {exc}')


def app_territories(client: AscClient, app_id: str) -> list[str]:
    """アプリ本体が販売されている地域のコード一覧を返します。"""
    try:
        payload = client.request(
            'GET',
            f'/v2/apps/{app_id}/appAvailability',
            params={'include': 'territoryAvailabilities', 'limit[territoryAvailabilities]': 200},
        )
    except AscError as exc:
        log(f'  アプリの販売地域を取得できませんでした: {exc}')
        return []

    codes: list[str] = []
    for item in payload.get('included', []):
        if item.get('type') != 'territoryAvailabilities':
            continue
        if not item.get('attributes', {}).get('available', True):
            continue
        territory = (item.get('relationships', {}).get('territory', {}).get('data') or {})
        if territory.get('id'):
            codes.append(territory['id'])
    return codes


def get_availability(client: AscClient, iap_id: str) -> dict[str, Any] | None:
    try:
        payload = client.request(
            'GET', f'/v2/inAppPurchases/{iap_id}/inAppPurchaseAvailability'
        )
    except AscError:
        return None
    return payload.get('data')


def describe_availability(client: AscClient, iap_id: str) -> None:
    """商品が販売可能な地域を確認します（日本が含まれているか）。"""
    data = get_availability(client, iap_id)
    if not data:
        log('  販売地域が未設定です。')
        return

    attrs = data.get('attributes', {})
    log(f"  新しい地域でも販売する: {attrs.get('availableInNewTerritories')}")

    try:
        territories = client.get_all(
            f"/v1/inAppPurchaseAvailabilities/{data['id']}/availableTerritories",
            {'limit': 200},
        )
        codes = [t.get('id') for t in territories]
        log(f'  販売可能な地域: {len(codes)}件')
        log(f"  日本(JPN)を含む: {'はい' if 'JPN' in codes else 'いいえ'}")
    except AscError as exc:
        log(f'  地域一覧を取得できませんでした: {exc}')


def ensure_availability(client: AscClient, app_id: str, iap_id: str) -> None:
    """商品の販売地域を設定します（アプリ本体と同じ地域に合わせます）。

    ここが未設定だと、ストアで商品を正しく取得できず、
    商品の状態も MISSING_METADATA のままになります。
    """
    if get_availability(client, iap_id) is not None:
        log('  販売地域は設定済みです。')
        return

    codes = app_territories(client, app_id)
    if not codes:
        log('  アプリの販売地域が取得できなかったため、日本(JPN)のみを設定します。')
        codes = [BASE_TERRITORY]

    log(f'  販売地域を{len(codes)}件設定します（日本を含む: '
        f"{'はい' if BASE_TERRITORY in codes else 'いいえ'}）。")

    client.request(
        'POST',
        '/v1/inAppPurchaseAvailabilities',
        body={
            'data': {
                'type': 'inAppPurchaseAvailabilities',
                'attributes': {'availableInNewTerritories': True},
                'relationships': {
                    'inAppPurchase': {
                        'data': {'type': 'inAppPurchases', 'id': iap_id}
                    },
                    'availableTerritories': {
                        'data': [
                            {'type': 'territories', 'id': code} for code in codes
                        ]
                    },
                },
            }
        },
    )
    log('  設定しました。')


def has_price_schedule(client: AscClient, iap_id: str) -> bool:
    try:
        payload = client.request('GET', f'/v2/inAppPurchases/{iap_id}/iapPriceSchedule')
    except AscError:
        return False
    return bool(payload.get('data'))


def create_price_schedule(client: AscClient, iap_id: str, price_point_id: str) -> None:
    client.request(
        'POST',
        '/v1/inAppPurchasePriceSchedules',
        body={
            'data': {
                'type': 'inAppPurchasePriceSchedules',
                'relationships': {
                    'inAppPurchase': {'data': {'type': 'inAppPurchases', 'id': iap_id}},
                    'baseTerritory': {'data': {'type': 'territories', 'id': BASE_TERRITORY}},
                    'manualPrices': {'data': [{'type': 'inAppPurchasePrices', 'id': '${price1}'}]},
                },
            },
            'included': [
                {
                    'id': '${price1}',
                    'type': 'inAppPurchasePrices',
                    'attributes': {'startDate': None, 'endDate': None},
                    'relationships': {
                        'inAppPurchasePricePoint': {
                            'data': {
                                'type': 'inAppPurchasePricePoints',
                                'id': price_point_id,
                            }
                        }
                    },
                }
            ],
        },
    )


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        '--dry-run',
        action='store_true',
        help='作成は行わず、現在の登録状況だけを表示します。',
    )
    args = parser.parse_args()

    try:
        client = AscClient.from_environment()
        _validate_definitions()
        app = find_app(client)
        app_id = app['id']
        log(f"アプリ: {app['attributes'].get('name')} ({BUNDLE_ID}) / id={app_id}")

        iap = find_iap(client, app_id)

        if iap:
            state = iap.get('attributes', {}).get('state')
            log(f'商品 {PRODUCT_ID} は既に存在します（state={state}）。')
        else:
            log(f'商品 {PRODUCT_ID} は未登録です。')
            if args.dry_run:
                log('[dry-run] 作成をスキップしました。')
                return 0
            iap = create_iap(client, app_id)
            log(f"  商品を作成しました（id={iap['id']}）。")

        iap_id = iap['id']

        if args.dry_run:
            priced = has_price_schedule(client, iap_id)
            shot = has_review_screenshot(client, iap_id)
            log(f'[dry-run] 価格設定: {"あり" if priced else "なし"}')
            if priced:
                describe_price_schedule(client, iap_id)
            log('[dry-run] 販売地域')
            describe_availability(client, iap_id)
            log(f'[dry-run] 審査用スクリーンショット: {"あり" if shot else "なし"}'
                f' (state={review_screenshot_state(client, iap_id)})')

            # state が MISSING_METADATA のままのとき、何が足りないかを切り分ける
            log(f'[dry-run] アプリの主要言語: {app["attributes"].get("primaryLocale")}')
            locales = [
                loc.get('attributes', {}).get('locale')
                for loc in client.get_all(
                    f'/v2/inAppPurchases/{iap_id}/inAppPurchaseLocalizations'
                )
            ]
            log(f'[dry-run] 商品のローカライズ: {locales}')
            attrs = iap.get('attributes', {})
            for key in ('name', 'productId', 'inAppPurchaseType', 'familySharable', 'reviewNote'):
                log(f'[dry-run]   {key}: {attrs.get(key)!r}')
            return 0

        ensure_localization(client, iap_id)

        if has_price_schedule(client, iap_id):
            log('  価格は設定済みのため変更しませんでした。')
        else:
            point = find_price_point(client, iap_id)
            create_price_schedule(client, iap_id, point['id'])
            log(f'  価格を {PRICE_JPY}円 に設定しました。')

        log('  販売地域を確認します。')
        ensure_availability(client, app_id, iap_id)

        if has_review_screenshot(client, iap_id):
            log('  審査用スクリーンショットは設定済みのため変更しませんでした。')
        else:
            upload_review_screenshot(client, iap_id)
            log(f'  審査用スクリーンショットをアップロードしました（{REVIEW_SCREENSHOT.name}）。')

        log('')
        log('完了しました。あとはアプリのバージョン提出時に、')
        log('この商品を一緒に審査へ出してください。')
        return 0

    except AscError as exc:
        log('')
        log(f'エラー: {exc}')
        return 1


if __name__ == '__main__':
    sys.exit(main())
