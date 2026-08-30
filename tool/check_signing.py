#!/usr/bin/env python3
"""iOSの署名まわり（App ID・証明書・プロビジョニングプロファイル）を確認する。

読み取りのみで、Apple Developer Portal の状態は変更しません。

使い方:
    python tool/check_signing.py
"""

from __future__ import annotations

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from asc_client import AscClient, AscError, BUNDLE_ID, log  # noqa: E402


def main() -> int:
    try:
        client = AscClient.from_environment()

        log('=== Bundle ID（App ID） ===')
        bundle_ids = client.get_all('/v1/bundleIds', {'limit': 200})
        target = None
        for item in bundle_ids:
            attrs = item.get('attributes', {})
            mark = ''
            if attrs.get('identifier') == BUNDLE_ID:
                target = item
                mark = '  <-- こころトーク'
            log(f"  {attrs.get('identifier')}  ({attrs.get('name')}){mark}")

        if target is None:
            log(f'\n  ※ {BUNDLE_ID} が Developer Portal に未登録です。')

        log('\n=== 配布用の証明書 ===')
        certificates = client.get_all('/v1/certificates', {'limit': 200})
        distribution = []
        for cert in certificates:
            attrs = cert.get('attributes', {})
            cert_type = attrs.get('certificateType')
            log(
                f"  {cert_type}  {attrs.get('name')}  "
                f"(期限: {attrs.get('expirationDate')})  id={cert['id']}"
            )
            if cert_type in {'DISTRIBUTION', 'IOS_DISTRIBUTION'}:
                distribution.append(cert)

        if not distribution:
            log('\n  ※ 配布用の証明書が見つかりません。')

        log('\n=== プロビジョニングプロファイル ===')
        profiles = client.get_all('/v1/profiles', {'limit': 200})
        for profile in profiles:
            attrs = profile.get('attributes', {})
            try:
                related = client.request('GET', f"/v1/profiles/{profile['id']}/bundleId")
                identifier = related.get('data', {}).get('attributes', {}).get('identifier')
            except AscError:
                identifier = '(取得できず)'
            mark = '  <-- こころトーク用' if identifier == BUNDLE_ID else ''
            log(
                f"  {attrs.get('name')}  [{attrs.get('profileType')}] "
                f"{identifier}  state={attrs.get('profileState')}{mark}"
            )

        log('')
        log('--- まとめ ---')
        log(f'  {BUNDLE_ID} の App ID: {"あり" if target else "なし"}')
        log(f'  配布用証明書: {len(distribution)}件')
        matching = [
            p for p in profiles
            if p.get('attributes', {}).get('profileType') == 'IOS_APP_STORE'
        ]
        log(f'  App Store 用プロファイル（全アプリ分）: {len(matching)}件')
        return 0

    except AscError as exc:
        log(f'エラー: {exc}')
        return 1


if __name__ == '__main__':
    sys.exit(main())
