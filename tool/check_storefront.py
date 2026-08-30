#!/usr/bin/env python3
"""アプリと課金商品の販売地域・価格を確認する（読み取りのみ）。

TestFlight で価格が日本円にならないときの切り分け用です。

使い方:
    python tool/check_storefront.py
"""

from __future__ import annotations

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from asc_client import AscClient, AscError, find_app, log  # noqa: E402

PRODUCT_ID = 'com.hikuzawa.kokorotalk.premium'


def try_get(client: AscClient, path: str, params: dict | None = None) -> dict | None:
    try:
        return client.request('GET', path, params=params)
    except AscError as exc:
        log(f'  {path} -> {str(exc).splitlines()[0]}')
        return None


def main() -> int:
    try:
        client = AscClient.from_environment()
        app = find_app(client)
        app_id = app['id']
        log(f"アプリ: {app['attributes'].get('name')} / id={app_id}\n")

        log('=== アプリ本体の販売地域 ===')
        for path in (
            f'/v1/apps/{app_id}/appAvailabilityV2',
            f'/v2/apps/{app_id}/appAvailability',
            f'/v1/apps/{app_id}/availableTerritories',
        ):
            payload = try_get(client, path, {'limit': 200})
            if not payload:
                continue
            data = payload.get('data')
            if isinstance(data, list):
                codes = [d.get('id') for d in data]
                log(f'  {path}: {len(codes)}件  日本を含む: '
                    f"{'はい' if 'JPN' in codes else 'いいえ'}")
            elif isinstance(data, dict):
                log(f"  {path}: id={data.get('id')} attrs={data.get('attributes')}")
                terr = try_get(
                    client,
                    f"/v1/appAvailabilities/{data['id']}/territoryAvailabilities",
                    {'limit': 200},
                )
                if terr:
                    entries = terr.get('data', [])
                    available = [
                        e for e in entries
                        if e.get('attributes', {}).get('available')
                    ]
                    log(f'    販売中の地域: {len(available)} / {len(entries)}件')
            break

        log('\n=== アプリ本体の価格 ===')
        payload = try_get(
            client,
            f'/v1/apps/{app_id}/appPriceSchedule',
            {'include': 'baseTerritory'},
        )
        if payload:
            for item in payload.get('included', []):
                if item.get('type') == 'territories':
                    log(f"  基準地域: {item.get('id')}")

        log('\n=== 課金商品 ===')
        iaps = client.get_all(
            f'/v1/apps/{app_id}/inAppPurchasesV2',
            {'filter[productId]': PRODUCT_ID, 'limit': 10},
        )
        if not iaps:
            log('  商品が見つかりません。')
            return 0

        iap = iaps[0]
        log(f"  状態: {iap.get('attributes', {}).get('state')}")

        avail = try_get(client, f"/v2/inAppPurchases/{iap['id']}/inAppPurchaseAvailability")
        if avail and avail.get('data'):
            aid = avail['data']['id']
            attrs = avail['data'].get('attributes', {})
            log(f"  新しい地域でも販売: {attrs.get('availableInNewTerritories')}")
            terr = client.get_all(
                f'/v1/inAppPurchaseAvailabilities/{aid}/availableTerritories',
                {'limit': 200},
            )
            codes = [t.get('id') for t in terr]
            log(f"  販売地域: {len(codes)}件  日本を含む: {'はい' if 'JPN' in codes else 'いいえ'}")

        log('\n=== 課金商品の価格（地域別） ===')
        sched = try_get(client, f"/v2/inAppPurchases/{iap['id']}/iapPriceSchedule")
        if sched and sched.get('data'):
            sid = sched['data']['id']
            prices = client.get_all(
                f'/v1/inAppPurchasePriceSchedules/{sid}/manualPrices',
                {'include': 'inAppPurchasePricePoint', 'limit': 200},
            )
            log(f'  手動価格: {len(prices)}件')
            # 価格ポイントから地域と金額を引く
            for price in prices[:5]:
                rel = (price.get('relationships', {})
                       .get('inAppPurchasePricePoint', {}).get('data') or {})
                if not rel.get('id'):
                    continue
                point = try_get(client, f"/v1/inAppPurchasePricePoints/{rel['id']}")
                if point and point.get('data'):
                    a = point['data'].get('attributes', {})
                    log(f"    顧客価格={a.get('customerPrice')} 収益={a.get('proceeds')}")

        return 0

    except AscError as exc:
        log(f'エラー: {exc}')
        return 1


if __name__ == '__main__':
    sys.exit(main())
