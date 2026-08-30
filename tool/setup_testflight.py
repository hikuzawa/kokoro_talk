#!/usr/bin/env python3
"""TestFlight の内部テストグループを用意し、最新ビルドを割り当てる。

ビルドをアップロードしただけでは誰もインストールできません。
内部テストグループを作り、そこにビルドを割り当てるところまでを行います。

テスター（自分自身）の追加は招待メールの送信を伴うため、
このスクリプトでは行いません。App Store Connect の画面か、
`--add-tester メールアドレス` を明示的に指定したときだけ追加します。

使い方:
    python tool/setup_testflight.py --dry-run
    python tool/setup_testflight.py
    python tool/setup_testflight.py --add-tester you@example.com
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from asc_client import AscClient, AscError, find_app, log  # noqa: E402

GROUP_NAME = '内部テスト'


def latest_valid_build(client: AscClient, app_id: str) -> dict:
    builds = client.get_all(
        '/v1/builds',
        {'filter[app]': app_id, 'limit': 10, 'sort': '-uploadedDate'},
    )
    if not builds:
        raise AscError('ビルドがありません。先にアップロードしてください。')

    for build in builds:
        if build.get('attributes', {}).get('processingState') == 'VALID':
            return build

    state = builds[0].get('attributes', {}).get('processingState')
    raise AscError(f'利用可能なビルドがありません（最新の処理状態: {state}）。')


def ensure_group(client: AscClient, app_id: str, dry_run: bool) -> dict | None:
    groups = client.get_all(f'/v1/apps/{app_id}/betaGroups')
    for group in groups:
        if group.get('attributes', {}).get('name') == GROUP_NAME:
            log(f'  グループ「{GROUP_NAME}」は既に存在します。')
            return group

    log(f'  グループ「{GROUP_NAME}」を作成します（内部テスト用）。')
    if dry_run:
        return None

    created = client.request(
        'POST',
        '/v1/betaGroups',
        body={
            'data': {
                'type': 'betaGroups',
                'attributes': {
                    'name': GROUP_NAME,
                    'isInternalGroup': True,
                },
                'relationships': {
                    'app': {'data': {'type': 'apps', 'id': app_id}},
                },
            }
        },
    )['data']
    log('  作成しました。')
    return created


def assign_build(client: AscClient, group_id: str, build_id: str, dry_run: bool) -> None:
    assigned = client.get_all(f'/v1/betaGroups/{group_id}/builds')
    if any(b['id'] == build_id for b in assigned):
        log('  最新ビルドは既に割り当て済みです。')
        return

    log('  最新ビルドをグループへ割り当てます。')
    if dry_run:
        return

    client.request(
        'POST',
        f'/v1/betaGroups/{group_id}/relationships/builds',
        body={'data': [{'type': 'builds', 'id': build_id}]},
    )
    log('  割り当てました。')


def add_tester(client: AscClient, group_id: str, email: str) -> None:
    """テスターを追加します（招待メールが送信されます）。"""
    existing = client.get_all(f'/v1/betaGroups/{group_id}/betaTesters')
    for tester in existing:
        if tester.get('attributes', {}).get('email', '').lower() == email.lower():
            log(f'  {email} は既にテスターです。')
            return

    client.request(
        'POST',
        '/v1/betaTesters',
        body={
            'data': {
                'type': 'betaTesters',
                'attributes': {'email': email},
                'relationships': {
                    'betaGroups': {'data': [{'type': 'betaGroups', 'id': group_id}]},
                },
            }
        },
    )
    log(f'  {email} をテスターに追加しました（招待メールが届きます）。')


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--dry-run', action='store_true', help='変更せず現状だけ表示します。')
    parser.add_argument(
        '--add-tester',
        metavar='EMAIL',
        help='テスターとして追加するメールアドレス（招待メールが送信されます）。',
    )
    args = parser.parse_args()

    try:
        client = AscClient.from_environment()
        app = find_app(client)
        app_id = app['id']
        log(f"アプリ: {app['attributes'].get('name')} / id={app_id}\n")

        build = latest_valid_build(client, app_id)
        log(f"対象ビルド: build {build['attributes'].get('version')} (VALID)\n")

        log('[1] 内部テストグループ')
        group = ensure_group(client, app_id, args.dry_run)
        if group is None:
            log('\n  グループが無いため、ここまでで終了します。')
            return 0

        log('\n[2] ビルドの割り当て')
        assign_build(client, group['id'], build['id'], args.dry_run)

        log('\n[3] テスター')
        testers = client.get_all(f"/v1/betaGroups/{group['id']}/betaTesters")
        log(f'  現在のテスター: {len(testers)}人')
        for tester in testers:
            a = tester.get('attributes', {})
            log(f"    - {a.get('email')} (state={a.get('inviteType')})")

        if args.add_tester:
            if args.dry_run:
                log(f'  [dry-run] {args.add_tester} の追加をスキップしました。')
            else:
                add_tester(client, group['id'], args.add_tester)
        elif not testers:
            log('  テスターが未登録です。')
            log('  App Store Connect > TestFlight から自分を追加するか、')
            log('  --add-tester メールアドレス を指定して実行してください。')

        log('\n完了しました。')
        return 0

    except AscError as exc:
        log(f'\nエラー: {exc}')
        return 1


if __name__ == '__main__':
    sys.exit(main())
