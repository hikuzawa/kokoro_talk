#!/usr/bin/env python3
"""App Store 配布用のプロビジョニングプロファイルを作成する。

アプリを新規登録した直後はプロファイルが存在しないため、API経由で作ります。
配布用の証明書はすべて紐づけます（どの証明書で署名しても通るようにするため）。

作成したプロファイルの内容は Base64 のままファイルへ書き出します。
GitHub Secrets `IOS_PROVISION_BASE64` にそのまま登録できます。
標準出力には中身を表示しません。

使い方:
    python tool/create_profile.py                    # 作成（既にあれば取得のみ）
    python tool/create_profile.py --out profile.txt  # 内容を書き出す
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from asc_client import AscClient, AscError, BUNDLE_ID, log  # noqa: E402

PROFILE_NAME = 'kokoro-talk app store'
PROFILE_TYPE = 'IOS_APP_STORE'


def find_bundle(client: AscClient) -> dict:
    for item in client.get_all('/v1/bundleIds', {'limit': 200}):
        if item.get('attributes', {}).get('identifier') == BUNDLE_ID:
            return item
    raise AscError(
        f'Developer Portal に Bundle ID「{BUNDLE_ID}」が見つかりません。'
    )


def find_existing_profile(client: AscClient, bundle_ref_id: str) -> dict | None:
    profiles = client.get_all('/v1/profiles', {'limit': 200, 'include': 'bundleId'})
    for profile in profiles:
        attrs = profile.get('attributes', {})
        if attrs.get('profileType') != PROFILE_TYPE:
            continue
        rel = (profile.get('relationships', {}).get('bundleId', {}).get('data') or {})
        if rel.get('id') == bundle_ref_id:
            return profile
    return None


def distribution_certificates(client: AscClient) -> list[dict]:
    certs = [
        c for c in client.get_all('/v1/certificates', {'limit': 200})
        if c.get('attributes', {}).get('certificateType') in {'DISTRIBUTION', 'IOS_DISTRIBUTION'}
    ]
    certs.sort(key=lambda c: c.get('attributes', {}).get('expirationDate', ''), reverse=True)
    return certs


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--out', help='プロファイル内容(Base64)の書き出し先')
    args = parser.parse_args()

    try:
        client = AscClient.from_environment()

        bundle = find_bundle(client)
        log(f"Bundle ID: {BUNDLE_ID} (id={bundle['id']})")

        profile = find_existing_profile(client, bundle['id'])

        if profile is not None:
            attrs = profile['attributes']
            log(f"既にプロファイルがあります: {attrs.get('name')} (state={attrs.get('profileState')})")
            if attrs.get('profileState') != 'ACTIVE':
                log('  ※ 有効な状態ではありません。Developer Portal で確認してください。')
        else:
            certs = distribution_certificates(client)
            if not certs:
                raise AscError('配布用の証明書がありません。')

            log(f'配布用の証明書 {len(certs)}件をすべて紐づけます:')
            for cert in certs:
                a = cert['attributes']
                log(f"  {a.get('name')}  期限:{str(a.get('expirationDate'))[:10]}")

            profile = client.request(
                'POST',
                '/v1/profiles',
                body={
                    'data': {
                        'type': 'profiles',
                        'attributes': {
                            'name': PROFILE_NAME,
                            'profileType': PROFILE_TYPE,
                        },
                        'relationships': {
                            'bundleId': {
                                'data': {'type': 'bundleIds', 'id': bundle['id']}
                            },
                            # App Store 配布では、配布証明書をすべて紐づけておけば
                            # どの証明書で署名しても通る。
                            'certificates': {
                                'data': [
                                    {'type': 'certificates', 'id': c['id']} for c in certs
                                ]
                            },
                        },
                    }
                },
            )['data']
            attrs = profile['attributes']
            log(f"作成しました: {attrs.get('name')} / {attrs.get('profileState')}")

        # 内容は表示せず、指定があればファイルへ
        content = profile.get('attributes', {}).get('profileContent')
        if not content:
            detail = client.request('GET', f"/v1/profiles/{profile['id']}")
            content = detail.get('data', {}).get('attributes', {}).get('profileContent')

        if not content:
            raise AscError('プロファイルの内容を取得できませんでした。')

        log(f'プロファイル名: {profile["attributes"].get("name")}')
        log(f'内容のサイズ: {len(content)} 文字 (Base64)')

        if args.out:
            Path(args.out).write_text(content, encoding='utf-8')
            log(f'{args.out} へ書き出しました。')

        return 0

    except AscError as exc:
        log(f'エラー: {exc}')
        return 1


if __name__ == '__main__':
    sys.exit(main())
