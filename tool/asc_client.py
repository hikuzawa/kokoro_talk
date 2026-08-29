"""App Store Connect API の共通クライアント。

`create_iap.py` と `setup_app_metadata.py` から利用します。

前提:
    pip install pyjwt cryptography requests

環境変数（GitHub Secrets と同じ名前）:
    APP_STORE_CONNECT_API_KEY_ID       … キーID (例: ABC123DEFG)
    APP_STORE_CONNECT_API_KEY_ISSUER   … Issuer ID (UUID)
    APP_STORE_CONNECT_API_KEY_CONTENT  … .p8 の中身（PEM本文）
"""

from __future__ import annotations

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

BUNDLE_ID = 'com.hikuzawa.kokorotalk'


class AscError(RuntimeError):
    pass


def log(message: str) -> None:
    print(message, flush=True)


class AscClient:
    """App Store Connect API の薄いクライアント。"""

    def __init__(self, key_id: str, issuer_id: str, private_key: str) -> None:
        self._key_id = key_id
        self._issuer_id = issuer_id
        self._private_key = private_key
        self._token: str | None = None
        self._token_expires_at = 0.0

    @classmethod
    def from_environment(cls) -> 'AscClient':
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
            raise AscError('環境変数が設定されていません: ' + ', '.join(missing))

        # GitHub Secrets に1行で格納されている場合に備えて改行を復元する
        if '\\n' in private_key:
            private_key = private_key.replace('\\n', '\n')
        if 'BEGIN' not in private_key:
            raise AscError('APP_STORE_CONNECT_API_KEY_CONTENT が .p8 のPEM形式ではありません。')

        return cls(key_id, issuer_id, private_key)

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
