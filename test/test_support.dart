import 'dart:io';

/// テストで作った一時ディレクトリを後片付けします。
///
/// Windows では、Hive のファイルハンドルが解放されるまでのわずかな間、
/// 再帰削除が `ERROR_DIR_NOT_EMPTY (errno 145)` で失敗することがあります。
/// 数回だけ再試行し、それでも消せなければ諦めます
/// （一時ディレクトリはOSが後で回収するため、テストを失敗させる理由になりません）。
Future<void> removeTempDir(Directory dir) async {
  for (var attempt = 0; attempt < 5; attempt++) {
    try {
      if (!await dir.exists()) return;
      await dir.delete(recursive: true);
      return;
    } on FileSystemException {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
  }
}
