# macOS 自动更新发布

保留现有 Bundle ID 和 App Sandbox。Flutter 检查 GitHub Release，用户选择更新后按镜像测速顺序探测同一版本目录的 `appcast.xml`，再交给 Sparkle 2.10.1 的原生窗口确认、下载和安装。Sparkle 要求清单和 DMG 均通过签名验证。启动原生流程后不自动重试其他镜像，失败可重新检查更新并选择「手动下载」。未配置公钥或 Release 缺少清单时仅提供发布页入口。

## 首次配置（仅一次）

在可信 Mac 上从仓库根目录执行：

```bash
flutter build macos --release
tools=build/macos/SourcePackages/artifacts/sparkle/Sparkle/bin
"$tools/generate_keys" --account bilimusic-release
"$tools/generate_keys" --account bilimusic-release -p
```

将最后输出的 Base64 公钥单行填入 GitHub 仓库 Settings → Secrets and variables → Actions → Variables → `SPARKLE_PUBLIC_KEY`。私钥保存在该 Mac 钥匙串中。使用官方工具导出到仓库外的受限临时目录，妥善离线备份，并将导出文件中的 Base64 单行设置为 Actions **Secret** `SPARKLE_PRIVATE_KEY`，然后删除导出的明文副本。不要把私钥写入仓库、日志或聊天。

```bash
umask 077
keydir=$(mktemp -d)
"$tools/generate_keys" --account bilimusic-release -x "$keydir/sparkle.key"
```

正式发布使用固定的同一对密钥，不要每次生成新密钥。缺失密钥或公私钥不匹配时，正式发布会停止。常规本地构建不需要密钥。

Test Build 的 macOS 任务仅在配置了 `SPARKLE_PUBLIC_KEY` 时注入公钥，允许测试包升级到版本号更高、使用对应私钥签名的正式版。未配置时仍可打包，只支持手动更新。测试任务不读取 Sparkle 私钥，也不发布更新清单。

## 发布与验证

1. 项目版本使用 `X.Y.Z`（不另加构建号），标签为 `vX.Y.Z`，且版本递增。CI 校验标签与应用的 `CFBundleVersion`、`CFBundleShortVersionString` 一致。
2. 正式工作流在打包前写入公钥，对最终 DMG 签名并使用包内公钥验签，再生成、签名和验证清单。GitHub 和 CNB 需要同时提供 DMG、清单及校验文件。
3. 首个带 Sparkle 的版本仍需通过原方式安装。用后一版本测试更新，确认原生窗口、安装重启、版本号和原沙盒数据。请在开启 Gatekeeper 的独立测试机验证从浏览器下载、首次打开及跨版本更新。
4. Sparkle 的 EdDSA 签名不替代 Apple Developer ID 签名和公证。当前工作流没有添加 Apple 公证；不能据此保证所有机器都允许启动。
