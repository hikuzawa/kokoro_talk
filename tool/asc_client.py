"""App Store Connect API の共通クライアント。

`create_iap.py` と `setup_app_metadata.py` から利用します。

前提:
    pip install pyjwt cryptography requests

値の探し方（この順に見て、最初に見つかったものを使う）:

    1. 環境変数              … クラウド環境とCIはこれ
    2. 1Password の op:// 参照 … 手元だけ。op が無い環境では飛ばす
    3. ファイルパス           … 最後の手段（{変数名}_FILE で指定）

この順にしておくと、手元・CI・クラウドの3つで同じコードが動く。
1Password に到達できない環境（クラウド・CI）では環境変数が使われる。

なお Claude Code のクラウド環境からは api.appstoreconnect.apple.com 自体が
塞がれている（403）ため、ここを直接実行できるのは手元とCIだけ。

環境変数（GitHub Secrets と同じ名前）:
    APP_STORE_CONNECT_API_KEY_ID       … キーID (例: ABC123DEFG)
    APP_STORE_CONNECT_API_KEY_ISSUER   … Issuer ID (UUID)
    APP_STORE_CONNECT_API_KEY_CONTENT  … .p8 の中身（PEM本文）

このプロジェクトが使うのは **ビルド・配信用**（App Manager 以上）のキー。
売上レポート用のキーでは通らない。
"""

from __future__ import annotations

import hashlib
import json
import os
import shutil
import subprocess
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

BUNDLE_ID = 'com.hikuzawa.kokorotalk'

# 必要な値と、その説明（見つからないときの案内に使う）
REQUIRED_SECRETS = {
    'APP_STORE_CONNECT_API_KEY_ID': 'キーID（例: ABC123DEFG）',
    'APP_STORE_CONNECT_API_KEY_ISSUER': 'Issuer ID（UUID）',
    'APP_STORE_CONNECT_API_KEY_CONTENT': '.p8 ファイルの中身（PEM本文）',
}


class AscError(RuntimeError):
    pass


def log(message: str) -> None:
    print(message, flush=True)


def _load_op_references() -> dict[str, str]:
    """tool/secret-refs.env から op:// の参照を読む（値は入っていない）。"""
    refs: dict[str, str] = {}
    path = repo_root() / 'tool' / 'secret-refs.env'
    if not path.is_file():
        return refs
    for line in path.read_text(encoding='utf-8').splitlines():
        line = line.strip()
        if not line or line.startswith('#') or '=' not in line:
            continue
        name, value = line.split('=', 1)
        value = value.strip()
        if value.startswith('op://'):
            refs[name.strip()] = value
    return refs


def _from_1password(reference: str) -> str | None:
    """1Password から取り出す。op が無い環境（クラウド）では None を返す。"""
    if not shutil.which('op'):
        return None
    try:
        result = subprocess.run(
            ['op', 'read', reference],
            capture_output=True, text=True, timeout=30, check=False,
        )
    except (OSError, subprocess.SubprocessError):
        return None
    if result.returncode != 0:
        return None
    return result.stdout.strip() or None


def _from_file(name: str) -> str | None:
    """{変数名}_FILE で指定されたファイルから読む。"""
    path = os.environ.get(f'{name}_FILE', '').strip()
    if not path:
        return None
    candidate = Path(path).expanduser()
    if not candidate.is_file():
        return None
    return candidate.read_text(encoding='utf-8').strip() or None


def resolve_secret(name: str, op_references: dict[str, str] | None = None) -> str | None:
    """環境変数 → 1Password → ファイル の順に値を探す。"""
    value = os.environ.get(name, '').strip()
    if value:
        return value

    refs = op_references if op_references is not None else _load_op_references()
    reference = refs.get(name)
    if reference:
        value = _from_1password(reference)
        if value:
            return value

    return _from_file(name)


def _missing_secrets_message(missing: list[str]) -> str:
    lines = [
        'App Store Connect のキーが見つかりません。',
        '',
        '不足しているもの:',
    ]
    for name in missing:
        lines.append(f'  - {name} … {REQUIRED_SECRETS.get(name, "")}')
    lines += [
        '',
        'どこに設定するか:',
        '  クラウド環境 … 鍵を登録しても叩けません（宛先が塞がれており403）。',
        '                GitHub Actions の手動実行ワークフローを使ってください。',
        '                  gh workflow run "Check TestFlight (配信状態の確認)" --repo hikuzawa/kokoro_talk',
        '                一覧は docs/7_cloud_dev.md の3章。',
        '  GitHub Actions … リポジトリの Secrets（登録済み）',
        '  手元の端末   … 1Password から取り出す場合は次で実行できます',
        '                  tool/with_secrets.sh python tool/check_storefront.py',
        '                 ファイルから読む場合は次を指定してください',
        '                  APP_STORE_CONNECT_API_KEY_CONTENT_FILE=/path/AuthKey_XXXX.p8',
        '',
        '使うキーの種類:',
        '  ビルド・配信用（App Manager 以上）のキーです。',
        '  売上レポート用のキーでは通りません。',
    ]
    return '\n'.join(lines)


