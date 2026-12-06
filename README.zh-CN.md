# 起卦（Qigua）

**[English](README.md) | [简体中文](README.zh-CN.md)**

[![Latest release](https://img.shields.io/github/v/release/PXY000/qigua?display_name=tag&sort=semver)](https://github.com/PXY000/qigua/releases/latest)
[![iOS 18+](https://img.shields.io/badge/iOS-18%2B-111111?logo=apple)](https://github.com/PXY000/qigua)
[![Swift 5 / SwiftUI](https://img.shields.io/badge/Swift-5%20%2F%20SwiftUI-F05138?logo=swift&logoColor=white)](https://github.com/PXY000/qigua)
[![Platform: iPhone](https://img.shields.io/badge/Platform-iPhone-555555)](https://github.com/PXY000/qigua)

## 概览

起卦是一款使用 SwiftUI 开发的 iPhone 应用，用于探索中国传统术数中的起卦、解卦与紫微命盘。历法换算、卦象生成和命盘排布均由本地确定性算法完成；可选的大语言模型只负责把已经计算好的事实包改写为更易读的文字。

应用支持按时刻起课、三枚铜钱手动摇卦、小六壬／梅花／纳甲分层合断、紫微命卦相参、本地卦例存档，以及可配置的 OpenAI 兼容模型。它面向传统文化体验与个人反思，不将结果表述为客观预测，也不替代医疗、法律、财务或其他专业意见。

## 功能

- **两种起卦方式**：按起卦时刻生成卦象，或使用三枚铜钱完成六次手动摇卦。
- **分层合断**：小六壬用于判断方向与节奏，梅花易数用于呈现过程与变化，纳甲六爻用于整理条件与应期；三法分别给出依据，不做简单平均。
- **命卦相参**：将问题类别映射到紫微十二宫，并结合命宫、大限、流年及生年／流年四化呈现长期时间背景。
- **本地确定性核心**：历法、小六壬、梅花、纳甲、摇卦与紫微排盘由三个独立 Swift Package 实现，可在界面之外单独测试和验证。
- **可选的 AI 文案层**：支持多个 OpenAI 兼容服务预设、流式输出和离线回退；未配置模型时仍可使用本地解读模板。
- **本地记录与核验**：卦例和所问内容保存在本机，可标记为已核验或未核验，并查看记录统计。
- **隐私边界明确**：出生资料加密保存在本机，API Key 存入 Keychain；发送给模型的事实包经过最小化处理。

## 界面

点击图片可查看原始尺寸。

| 起卦 | 解读 | 紫微命盘 | 卦例 |
| :---: | :---: | :---: | :---: |
| [![起卦界面](docs/screenshots/overview-cast.png)](docs/screenshots/overview-cast.png) | [![解读界面](docs/screenshots/overview-reading.png)](docs/screenshots/overview-reading.png) | [![紫微命盘界面](docs/screenshots/overview-chart.png)](docs/screenshots/overview-chart.png) | [![卦例记录界面](docs/screenshots/overview-records.png)](docs/screenshots/overview-records.png) |

<img src="docs/screenshots/demo.gif" alt="起卦核心交互演示" width="420">

## 架构

应用采用“先计算，后表达”的分层设计。所有决定卦象、判语与命盘结构的信息先在设备本地生成，AI 层接收的是已经固定的结果。

```text
SwiftUI App
├── Interface, navigation, local records, settings
├── LifaCore      lunar calendar, solar terms, Four Pillars
├── QiguaCore     Xiaoliuren, Meihua, Najia, coin casting, fusion rules
└── ZiweiCore     natal chart, stars, decadal and annual layers
          │
          ▼
Computed factual packet
          │
          ├── Offline narrative template
          └── Optional OpenAI-compatible provider
```

`LifaCore` 提供 1900–2100 年农历历表、四柱干支和按天文方法推算的二十四节气。`QiguaCore` 负责小六壬、梅花易数与京房纳甲，并按照“势／变／细”的层级整理三法结果。`ZiweiCore` 负责紫微本命盘、主星与辅煞星、大限和流年层。

命卦相参将问题类别、时宫五行、紫微宫位和四化关系组合为可逐项检查的事实。应期层把卦中的应期支换算到日、月、年，再与紫微大限和流年对照；这一层只完成换算与呈现，不另行生成一套判语。

可选择启用 AI 解读。模型无权更改判语、应期或卦象，只负责将事实包组织成白话文本。离线模板始终可用。

## 环境要求

- macOS，以及包含 iOS 18 SDK 的 Xcode。
- XcodeGen 2.x；工程生成流程使用 XcodeGen 2.46.0 验证。
- iOS 18 或更高版本的 iPhone，或对应的 iOS Simulator。
- 构建真机版本需要有效的 Apple Developer 签名配置。
- 仅在使用本地 mock provider 时需要 Python 3。

## 安装与构建

### 从 GitHub Release 安装

v1.0.0 提供模拟器包与未签名 IPA：

- [下载模拟器包](https://github.com/PXY000/qigua/releases/download/v1.0.0/qigua-iOS-Simulator.app.zip)
- [下载未签名 IPA](https://github.com/PXY000/qigua/releases/download/v1.0.0/qigua-unsigned.ipa)

### 在模拟器中运行

先在 Xcode 或 Simulator 中启动一个 iOS 18 或更高版本的模拟器，然后解压并安装 `起卦.app`：

```bash
unzip qigua-iOS-Simulator.app.zip
xcrun simctl install booted '起卦.app'
xcrun simctl launch booted com.ashy.qigua
```

该安装包仅面向 iOS Simulator，不能直接安装到实体 iPhone。

### 安装未签名 IPA

`qigua-unsigned.ipa` 需要先使用 AltStore、Sideloadly 或其他自签工具，以使用者自己的 Apple ID 重新签名，然后安装到符合 iOS 版本要求的设备。签名有效期与可安装设备数量取决于所用 Apple ID 和签名工具。

### 从源码构建

```bash
cd App
xcodegen generate
open Qigua.xcodeproj
```

在 Xcode 中选择 `Qigua` target，于 **Signing & Capabilities** 中设置 Team，并使用唯一的 Bundle Identifier。随后选择已安装的模拟器或已连接的 iPhone 运行。

也可以从命令行生成不签名的模拟器构建，用于验证工程是否可编译：

```bash
cd App
xcodegen generate
xcodebuild -project Qigua.xcodeproj -scheme Qigua \
  -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath /tmp/qigua-dd CODE_SIGNING_ALLOWED=NO build
```

`App/project.yml` 是 Xcode 工程的源描述。新增源码目录或修改构建设置后，应重新运行 `xcodegen generate`。

## 配置

### AI 解读

在应用的“设置 > 解读来源”中配置服务商、Base URL、Model 和 API Key。内置预设包括 OpenAI、DeepSeek、阿里云百炼（DashScope）、Kimi、智谱 GLM、SiliconFlow，以及可填写任意 OpenAI 兼容端点的 Custom。

请求使用 OpenAI 兼容的 `/chat/completions` 路径；如果 Base URL 未包含该路径，应用会自动补全。服务端支持时优先使用 SSE 流式响应，否则回退到整段响应。

- Base URL 与 Model 保存在 `UserDefaults`。
- 每个服务商使用独立的 Keychain 条目，API Key 不写入 `UserDefaults`。
- 解读结果按事实包的 SHA-256 指纹缓存在本机，最多保留 60 条。
- 未配置模型、设备离线或请求失败时，可使用本地离线解读。

### 隐私提示

事实包包含用户输入的问题和本地计算所得的卦象、判语、应期及命盘结论，但不包含出生年月日时、姓名、出生档案、卦例历史或 API Key。所问内容仍会发送给配置的模型服务，因此问题中不应写入姓名、联系方式或其他不必要的身份信息。

## 测试与验证

三个 Swift Package 均提供单元测试和全量对照脚本。对照数据只用于验证实现与参考规范的差异，不进入 App 分发。

```bash
cd Packages/LifaCore
swift test --disable-sandbox
./verify.sh

cd ../QiguaCore
swift test --disable-sandbox
./verify.sh

cd ../ZiweiCore
swift test --disable-sandbox
./verify.sh
```

测试与对照套件包括：

- `LifaCore`：14 项单元测试；历法与参考日期逐日／分时对照，共比对 1,424,401 个字段且无差异。
- `QiguaCore`：25 项单元测试；小六壬、梅花、纳甲与参考数据共比对 1,702,320 个字段且无差异。
- `ZiweiCore`：11 项单元测试；本命盘与流年层合计比对 8,640,000 个本命字段和 207,360 个流年字段，均无差异。

App 的 Xcode scheme 同时包含单元测试与 UI 测试。先列出可用的模拟器，再用其 UDID 运行：

```bash
cd App
xcodegen generate
xcrun simctl list devices available
xcodebuild -project Qigua.xcodeproj -scheme Qigua \
  -destination 'platform=iOS Simulator,id=<SIMULATOR-UDID>' \
  -derivedDataPath /tmp/qigua-docs-dd test
```

测试覆盖历法与规则包、事实包脱敏、命卦相参、应期换算、AI 缓存与服务商 Key 隔离、设置导航、紫微命盘，以及手动摇卦流程。

## 隐私与安全

排盘与判断在设备本地完成，核心功能不依赖网络。出生档案以 AES-GCM 加密后保存在 `UserDefaults`，加密密钥保存在 Keychain；卦例与解读缓存同样保存在本机。

AI 请求发送的是本地已计算完成的事实包。出生年月日时、姓名、出生档案、卦例历史与 API Key 不进入请求。模型只被要求改写承载事实的文字，不允许修改卦象、判语或应期。

API Key 按服务商分别存入 Keychain，使用 `AfterFirstUnlockThisDeviceOnly` 可访问级别。Base URL 与模型名保存在 `UserDefaults`。

本应用呈现的是传统文化框架下的解释性内容。它不提供客观预测，也不构成医疗、心理、法律、财务或安全建议；涉及重大决定时，应咨询具备资质的专业人士。

## 项目结构

```text
qigua/
├── App/
│   ├── project.yml                 XcodeGen project definition
│   ├── Sources/                    SwiftUI views, state, records, AI client
│   ├── Tests/                      App unit tests
│   ├── UITests/                    UI regression tests
│   └── Resources/                  Assets and app icon
├── Packages/
│   ├── LifaCore/                   Calendar and Four Pillars
│   ├── QiguaCore/                  Divination engines and fusion rules
│   └── ZiweiCore/                  Ziwei chart calculations
├── docs/screenshots/               README images and demo
└── tools/
    ├── dev/                        Local mock model service
    └── reference/                  Reference generators and fixtures
```

## 开发

项目由 XcodeGen 根据 `App/project.yml` 生成。三个 Swift Package 与界面解耦，可分别执行测试和对照验证。

### 本地 mock provider

使用 mock provider 可以在不访问外部网络的情况下检查“起卦 → 事实包 → 模型响应 → 解读”的完整链路：

```bash
python3 tools/dev/mock_llm.py
xcrun simctl launch booted com.ashy.qigua \
  -seedbirth -seedai -autocast -autogenerate
```

mock 服务监听 `127.0.0.1:8765`，收到的请求会写入 `/tmp/mock-request.json`。将 `-aimodel` 设为 `no-such-model`，或将 `-aikey` 设为 `bad-key`，可以复现模型名错误与 Key 无效等错误提示。

### Debug 启动参数

以下参数仅在 Debug 构建中生效，主要用于截图、UI 测试和请求链路检查：

| 参数 | 作用 |
| --- | --- |
| `-tab N` | 打开指定底部标签页 |
| `-settings interpretation\|rules\|knowledge\|about` | 打开指定设置子页 |
| `-mode coins` | 直接进入手动摇卦模式 |
| `-toss N` | 预置已完成的摇卦次数 |
| `-autotoss` | 摇满六爻并生成结果 |
| `-date "YYYY-MM-DD HH:mm"` | 固定起课时刻 |
| `-seedbirth` / `-clearbirth` | 写入示例出生档案／清除出生档案 |
| `-autocast` | 启动后自动按时刻起课 |
| `-autogenerate` | 起课后自动请求一次 AI 解读 |
| `-seedai` | 将 AI provider 指向本地 mock 服务 |
| `-aimodel <name>` / `-aikey <key>` | 覆盖 mock 配置中的模型名／Key |
| `-detailtab N` | 打开指定解读依据页 |
| `-scrollto reading.ziwei\|reading.ai\|reading.timing` | 落到结果后滚动至指定区域 |

## 发布与安装说明

GitHub Release `v1.0.0` 包含以下两个附件：

| 附件 | SHA-256 | 用途 |
| --- | --- | --- |
| `qigua-iOS-Simulator.app.zip` | `d82c4fdcfa2d2ef32586b5707e9f939d72358166c3c9fc46a087fd06dfbab1eb` | iOS Simulator 安装 |
| `qigua-unsigned.ipa` | `9394f1f4e93ee0a43d4a63b9bd4e72d113e10b00bd008bae2da3ad16ec11f878` | 自签后安装到 iPhone |

模拟器包无需开发者签名；未签名 IPA 不能直接安装到未越狱设备。项目未发布 App Store 版本。

## 参与开发

欢迎提交范围清晰、可验证的改进。提交变更时，请说明用户可见的影响、涉及的确定性边界或隐私约束，并为相关算法补充单元测试、对照数据或 UI 回归测试。

提交 Pull Request 前，至少运行受影响的 Swift Package 测试与 `verify.sh`；修改 App 时，还应运行对应的 Xcode 测试。仓库尚未提供正式的 Issue／PR 模板或贡献者协议，使用常规 GitHub Issue 与 Pull Request 流程即可。涉及较大范围的功能或算法口径变化时，建议先通过 Issue 说明方案。

## 许可证

本仓库的源码公开展示，供作品展示与评估使用。仓库未声明开源许可证，也未授予开源许可；在评估目的之外使用、修改或再分发，请联系仓库作者 [@PXY000](https://github.com/PXY000) 获得书面许可。
