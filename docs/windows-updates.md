# Windows 应用内更新

首次安装仍使用 Inno Setup。后续版本下载一个完整 ZIP（非差分），只含未二次压缩的 `setup.exe`，总大小不超过 256 MiB。客户端使用 `desktop_updater` 3.2.14 的签名模型验证索引、版本描述和文件摘要后，交给项目自己的静默安装流程。`bilimusicInno` 是项目自定义策略，不是插件原生 `innoInstaller`，不提供 Windows Authenticode 签名。

## 首次配置

1. 在可信电脑的项目根目录执行 `flutter pub get`。为两个架构分别生成绑定到正式源的 Ed25519 签名配置。以下为 Bash 示例，先创建仓库外的安全备份目录，使用密码管理器生成至少 12 位的强口令并单独保存。

```bash
set -e
umask 077
mkdir -p "$HOME/bilimusic-backup"
read -rsp 'Bundle passphrase: ' WINDOWS_UPDATE_PASSPHRASE
export WINDOWS_UPDATE_PASSPHRASE
for arch in x64 arm64; do
  url="https://raw.githubusercontent.com/AprDeci/bili-music/windows-updates/$arch/"
  profile="tool/windows_update/$arch.keys.json"
  dart run desktop_updater:release keygen --base-url "$url" --key-profile "$profile"
  dart run desktop_updater:release keys export --base-url "$url" --key-profile "$profile" \
    --output "$HOME/bilimusic-backup/$arch.dukey" --passphrase-env WINDOWS_UPDATE_PASSPHRASE
done
unset WINDOWS_UPDATE_PASSPHRASE
```

2. 只提交 `tool/windows_update/x64.keys.json` 和 `tool/windows_update/arm64.keys.json` 两份**公开**配置。不要提交 `.dukey`、私钥或口令。不要每次发版重新生成密钥；轮换时须先让旧版本信任新公钥，再切换签名密钥。
3. 在 `AprDeci/bili-music` 的 Settings → Secrets and variables → Actions 配置以下仓库 Secrets。两个加密包分别使用无换行的标准 Base64（例如 macOS 上 `base64 < "$HOME/bilimusic-backup/x64.dukey" | tr -d '\n' | pbcopy`）。

| Secret | 内容 |
| --- | --- |
| `WINDOWS_UPDATE_X64_BUNDLE` | `x64.dukey` 的 Base64 |
| `WINDOWS_UPDATE_ARM64_BUNDLE` | `arm64.dukey` 的 Base64 |
| `WINDOWS_UPDATE_PASSPHRASE` | 导出时共用的口令 |

4. 保护发版标签，仅允许可信维护者推送；允许工作流写入 Release 和专用 `windows-updates` 分支。最后将仓库 **Variable** `WINDOWS_UPDATES_ENABLED` 设为 `true`。无需 GitHub Pages，也不需要手动创建该分支。

## 发版及验证

- 发布 `vX.Y.Z` 稳定标签，版本须与 `pubspec.yaml` 一致。开关未启用、缺少 Secret 或非稳定标签时不注入更新配置、不签名，继续原安装包流程。配置已启用但公钥错误、导入失败等情况会报错，不发布错误索引。
- 两个 Windows 构建分别内置本架构的 `WINDOWS_UPDATE_ARCHIVE_URL` 和 `WINDOWS_UPDATE_PUBLIC_KEYS`。签名任务只使用本次 CI 生成的安装包，上传 `bilimusic-vX.Y.Z-windows-{x64|arm64}-update.zip` 后，一次推送两份索引及描述文件。每个索引只列最新版本，历史描述文件保留。已签名版本不能重复发布或倒退，修复请升版本。
- 首次启用时，用户先用原方式安装首个内置公钥的版本。再发布更高版本，分别在两种 Windows 架构上验证检测、下载、稍后安装、退出和自动重启；确认版本、播放进度、登录、卸载入口和自定义安装目录正常，且损坏包不能执行。
- 若上传或推送中断，先检查 `windows-updates` 分支是否已包含目标版本。未推送时可在构建产物保留期内重跑失败的签名任务。不要手动修改签名 JSON，不要强推分支。
