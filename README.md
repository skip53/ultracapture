# ultracapture

一款轻量的 macOS 菜单栏手势工具：**五指捏合调用 PixPin 截图**，**Magic Mouse 三指下滑发送 ⌘ Q**。应用使用 SwiftUI、AppKit 和本地 C 桥接，不依赖 Electron 或第三方运行时。

> 当前为本机开发与测试版本，未公证。手势底层使用 macOS 私有 MultitouchSupport 框架，系统更新可能影响兼容性。请仅将 Apple Development 签名用于本机自用；公开分发应改用 Developer ID 并完成公证。

## 功能

- 内置触控板五指捏合识别，可配置灵敏度、动作、快捷键与松手防重复。
- Magic Mouse 三指下滑识别，与触控板分别配置并分别限流。
- 实时触控测试、自定义快捷键录制、暂停、恢复与冷却时间设置。
- 菜单栏常驻、浅色与深色外观、登录时自动启动。
- 授权后的自动刷新：仅在独立检查确认发送事件权限已生效时自动恢复一次，不循环重开。
- 设置和手势识别在本机完成，应用不在运行时主动上传数据。

## 环境

- Apple Silicon Mac，部署目标 macOS 15 及以上。
- Apple Command Line Tools（Swift、Clang、codesign、iconutil、hdiutil）。
- 本机钥匙串中有效的 Apple Development 证书。
- 可选：已安装并启动 PixPin。默认截图快捷键为 `⌃ 1`，与本设置不一致时请在应用内录制实际组合键。

## 构建

先准备本机签名配置。该文件保存在工作区，不会随仓库提交：

```sh
cp .signing.env.example .signing.env
security find-identity -v -p codesigning   # 找到 Apple Development 的 40 位指纹
```

首次签名后，将 `SIGN_IDENTITY` 填入指纹，并把命令输出的哈希填入 `.signing.env`：

```sh
bash build.sh
codesign -d -r- ultracapture.app 2>&1 | sed -n 's/^designated => //p' | shasum -a 256
codesign -dv ultracapture.app 2>&1 | grep '^TeamIdentifier=' | shasum -a 256
```

完成配置后重新运行：

```sh
bash build.sh       # 编译并验证固定签名；失败时不回退到临时签名
bash package.sh     # 打包为 ultracapture.dmg 并验证
```

`build.sh` 会暂存新产物，验证通过后再替换工作区中的 `ultracapture.app`。也可以设置 `ULTRACAPTURE_SIGNING_CONFIG` 指向其他本机签名配置。证书或团队改变时，发布校验会失败。

## 更新与稳定身份

macOS 依据代码签名中的指定要求（Designated Requirement）识别应用。自动生成的固定 Apple Development 签名比临时签名更稳定。请保持同一证书/团队、Bundle ID（`local.ultracapture.mac`）和固定安装路径 `/Applications/ultracapture.app`。

续期证书时，应使用同一开发团队。替换证书后先将其指纹写入 `SIGN_IDENTITY`，核对实际生成的指定要求，再更新本机校验值。不要仅为消除警告而放宽发布校验。

升级前保留上一份固定签名应用：

```sh
bash Tests/Signing.sh /path/to/previous/ultracapture.app ultracapture.app
```

验证只确认两个不同构建满足彼此的指定要求，不保证 macOS 的具体授权策略。不要同时运行安装目录、DMG 和工作区中的多份副本。

## 使用与权限

1. 启动应用后先选择「测试手势」。测试期间不会发送真实快捷键。五指分开落在触控板上，约半秒内向中心收拢并松开；Magic Mouse 使用三指同时下滑。
2. 在「通用 → 管理权限」检查发送快捷键所需权限。在 macOS 27.3 及后续版本，系统可能将权限列在「系统与 App 保护覆盖」中。优先只授予所需范围；不要为了使用本应用关闭无关安全保护。
3. 如系统列表缺少应用，选择「＋」，前往当前应用路径并添加。更新后先核对是否已沿用权限，不要直接删除其他条目的授权。
4. 首次使用需要主动点击「开始使用」。回到其他应用后，先测试 PixPin 截图；确认无误并关闭不需要的设备手势后，再测试退出当前应用。`⌘ Q` 可能让未保存内容丢失，请使用无重要数据的应用测试。
5. 在系统设置中关闭与目标手势冲突的系统手势或第三方映射。它们可能同时收到系统事件，应用无法阻止其他程序响应同一输入。

## 测试

```sh
bash test.sh             # 合成轨迹回放
bash test.sh permissions # 自动刷新、拒绝、定时重试、防循环测试
bash test.sh welcome     # 引导与应用状态测试
bash test.sh layout      # 五个原生页面尺寸检查，需要图形会话
```

硬件探针：

```sh
bash probe.sh
./build/verify 30
```

建议先连接 Magic Mouse 再启动探针。`mask` 为检测到的设备位掩码：1 表示内置触控板，2 表示鼠标，3 表示两者。`peak` 是有效触点数量峰值，`gestures` 是识别次数。设备启动成功并不等于某种真实手势已验证，探针不发送快捷键。

## 目录

- `Sources/`：SwiftUI 界面、手势引擎、设置、权限刷新和 C 触控桥接。
- `Tests/`：合成手势回放、刷新行为、引导状态与签名验证工具。
- `Tools/`：签名配置辅助与图标生成源。`Icon.icns` 是运行时资源。
- `docs/ultracapture.html`：交互原型。
- `docs/menu-icon-options.html`：菜单栏图标尺寸方案。

构建产物、安装包、备份、截图和 `.signing.env` 均由 `.gitignore` 排除，不进入版本历史。

## 验收边界

已有测试验证合成手势识别、状态切换、刷新流程及跨版本签名身份。真实设备手势、休眠恢复、蓝牙重连、登录启动、系统授权继承和具体快捷键效果依赖实际环境，发布前应在目标 Mac 上验证。首次授权迁移与自动重开不能通过撤销现有授权来测试。