def _auth_hint(status_code: int) -> str:
    """401 / 403 は原因が読み取りにくいので、確認すべき点を添える。"""
    if status_code == 401:
        return (
            '\n\n認証に失敗しています。次を確認してください。\n'
            '  - キーが失効していないか'
            '（App Store Connect > ユーザーとアクセス > 統合）\n'
            '    古いキーを登録したままだと、ある日突然ここで落ちます。\n'
            '  - key_id / issuer_id / private_key が同じキーの組か\n'
            '  - .p8 の中身が途中で切れていないか'
        )
    if status_code == 403:
        return (
            '\n\n権限が足りません。キーの種類が違う可能性があります。\n'
            '  - ビルド・配信用（App Manager 以上）のキーが必要です\n'
            '  - 売上レポート用（Finance）のキーではここは通りません\n'
            '  - /v1/apps はどちらのキーでも通るため、\n'
            '    このエンドポイントで初めて違いが出ます'
        )
    return ''


class AscClient:
    """App Store Connect API の薄いクライアント。"""

    def __init__(self, key_id: str, issuer_id: str, private_key: str) -> None:
        self._key_id = key_id
        self._issuer_id = issuer_id
        self._private_key = private_key
        self._token: str | None = None
        self._token_expires_at = 0.0

    @classmethod
    def create(cls) -> 'AscClient':
        """環境変数 → 1Password → ファイル の順にキーを探して生成する。"""
        refs = _load_op_references()
        values = {name: resolve_secret(name, refs) for name in REQUIRED_SECRETS}

        missing = [name for name, value in values.items() if not value]
        if missing:
            raise AscError(_missing_secrets_message(missing))

        key_id = values['APP_STORE_CONNECT_API_KEY_ID']
        issuer_id = values['APP_STORE_CONNECT_API_KEY_ISSUER']
        private_key = values['APP_STORE_CONNECT_API_KEY_CONTENT']

        # シークレット欄に1行で貼られた場合に備えて改行を復元する
        if '\\n' in private_key:
            private_key = private_key.replace('\\n', '\n')
        if 'BEGIN' not in private_key:
            raise AscError(
                'APP_STORE_CONNECT_API_KEY_CONTENT が .p8 のPEM形式ではありません。\n'
                '「-----BEGIN PRIVATE KEY-----」から始まる中身を貼ってください。'
            )

        return cls(key_id, issuer_id, private_key)

    # 以前の名前。既存の呼び出しが残っていても動くようにしておく。
    @classmethod
    def from_environment(cls) -> 'AscClient':
        return cls.create()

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
            hint = _auth_hint(response.status_code)
            raise AscError(
                f'{method} {path} -> {response.status_code}\n{details or payload}{hint}'
            )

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

    def upload_asset(self, reservation: dict[str, Any], content: bytes) -> None:
        """予約済みのアップロード枠へ実データを送ります。

        `uploadOperations` で指定されたURLは署名付きのため、
        こちらには API の認証ヘッダを付けません。
        """
        operations = reservation.get('attributes', {}).get('uploadOperations') or []
        if not operations:
            raise AscError('アップロード先の情報を取得できませんでした。')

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
                    f'アップロードに失敗しました: {response.status_code}\n{response.text}'
                )

    @staticmethod
    def checksum(content: bytes) -> str:
        return hashlib.md5(content).hexdigest()


def find_app(client: AscClient) -> dict[str, Any]:
    apps = client.get_all('/v1/apps', {'filter[bundleId]': BUNDLE_ID, 'limit': 200})
    # filter[bundleId] は前方一致で返ることがあるため、完全一致で絞り込む
    for app in apps:
        if app.get('attributes', {}).get('bundleId') == BUNDLE_ID:
            return app
    raise AscError(
        f'App Store Connect に Bundle ID「{BUNDLE_ID}」のアプリが見つかりませんでした。'
    )


def repo_root() -> Path:
    return Path(__file__).resolve().parent.parent
