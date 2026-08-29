#!/usr/bin/env python3
"""App Store Connect に買い切り（非消費型）のアプリ内課金商品を作成する。

登録済みの App Store Connect API キーを使って、以下を冪等に実行します。

1. Bundle ID からアプリを特定
2. 商品（非消費型）を作成（既にあればスキップ）
3. 日本語のローカライズ（表示名・説明）を作成／更新
4. 価格を設定（指定した日本円の価格ポイントを探して価格スケジュールを作成）

前提:
    pip install pyjwt cryptography requests

環境変数（GitHub Secrets と同じ名前）:
    APP_STORE_CONNECT_API_KEY_ID       … キーID (例: ABC123DEFG)
    APP_STORE_CONNECT_API_KEY_ISSUER   … Issuer ID (UUID)
    APP_STORE_CONNECT_API_KEY_CONTENT  … .p8 の中身（PEM本文）

使い方:
    python tool/create_iap.py --dry-run    # 変更せず、現状の確認だけ
    python tool/create_iap.py              # 実際に作成する

審査用スクリーンショット:
    `store_assets/iap_review/premium_dialog.png` を自動でアップロードします。
    既にアップロード済みの場合はスキップします。
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import sys
import time
from pathlib import Path
from typing import Any

try:
    import jwt  # PyJWT
    import requests
except ImportError as exc:  # pragma: no cover - 実行環境の準備漏れ
    sys.exit(
        f'必要なパッケージが不足しています: {exc}\n'
        '  pip install pyjwt cryptography requests'
    )

API_BASE = 'https://api.appstoreconnect.apple.com'

# --- こころトークの買い切り商品の定義 -------------------------------------
BUNDLE_ID = 'com.hikuzawa.kokorotalk'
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
REVIEW_SCREENSHOT = (
    Path(__file__).resolve().parent.parent / 'store_assets' / 'iap_review' / 'premium_dialog.png'
)


class AscError(RuntimeError):
    pass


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


class AscClient:
    """App Store Connect API の薄いクライアント。"""

    def __init__(self, key_id: str, issuer_id: str, private_key: str) -> None:
        self._key_id = key_id
        self._issuer_id = issuer_id
        self._private_key = private_key
        self._token: str | None = None
        self._token_expires_at = 0.0

    def _get_token(self) -> str:
        # トークンは最長20分。余裕をみて15分で作り直す。
        now = time.time()
        if self._token and now < self._token_expires_at - 60:
            return self._token

        expires_at = now + 15 * 60
        self._token = jwt.encode(
            {
                'iss': self._issuer_id,
                'iat': int(now),
                'exp': int(expires_at),
                'aud': 'appstoreconnect-v1',
            },
            self._private_key,
            algorithm='ES256',
            headers={'kid': self._key_id, 'typ': 'JWT'},
        )
        self._token_expires_at = expires_at
        return self._token

    def request(
        self,
        method: str,
        path: str,
        *,
        params: dict[str, Any] | None = None,
        body: dict[str, Any] | None = None,
    ) -> dict[str, Any]:
        url = path if path.startswith('http') else f'{API_BASE}{path}'
        response = requests.request(
            method,
            url,
            headers={
                'Authorization': f'Bearer {self._get_token()}',
                'Content-Type': 'application/json',
            },
            params=params,
            data=json.dumps(body) if body is not None else None,
            timeout=60,
        )

        if response.status_code == 204 or not response.content:
            return {}

        try:
            payload = response.json()
        except ValueError:
            raise AscError(f'{method} {path} -> {response.status_code}\n{response.text}')

        if response.status_code >= 400:
            details = '\n'.join(
                f"  - {e.get('title')}: {e.get('detail')}"
                for e in payload.get('errors', [])
            )
            raise AscError(f'{method} {path} -> {response.status_code}\n{details or payload}')

        return payload

    def get_all(self, path: str, params: dict[str, Any] | None = None) -> list[dict[str, Any]]:
        """ページングを辿って全件取得する。"""
        items: list[dict[str, Any]] = []
        payload = self.request('GET', path, params=params)
        while True:
            items.extend(payload.get('data', []))
            next_url = payload.get('links', {}).get('next')
            if not next_url:
                return items
            payload = self.request('GET', next_url)


def log(message: str) -> None:
    print(message, flush=True)


def find_app(client: AscClient) -> dict[str, Any]:
    apps = client.get_all('/v1/apps', {'filter[bundleId]': BUNDLE_ID, 'limit': 200})
    # filter[bundleId] は前方一致で返ることがあるため、完全一致で絞り込む
    for app in apps:
        if app.get('attributes', {}).get('bundleId') == BUNDLE_ID:
            return app
    raise AscError(
        f'App Store Connect に Bundle ID「{BUNDLE_ID}」のアプリが見つかりませんでした。\n'
        '先にアプリ枠を作成してください'
        '（GitHub Actions の "Initialize App on App Store Connect" ワークフローが使えます）。'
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


def has_review_screenshot(client: AscClient, iap_id: str) -> bool:
    try:
        payload = client.request('GET', f'/v2/inAppPurchases/{iap_id}/appStoreReviewScreenshot')
    except AscError:
        return False
    data = payload.get('data')
    if not data:
        return False
    # アップロードが途中で終わっているものは未設定として扱う
    return data.get('attributes', {}).get('assetDeliveryState', {}).get('state') != 'AWAITING_UPLOAD'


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
    operations = reservation.get('attributes', {}).get('uploadOperations') or []
    if not operations:
        raise AscError('アップロード先の情報を取得できませんでした。')

    # 2. 指定されたURLへ実データを送る（この通信には認証ヘッダを付けない）
    for operation in operations:
        offset = operation.get('offset', 0)
        length = operation.get('length', len(content))
        headers = {h['name']: h['value'] for h in operation.get('requestHeaders', [])}
        response = requests.request(
            operation.get('method', 'PUT'),
            operation['url'],
            headers=headers,
            data=content[offset:offset + length],
            timeout=300,
        )
        if response.status_code >= 400:
            raise AscError(
                f'スクリーンショットのアップロードに失敗しました: {response.status_code}\n{response.text}'
            )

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
                    'sourceFileChecksum': hashlib.md5(content).hexdigest(),
                },
            }
        },
    )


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

    key_id = os.environ.get('APP_STORE_CONNECT_API_KEY_ID', '').strip()
    issuer_id = os.environ.get('APP_STORE_CONNECT_API_KEY_ISSUER', '').strip()
    private_key = os.environ.get('APP_STORE_CONNECT_API_KEY_CONTENT', '').strip()

    missing = [
        name
        for name, value in [
            ('APP_STORE_CONNECT_API_KEY_ID', key_id),
            ('APP_STORE_CONNECT_API_KEY_ISSUER', issuer_id),
            ('APP_STORE_CONNECT_API_KEY_CONTENT', private_key),
        ]
        if not value
    ]
    if missing:
        log('環境変数が設定されていません: ' + ', '.join(missing))
        return 2

    # GitHub Secrets に1行で格納されている場合に備えて改行を復元する
    if '\\n' in private_key:
        private_key = private_key.replace('\\n', '\n')
    if 'BEGIN' not in private_key:
        log('APP_STORE_CONNECT_API_KEY_CONTENT が .p8 のPEM形式ではありません。')
        return 2

    client = AscClient(key_id, issuer_id, private_key)

    try:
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
            log(f'[dry-run] 審査用スクリーンショット: {"あり" if shot else "なし"}')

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
