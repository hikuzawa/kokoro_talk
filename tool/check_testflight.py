#!/usr/bin/env python3
"""TestFlight でインストールできる状態かを確認する。

アップロードが成功しても、そのままインストールできるわけではありません。
以下を順に確認します。

1. ビルドが Apple 側の処理を終えているか (processingState)
2. 内部テストに配布されている状態か (internalBuildState)
3. テスターのグループが割り当てられているか

読み取りのみで、状態は変更しません。

使い方:
    python tool/check_testflight.py
"""

from __future__ import annotations

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from asc_client import AscClient, AscError, find_app, log  # noqa: E402


def main() -> int:
    try:
        client = AscClient.from_environment()
        app = find_app(client)
        app_id = app['id']
        log(f"アプリ: {app['attributes'].get('name')} / id={app_id}\n")

        builds = client.get_all(
            '/v1/builds',
            {'filter[app]': app_id, 'limit': 10, 'sort': '-uploadedDate'},
        )

        if not builds:
            log('ビルドが1件もありません。')
            log('アップロード直後は数分〜十数分、一覧に出てこないことがあります。')
            return 0

        log(f'=== ビルド（新しい順に最大10件） ===')
        for build in builds:
            attrs = build.get('attributes', {})
            log(
                f"  バージョン {attrs.get('version')}  "
                f"処理状態={attrs.get('processingState')}  "
                f"期限切れ={attrs.get('expired')}  "
                f"アップロード={attrs.get('uploadedDate')}"
            )

        latest = builds[0]
        build_id = latest['id']
        attrs = latest.get('attributes', {})
        log(f"\n=== 最新ビルド (build {attrs.get('version')}) の詳細 ===")

        state = attrs.get('processingState')
        log(f'  処理状態: {state}')
        if state == 'PROCESSING':
            log('  → Apple 側で処理中です。完了するまでインストールできません（通常5〜30分）。')
        elif state in {'FAILED', 'INVALID'}:
            log('  → 処理に失敗しています。App Store Connect でエラー内容を確認してください。')
        elif state == 'VALID':
            log('  → 処理は完了しています。')

        try:
            detail = client.request('GET', f'/v1/builds/{build_id}/buildBetaDetail')
            d = detail.get('data', {}).get('attributes', {})
            log(f"  内部テストの状態: {d.get('internalBuildState')}")
            log(f"  外部テストの状態: {d.get('externalBuildState')}")
            log(f"  自動通知: {d.get('autoNotifyEnabled')}")
        except AscError as exc:
            log(f'  ベータ情報を取得できませんでした: {exc}')

        testers = client.get_all(f'/v1/builds/{build_id}/individualTesters')
        log(f'  個別テスター: {len(testers)}人')

        # ビルド側からは betaGroups を取得できない（CREATE/DELETE のみ）ため、
        # グループ側から「このビルドを含むか」を調べる。
        log('\n=== ベータグループ ===')
        all_groups = client.get_all(f'/v1/apps/{app_id}/betaGroups')
        assigned = []
        if not all_groups:
            log('  グループがありません。')
        for group in all_groups:
            g = group.get('attributes', {})
            group_builds = client.get_all(f"/v1/betaGroups/{group['id']}/builds")
            has_build = any(b['id'] == build_id for b in group_builds)
            if has_build:
                assigned.append(group)
            group_testers = client.get_all(f"/v1/betaGroups/{group['id']}/betaTesters")
            log(
                f"  - {g.get('name')} (内部={g.get('isInternalGroup')}) "
                f"テスター{len(group_testers)}人 "
                f"最新ビルド割当={'あり' if has_build else 'なし'}"
            )

        # 内部テスターに指定できるのは App Store Connect のユーザーだけなので、
        # 候補となるメールアドレスを一覧しておく。
        log('\n=== App Store Connect のユーザー（内部テスター候補） ===')
        try:
            for user in client.get_all('/v1/users', {'limit': 200}):
                u = user.get('attributes', {})
                roles = ','.join(u.get('roles') or [])
                log(
                    f"  {u.get('username')}  "
                    f"{u.get('firstName')} {u.get('lastName')}  役割={roles}"
                )
        except AscError as exc:
            log(f'  取得できませんでした: {exc}')

        # Sandboxテスターが居ないと実機で購入テストができない
        log('\n=== Sandbox テスター（購入テスト用） ===')
        try:
            sandbox = client.get_all('/v2/sandboxTesters', {'limit': 200})
            if not sandbox:
                log('  0人です。このままでは実機での購入テストができません。')
                log('  App Store Connect > ユーザーとアクセス > Sandbox > テスター で作成し、')
                log('  地域を「日本」にしてください（米国のままだとドル表記になります）。')
            for tester in sandbox:
                t = tester.get('attributes', {})
                log(f"  {t.get('firstName')} {t.get('lastName')}  地域={t.get('territory')}")
        except AscError as exc:
            log(f'  取得できませんでした: {exc}')


        log('\n--- まとめ ---')
        assigned_testers = sum(
            len(client.get_all(f"/v1/betaGroups/{g['id']}/betaTesters")) for g in assigned
        )

        if state != 'VALID':
            log('  まだインストールできません（ビルドの処理が終わっていません）。')
        elif assigned and (assigned_testers or testers):
            log('  インストールできる状態です。TestFlight アプリから取得してください。')
        elif assigned:
            log('  ビルドはグループに割り当て済みですが、テスターが0人です。')
            log('  自分をテスターとして追加すると、TestFlight に表示されます。')
            log('  （追加すると招待メールが届きます）')
        elif not all_groups:
            log('  ビルドは有効ですが、テスターグループがありません。')
            log('  App Store Connect > TestFlight で内部テストグループを作り、')
            log('  自分をテスターとして追加し、このビルドを割り当ててください。')
        else:
            log('  ビルドは有効ですが、どのグループにも割り当てられていません。')
            log('  App Store Connect > TestFlight で、グループにこのビルドを追加してください。')

        return 0

    except AscError as exc:
        log(f'エラー: {exc}')
        return 1


if __name__ == '__main__':
    sys.exit(main())
