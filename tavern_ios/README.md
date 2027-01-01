# 酒馆 iOS

独立 Flutter 应用，Bundle ID 为 `com.pawnzzi.tavern`。直接进入酒馆，使用独立沙盒与钥匙串，不启动 DSH Go 或本机引擎。原版的角色和聊天可通过酒馆设置的 ZIP 备份迁移。API Key 需在新应用重新填写。

在仓库根目录运行以下命令。构建 IPA 需要 macOS 和 Xcode。GitHub Actions 的 Tavern iOS 工作流会自动为 `standalone/tavern-ios` 分支打包。

```sh
cd tavern_ios
python3 prepare.py
flutter pub get --enforce-lockfile
flutter gen-l10n
flutter test test/channel_test.dart
flutter build ios --release --no-codesign --no-pub
```

酒馆引擎来自 `packages/dsh_tavern`。UI、语音、触感和 WebView 组件与原版共用源码。修改共用代码后重新运行 prepare.py。它会替换本目录下的构建副本 lib/shared、shaders 和部分 assets，原版入口和 iOS 主程序不参与编译。
