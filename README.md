# 译读

<p align="center">
  <img src="assets/yidu-icon.png" width="128" alt="译读图标">
</p>

译读是一款使用 AutoHotkey v2 编写的 Windows 划词翻译与在线朗读工具。选中文字后按下快捷键，即可进行中英互译或朗读；未选中文字时，会自动打开输入窗口。

> [!IMPORTANT]
> **EXE 版本未进行数字签名，可能被 Windows Defender 或其他杀毒软件误报。推荐通过 [Microsoft Store](https://apps.microsoft.com/detail/9MTM3STZL8L1) 下载和安装。**

<p align="center">
  <a href="https://apps.microsoft.com/detail/9MTM3STZL8L1">
    <img src="https://get.microsoft.com/images/zh-cn%20dark.svg" alt="在 Microsoft Store 中获取">
  </a>
</p>

## 功能

- 自动获取当前选中的文本，同时保留原剪贴板内容
- 独立的屏幕取字窗口可读取鼠标下的按钮、标签和输入框文字，支持离线查看与复制
- 根据文本内容自动选择中文或英文作为目标语言
- 支持腾讯、有道、谷歌、必应、MyMemory 和 UApiPro，可在翻译窗口切换并记住上次选择
- 原文与译文在同一窗口上下显示，原文可编辑、收起和展开，支持一键粘贴与清空
- 支持切换源语言、目标语言和翻译服务后自动重新翻译
- 在鼠标指针附近显示翻译和屏幕取字结果
- 支持长文本分段翻译、失败重试和请求超时处理
- 支持原文与译文朗读、译文编辑、结果复制和窗口置顶
- 长文本朗读优先按句末或换行分段，首段最多 200 字、后续最多 500 字；首段完成即播放，并提前合成下一段
- 支持中文普通话、方言、粤语、台湾腔及英语音色
- 支持 0.75×、1×、1.25×、1.5× 和 2× 朗读速度，并记住上次选择
- 支持开机自启、管理员模式和托盘菜单设置
- 支持跟随系统、深色、浅色界面以及可选的窗口半透明效果

## 1.6.0 更新（2026-12-02）

- 重新排版「关于译读」，官网地址可直接点击，移除邮件反馈入口。
- 简化设置中快捷键的录入提示。
- 修复文本框右键全选后失焦的问题，可直接复制或继续输入。

## 1.5.2 更新（2026-11-21）

- 支持朗读原文和译文，并统一朗读、暂停、继续和停止操作。
- 支持直接编辑译文，复制和再次朗读使用修改后的文本。
- 优化翻译窗口宽度、按钮布局与下拉框外观，修复朗读窗口置顶时无法打开翻译窗口的问题。
- 倍速按钮支持从菜单直接选择朗读速度，并标记当前选择。
- 恢复翻译按钮的翻译图标，翻译期间仍可点击停止图标取消请求。
- 翻译原文输入框改为 `Enter` 换行、`Ctrl + Enter` 翻译，翻译按钮悬停时显示快捷键提示。
- 原文和译文工具行到各自文本框均留 2 个逻辑像素，原文文本框到译文工具行留 12 个逻辑像素。

## 运行要求

- Windows 10 或 Windows 11
- [AutoHotkey v2](https://www.autohotkey.com/)
- 可访问在线翻译和语音服务的网络连接

所有翻译服务均无需申请密钥。MyMemory 的匿名额度为每天 5,000 个字符。[MyMemory 使用限额](https://mymemory.translated.net/doc/usagelimits.php)

UApiPro 按公网 IP 每月提供 1,500 个访客积分。AI 翻译通常每次成功请求消耗 4 积分，命中缓存时减半。长文本分段后，每段单独计费。[UApiPro 额度说明](https://uapis.cn/pricing)

## 安装

前往 [Microsoft Store](https://apps.microsoft.com/detail/9MTM3STZL8L1) 获取译读。Microsoft Store 会负责安装并自动提供后续更新。

## 从源码运行

```powershell
git clone https://github.com/zero-ljz/yidu.git
cd yidu
```

安装 AutoHotkey v2 后，双击 `YiDu.ahk` 即可运行。请将 `YiDu.ico` 与脚本放在同一目录，以显示译读的托盘图标。

应用窗口使用 AutoHotkey v2 直接调用 Sciter.JS，保留 Windows 原生标题栏、系统菜单和边框。源码已随附 x86、x64 两种运行库，按解释器位数自动加载。DLL 来自[官方 SDK 的固定版本](https://github.com/c-smile/sciter-js-sdk/tree/e3f9580f25a2ca09eca8b7a725c0af7ec4e80f54/bin/windows)，许可说明见 `third-party/sciter-LICENSE.txt`。

界面图标取自 [Microsoft Fluent UI System Icons](https://github.com/microsoft/fluentui-system-icons)（MIT 许可）。编译时，Ahk2Exe 会将 `YiDu.ico` 嵌入 EXE。

## 构建 Windows x64 发布包

安装 AutoHotkey v2 和 Ahk2Exe 后，运行以下命令即可在 `release` 目录生成便携 ZIP，例如 `YiDu-1.6.0-x64-portable.zip`。解压后运行 `YiDu.exe`。

```powershell
.\packaging\msix\build-msix.ps1 -Mode Portable
```

构建 x64 MSIX 需要安装 AutoHotkey v2（含 Ahk2Exe）和 Windows SDK（含 MakeAppx、SignTool 与 Windows Runtime 元数据）。运行：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\packaging\msix\build-msix.ps1
```

脚本会从 `YiDu.ahk` 的 Ahk2Exe 指令读取版本，编译主程序和开机启动任务组件，并在 `release` 目录生成经过开发证书签名的 `.msix` 与对应 `.cer`。MSIX 图标仅在缺失，或原图 `assets/yidu-icon.png`、生成脚本比输出图片更新时重新生成；需要强制更新时可运行 `.\packaging\msix\generate-assets.ps1 -Force`。首次旁加载可运行：

```powershell
.\packaging\msix\install-development-msix.ps1 `
  -PackagePath .\release\YiDu-1.6.0.0-x64-sideload.msix
```

安装脚本会请求管理员权限，将开发证书导入本机信任区并安装包。正式提交 Microsoft Store 时，脚本会自动使用 Partner Center 分配给译读的包标识和发布者，并生成不带开发签名的商店包：

```powershell
.\packaging\msix\build-msix.ps1 -Mode Store
```

商店包文件名使用“应用英文名称-四段版本号-x64-store.msix”，例如 `release\YiDu-1.6.0.0-x64-store.msix`；传入三段版本号时会自动补上第四段 `.0`。

商店包清单使用 `zero-ljz.65035B1959F4`、`CN=2393B316-80C9-466F-AA0D-A54F1924BC33` 和发布者显示名称 `zero-ljz`。产品的 Microsoft Store ID 为 `9MTM3STZL8L1`。

MSIX 清单声明 `runFullTrust`，用于全局快捷键、选区读取、剪贴板、托盘程序和本地配置。MSIX 版本不提供管理员模式，并通过 Windows StartupTask 管理开机自启。

提交前可参考 [Microsoft Store 审核说明](packaging/msix/STORE-CERTIFICATION-NOTES.md) 核对受限能力、启动任务和隐私披露。

## 朗读测试

安装 AutoHotkey v2 后，可运行离线检查，验证托盘菜单、默认设置、音色选择、输入窗口布局、草稿恢复、翻译取消、分段、连续播放队列、暂停与继续、超时与停止清理：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\tests\run-speech-tests.ps1
```

默认测试包含语音鉴权 v2 的固定向量、五分钟时间窗口与服务端时钟校正。添加 `-Online` 可验证真实语音合成和 Windows 播放接口；该检查仅提交固定测试文本，并静音播放。

添加 `-TranslationOnly` 可单独检查翻译窗口的文字输入、提交与取消、编辑、复制、朗读和草稿恢复。

## 使用方法

| 操作 | 默认快捷键 | 说明 |
| --- | --- | --- |
| 翻译 | `Ctrl + F1` | 在统一翻译窗口中翻译选中文字；没有选中文字时打开窗口输入原文 |
| 朗读 | `Ctrl + F2` | 打开朗读窗口，填入选中文字并自动朗读。没有选区时打开窗口供输入 |
| 屏幕取字 | `Ctrl + 鼠标中键` | 将鼠标移到目标控件上，按住 Ctrl 并点击中键读取文字 |

屏幕取字通过 Windows UI Automation 在本机读取鼠标所指控件提供的文字，无需选中或开启在线服务。

取字窗口随内容自动调整宽高，长文本会换行，超出窗口高度时可滚动阅读。默认在取字时的鼠标旁弹出，靠近屏幕边缘时会调整位置。可在“设置 → 常规”中关闭“在鼠标旁显示翻译和取字结果”。

支持按位置取行的编辑器和文档默认显示鼠标所在行，可点“查看全文”展开，再点“返回当前行”收起。其他控件显示其提供的文本。拖动结果区或底部按钮之间的空白处可移动窗口。结果窗口支持复制、翻译和朗读。点“翻译”或“朗读”会优先处理选中的文字，没有选区时处理当前显示的内容。这两项操作使用设置中的在线服务。

翻译窗口上方为原文，下方为译文。点击原文标题旁的箭头可以折叠输入区。右侧工具可朗读、清空或粘贴文字。按 `Enter` 换行，按 `Ctrl + Enter` 或点击底部的“翻译”提交。

提交后显示译文区域，“翻译”按钮切换为“取消翻译”。翻译完成后可编辑译文，复制和朗读均使用当前文本。清空原文会取消请求并隐藏译文区域。

翻译窗口默认宽 480、最小宽 440 个逻辑像素。各窗口在非最大化时均可拖动内容区的空白处移动。最大化后，拖动空白处会保持窗口原位。翻译和朗读窗口也可拖动原生边框缩放。Sciter 内容区随每次窗口尺寸变化同步更新。

翻译窗口按内容和换行自动调整高度，最高为 740 个逻辑像素，并受当前屏幕工作区限制。超过容纳范围的文本可在编辑区内滚动查看。

原文和译文同时显示时，两个编辑框各占一半可用高度。收起原文后，译文填满编辑区。手动调整的窗口高度在本次运行期间保留，从最大化还原后也会恢复。

源语言默认自动检测，目标语言默认自动中英互译，也可手动选择中文、英语、日语、韩语、法语、德语、西班牙语和俄语。切换源语言、目标语言或翻译服务后，会使用当前原文自动重新翻译；如有请求正在进行，会先取消旧请求。修改原文后点击“翻译”即可重译。

顶部可选择源语言、目标语言和翻译服务。中间的交换按钮可交换语言并重新翻译，自动选项按当前中英互译方向转换为明确的语言选择。

在托盘“设置 → 快捷键”中，点击要修改的快捷键后按下新的组合键。设置屏幕取字时，可从“鼠标组合…”中选择 Ctrl、Alt 或 Shift 搭配鼠标左键、中键或右键，也可以点击当前快捷键后在窗口内直接录入。录入时按 `Esc` 取消、按 `Backspace` 或 `Delete` 清除。三个快捷键必须各不相同。点击“确定”后立即生效。已有配置保留原快捷键，可点击“恢复默认”并保存以使用新的默认组合。

朗读输入窗口使用单个音色下拉框列出所有音色，打开时自动定位到上次使用的音色。

窗口使用统一的主操作、次要操作和图标按钮。工具图标悬停时显示操作名称，钉住和朗读状态随操作更新。

原文和译文标题行均可朗读对应文本。播放期间可以暂停、继续或停止，状态与托盘同步。译文标题行右侧可复制，复制成功后图标会短暂显示为对勾。

窗口内容采用 WinUI 3 风格，保留 Windows 原生标题栏、系统菜单和边框。主操作按钮、输入框焦点和设置开关使用蓝色强调色，随浅色或深色主题调整。

Windows 11 默认在标题栏和窗口背景显示系统云母效果。开启译读的“窗口半透明”后，整个窗口改用半透明效果。Windows 10 使用对应主题的纯色背景。

音色右侧的语速下拉框可直接选择 0.75×、1×、1.25×、1.5× 或 2×，默认 1×。修改后对下一次朗读生效。

翻译窗口最大化或钉住时，切换到其他程序会保持显示。未钉住的普通窗口失焦后自动隐藏。隐藏或关闭后会在本次运行的内存中保留原文、译文和语言选择，重新打开即可继续编辑。从托盘打开时，最大化的窗口在原显示器上继续最大化，普通窗口未钉住时居中、钉住时保留当前位置；选取新文字直接翻译时会按设置显示在鼠标旁，替换原文，并默认收起原文区，需要查看或编辑时可手动展开。翻译过程中关闭或失焦隐藏窗口会取消当前请求。朗读输入窗口失焦关闭时会保留草稿和光标位置，重新打开可继续输入。朗读窗口钉住后仍可从托盘或快捷键打开翻译窗口，两个窗口可同时保留。

朗读时文本框为只读，随播放进度高亮当前词。语音服务未返回词时间信息时，高亮当前合成段。暂停时保留阅读位置，停止或读完后可继续编辑。关闭窗口后朗读可在后台继续，再次打开会显示当前进度。音色和语速的修改对下一次朗读生效。

托盘的“暂停朗读／继续朗读”和翻译结果窗口的“暂停／继续”按钮同步控制当前朗读。暂停会保留播放位置，正在合成的分段可以完成，但不会自动播放；继续后从暂停处接着读。“停止朗读”会结束当前朗读并清理音频。

长文本分为多段时，朗读窗口和正在朗读原文或译文的翻译窗口底部会显示当前段号和总段数。点击“上一段”或“下一段”可从目标段开头播放。暂停时可先选段，再点“继续”播放。回听会复用本次朗读已合成的音频。

托盘菜单按以下顺序排列：

- 翻译、朗读（显示当前快捷键）
- 暂停朗读／继续朗读、停止朗读（仅在有朗读任务时显示）
- 设置（直接打开统一设置窗口）
- 打开数据目录
- 关于译读
- 退出

设置窗口分为“常规”“翻译与朗读”“快捷键”三个标签页：

- 常规：主题、窗口半透明、结果位置、开机自启和管理员启动（MSIX 版本不提供）。
- 翻译与朗读：翻译服务、音色、语速、在线服务授权及隐私政策。
- 快捷键：点击按钮录入翻译、朗读和屏幕取字组合键。

标签栏使用文字和下划线标识当前页面，支持 `Ctrl + Tab` / `Ctrl + Shift + Tab` 切换；焦点在标签上时也可用左右方向键切换。

选择主题或切换窗口半透明时，已打开的窗口会即时预览。点击“确定”保存设置，点击“取消”或关闭设置窗口会恢复原先的外观。“恢复默认”仅重置当前标签页，点击“确定”后生效。管理员启动方式在下次启动时生效，保存后可选择立即重启。输入窗口仍保留翻译服务、音色和语速的快捷切换。

首次使用会显示在线服务选择窗口；完成选择后，后续启动保持静默。

## 配置

首次运行时，源码版和绿色版会在自身所在目录生成 `YiDu.ini`；MSIX 版本则保存在 `%APPDATA%\YiDu\YiDu.ini`：

```ini
[Settings]
Hotkey=^F1
SpeakHotkey=^F2
ScreenTextHotkey=^MButton
SpeechVoice=zh-CN-XiaoyiNeural
SpeechSpeed=1
TranslationService=tencent
RunAsAdmin=0
ShowResultAtMouse=1
ColorTheme=system
WindowTransparency=0
PrivacyChoiceMade=0
OnlineServicesConsent=0
```

| 配置项 | 说明 |
| --- | --- |
| `Hotkey` | 翻译快捷键 |
| `SpeakHotkey` | 朗读快捷键 |
| `ScreenTextHotkey` | 屏幕取字快捷键 |
| `SpeechVoice` | Microsoft Edge 在线语音的音色标识 |
| `SpeechSpeed` | 朗读倍速，可选 `0.75`、`1`、`1.25`、`1.5`、`2`，默认 `1` |
| `TranslationService` | 翻译服务，可选 `tencent`、`youdao`、`google`、`bing`、`mymemory` 或 `uapipro` |
| `RunAsAdmin` | 是否以管理员身份启动，`1` 为开启 |
| `ShowResultAtMouse` | 是否在鼠标指针附近显示结果，`1` 为开启 |
| `ColorTheme` | 窗口主题，可选 `system`、`dark` 或 `light`，默认跟随系统 |
| `WindowTransparency` | 是否启用窗口半透明效果，`1` 为开启，新用户默认关闭，已有设置保留 |
| `PrivacyChoiceMade` | 是否已完成首次在线服务选择，`1` 表示已选择 |
| `OnlineServicesConsent` | 是否允许向所选第三方发送待翻译或朗读文本，`1` 为允许 |

也可手动修改快捷键，配置值使用 AutoHotkey 语法，例如 `^` 表示 `Ctrl`、`+` 表示 `Shift`、`!` 表示 `Alt`、`#` 表示 `Win`。可视化窗口会保留未修改的手动配置。

## 网络与隐私

译读将待翻译文本发送给所选的腾讯、有道、谷歌、必应（Microsoft）、MyMemory（Translated）或 UApiPro，并使用 Microsoft Edge 在线语音服务合成朗读音频。请勿处理不适合上传的敏感内容。

首次运行时，译读会在发送任何文本前征求在线服务授权。你可以在“设置 → 翻译与朗读”中随时撤回或重新给予同意，点击“确定”后生效。撤回会停止正在进行的在线翻译和朗读。

这些在线接口可能随服务方调整而发生变化，稳定性和可用性不由本项目保证。

## 联系与反馈

- 软件作者：zero-ljz（空心）
- 开源仓库：[github.com/zero-ljz/yidu](https://github.com/zero-ljz/yidu)
- 官方网站：[yidu.iapp.run](https://yidu.iapp.run)
- 反馈邮箱：[hi@iapp.run](mailto:hi@iapp.run)

## 许可证

译读主体使用 [MIT License](LICENSE)。语音鉴权模块 [speech/EdgeSpeechToken.ahk](speech/EdgeSpeechToken.ahk) 改编自 [edge-tts](https://github.com/rany2/edge-tts)，使用 LGPL-3.0-only；许可原文见 [第三方许可](third-party/edge-tts-LICENSE.txt) 和 [GPLv3](third-party/GPL-3.0.txt)。

发布包内的 `third-party` 目录包含第三方许可文本。主程序和语音鉴权模块的源码可从 [GitHub 仓库](https://github.com/zero-ljz/yidu) 获取。
