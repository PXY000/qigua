# Qigua (起卦)

**[English](README.md) | [简体中文](README.zh-CN.md)**

[![Latest release](https://img.shields.io/github/v/release/PXY000/qigua?display_name=tag&sort=semver)](https://github.com/PXY000/qigua/releases/latest)
[![iOS 18+](https://img.shields.io/badge/iOS-18%2B-111111?logo=apple)](https://github.com/PXY000/qigua)
[![Swift 5 / SwiftUI](https://img.shields.io/badge/Swift-5%20%2F%20SwiftUI-F05138?logo=swift&logoColor=white)](https://github.com/PXY000/qigua)
[![Platform: iPhone](https://img.shields.io/badge/Platform-iPhone-555555)](https://github.com/PXY000/qigua)

## Overview

Qigua is a native SwiftUI application for exploring traditional Chinese divination, hexagram casting, and Ziwei chart analysis on iPhone. Calendar conversion, hexagram generation, and chart construction are performed locally by deterministic Swift packages. An optional large language model only rewrites the computed factual packet into more accessible prose.

The app supports current-time casting, manual coin casting, layered readings from Xiaoliuren, Meihua, and Najia, question-aware chart analysis, local records, and configurable OpenAI-compatible providers. It is intended for cultural exploration and structured reflection. Results are not presented as objective predictions and do not replace medical, legal, financial, or other professional advice.

## Features

- **Two casting methods**: generate a reading from the time of casting or complete six manual tosses with three coins.
- **Layered interpretation**: Xiaoliuren describes direction and pace, Meihua describes process and change, and Najia organizes conditions and timing signals. Each method retains its own evidence; the three results are not averaged together.
- **Question-aware Ziwei analysis**: map a question category to a Ziwei palace and present it alongside the natal palace, decadal period, annual layer, and natal or annual transformations.
- **Deterministic local core**: calendar, Xiaoliuren, Meihua, Najia, coin casting, and Ziwei calculations live in three independent Swift packages that can be tested without the UI.
- **Optional AI narrative layer**: use one of several OpenAI-compatible provider presets, streamed responses, and an offline fallback that remains available without a configured model.
- **Local records**: retain readings and questions on the device, mark them as verified or unverified, and review record statistics.
- **Explicit privacy boundary**: birth data is encrypted on-device, API keys are stored in Keychain, and the model receives a minimized factual packet.

## Screenshots

Select an image to open the full-resolution version.

| Cast | Reading | Ziwei chart | Records |
| :---: | :---: | :---: | :---: |
| [![Casting screen](docs/screenshots/overview-cast.png)](docs/screenshots/overview-cast.png) | [![Reading screen](docs/screenshots/overview-reading.png)](docs/screenshots/overview-reading.png) | [![Ziwei chart screen](docs/screenshots/overview-chart.png)](docs/screenshots/overview-chart.png) | [![Reading records screen](docs/screenshots/overview-records.png)](docs/screenshots/overview-records.png) |

<img src="docs/screenshots/demo.gif" alt="Core interaction demo" width="420">

## Architecture

Qigua follows a “compute first, explain second” design. Every fact that determines the hexagram, conclusion, chart, or timing is produced on-device before any narrative layer is invoked.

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

`LifaCore` provides a 1900–2100 lunar calendar table, sexagenary Four Pillars, and solar terms calculated from astronomical methods. `QiguaCore` implements Xiaoliuren, Meihua, and Jing Fang Najia, then organizes their outputs into direction, change, and detail layers. `ZiweiCore` handles natal charts, major and auxiliary stars, decadal periods, and annual layers.

Question-aware analysis maps each question category to a palace, then combines the casting hour's element, the relevant Ziwei palace, and transformation placements into facts that can be inspected individually. The timing layer converts a hexagram's timing branch to day, month, and year anchors before comparing them with the Ziwei decadal and annual layers. This layer performs conversion and presentation; it does not introduce a separate judgment.

AI interpretation is optional. The model cannot change the hexagram, conclusion, or timing signals; it can only turn the factual packet into readable prose. The offline template remains available at all times.

## Requirements

- macOS and Xcode with the iOS 18 SDK.
- XcodeGen 2.x; the project generation flow is validated with XcodeGen 2.46.0.
- An iPhone or iOS Simulator running iOS 18 or later.
- A valid Apple Developer signing configuration for device builds.
- Python 3 only when using the local mock provider.

## Getting Started

### Install from GitHub Releases

Release v1.0.0 provides a simulator bundle and an unsigned IPA:

- [Download the simulator bundle](https://github.com/PXY000/qigua/releases/download/v1.0.0/qigua-iOS-Simulator.app.zip)
- [Download the unsigned IPA](https://github.com/PXY000/qigua/releases/download/v1.0.0/qigua-unsigned.ipa)

### Run in an iOS Simulator

Start an iOS 18 or later simulator from Xcode or Simulator, then unzip and install `起卦.app`:

```bash
unzip qigua-iOS-Simulator.app.zip
xcrun simctl install booted '起卦.app'
xcrun simctl launch booted com.ashy.qigua
```

This bundle is intended for iOS Simulator and cannot be installed directly on a physical iPhone.

### Install the unsigned IPA

The `qigua-unsigned.ipa` asset must be re-signed with the user's own Apple ID using AltStore, Sideloadly, or another self-signing tool before installation. Signing duration and device eligibility depend on the Apple ID and signing tool in use.

### Build from source

```bash
cd App
xcodegen generate
open Qigua.xcodeproj
```

In Xcode, select the `Qigua` target, choose a Team under **Signing & Capabilities**, and set a unique Bundle Identifier. Then run on an installed simulator or a connected iPhone.

To verify an unsigned simulator build from the command line:

```bash
cd App
xcodegen generate
xcodebuild -project Qigua.xcodeproj -scheme Qigua \
  -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath /tmp/qigua-dd CODE_SIGNING_ALLOWED=NO build
```

`App/project.yml` is the source definition for the Xcode project. Run `xcodegen generate` after adding source directories or changing build settings.

## Configuration

### AI interpretation

Configure the provider, Base URL, model, and API key under **Settings > Reading Source**. Provider presets include OpenAI, DeepSeek, Alibaba Cloud Model Studio (DashScope), Kimi, Zhipu GLM, SiliconFlow, and a Custom option for any OpenAI-compatible endpoint.

Requests use the OpenAI-compatible `/chat/completions` path; the app appends it when the Base URL does not already include it. SSE streaming is used when supported, with a whole-response fallback.

- Base URL and model are stored in `UserDefaults`.
- Each provider has a separate Keychain entry; API keys are never stored in `UserDefaults`.
- Generated readings are cached locally by the SHA-256 fingerprint of their factual packet, with a maximum of 60 entries.
- The local offline narrative remains available when no model is configured, the device is offline, or a request fails.

### Privacy note

The factual packet contains the user's question and the locally computed hexagram, conclusion, timing signals, and chart findings. It excludes birth date and time, name, birth profile, record history, and API key. The question itself is sent to the configured model service, so names, contact details, and unnecessary identifiers should not be included in a question.

## Testing and Validation

Each Swift package includes unit tests and a full comparison suite. Reference fixtures are used only to validate behavior and are not bundled with the app.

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

The test and comparison suites include:

- `LifaCore`: 14 unit tests; daily and sub-daily calendar comparisons covering 1,424,401 fields with no differences.
- `QiguaCore`: 25 unit tests; Xiaoliuren, Meihua, and Najia comparisons covering 1,702,320 fields with no differences.
- `ZiweiCore`: 11 unit tests; natal and annual comparisons covering 8,640,000 natal fields and 207,360 annual fields, with no differences.

The App's Xcode scheme includes both unit and UI tests. List available simulators, then run against a chosen simulator UDID:

```bash
cd App
xcodegen generate
xcrun simctl list devices available
xcodebuild -project Qigua.xcodeproj -scheme Qigua \
  -destination 'platform=iOS Simulator,id=<SIMULATOR-UDID>' \
  -derivedDataPath /tmp/qigua-docs-dd test
```

Coverage includes the calendar and rule engines, factual-packet redaction, question-aware chart analysis, timing conversion, AI caching and provider-key isolation, settings navigation, Ziwei chart display, and the manual coin-casting flow.

## Privacy and Security

Chart construction and interpretation run locally, and core features do not require a network connection. Birth profiles are encrypted with AES-GCM in `UserDefaults`, while the encryption key is stored in Keychain. Records and generated-reading caches also remain on the device.

AI requests contain a factual packet that has already been computed locally. Birth date and time, name, birth profile, record history, and API key are not included in the request. The model is instructed only to rewrite prose around those facts and may not alter the hexagram, conclusion, or timing signals.

API keys are stored in separate Keychain entries for each provider using the `AfterFirstUnlockThisDeviceOnly` accessibility level. Base URL and model name are stored in `UserDefaults`.

Qigua presents interpretive material within a traditional cultural framework. It does not provide objective predictions or medical, psychological, legal, financial, or safety advice. Consult a qualified professional for decisions with significant consequences.

## Project Structure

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

## Development

The Xcode project is generated by XcodeGen from `App/project.yml`. The three Swift packages are independent of the UI and can be tested or compared separately.

### Local mock provider

The mock provider exercises the complete “casting → factual packet → model response → reading” path without an external network request:

```bash
python3 tools/dev/mock_llm.py
xcrun simctl launch booted com.ashy.qigua \
  -seedbirth -seedai -autocast -autogenerate
```

The mock service listens on `127.0.0.1:8765` and writes incoming requests to `/tmp/mock-request.json`. Set `-aimodel` to `no-such-model` or `-aikey` to `bad-key` to reproduce model-name and invalid-key errors.

### Debug launch arguments

The following arguments are available in Debug builds for screenshots, UI tests, and request-path inspection:

| Argument | Effect |
| --- | --- |
| `-tab N` | Open a specific bottom tab |
| `-settings interpretation\|rules\|knowledge\|about` | Open a specific settings page |
| `-mode coins` | Start in manual coin-casting mode |
| `-toss N` | Pre-populate N completed coin tosses |
| `-autotoss` | Complete all six tosses and generate a result |
| `-date "YYYY-MM-DD HH:mm"` | Fix the casting timestamp |
| `-seedbirth` / `-clearbirth` | Seed or clear a sample birth profile |
| `-autocast` | Cast immediately from the current app time |
| `-autogenerate` | Request an AI reading after casting |
| `-seedai` | Point the AI provider at the local mock service |
| `-aimodel <name>` / `-aikey <key>` | Override the mock model name or key |
| `-detailtab N` | Open a specific supporting-analysis tab |
| `-scrollto reading.ziwei\|reading.ai\|reading.timing` | Scroll to a specific section after settling |

## Release and Installation Notes

GitHub Release `v1.0.0` contains two assets:

| Asset | SHA-256 | Purpose |
| --- | --- | --- |
| `qigua-iOS-Simulator.app.zip` | `d82c4fdcfa2d2ef32586b5707e9f939d72358166c3c9fc46a087fd06dfbab1eb` | Install in iOS Simulator |
| `qigua-unsigned.ipa` | `9394f1f4e93ee0a43d4a63b9bd4e72d113e10b00bd008bae2da3ad16ec11f878` | Self-sign for installation on iPhone |

The simulator bundle does not require developer signing. The unsigned IPA cannot be installed directly on a non-jailbroken device. No App Store release is published.

## Contributing

Contributions should remain focused and verifiable. Explain the user-visible effect and any impact on deterministic behavior or privacy guarantees, and include unit tests, comparison fixtures, or UI regression coverage where applicable.

Before opening a pull request, run the affected Swift Package tests and `verify.sh`; run the relevant Xcode tests for App changes. The repository provides no formal issue or pull-request templates or contributor agreement, so use the standard GitHub issue and pull-request workflow. For substantial feature or algorithm-definition changes, discuss the approach in an issue first.

## License

The source code in this repository is publicly visible for demonstration and evaluation. No open-source license is declared or granted. Use, modification, or redistribution beyond that evaluation purpose requires written permission from the repository author, [@PXY000](https://github.com/PXY000).
