# 起卦 · iOS App

SwiftUI 原生应用。核心算法全部来自三个本地 Swift 包，App 层只负责界面与交互。

## 跑起来

```bash
cd App
xcodegen generate          # 由 project.yml 生成 Qigua.xcodeproj
open Qigua.xcodeproj       # 在 Xcode 里选模拟器或真机运行
```

命令行编译（不签名，只验证能不能编）：

```bash
xcodebuild -project Qigua.xcodeproj -scheme Qigua \
  -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath /tmp/qigua-dd CODE_SIGNING_ALLOWED=NO build
```

## 装到自己的 iPhone

1. Xcode 打开工程 → 选中 `Qigua` target → **Signing & Capabilities**
2. 勾上 *Automatically manage signing*，Team 选你自己的 Apple ID
   （没有的话：Xcode → Settings → Accounts 登录，免费账号即可）
3. 把 `PRODUCT_BUNDLE_IDENTIFIER` 里的 `com.ashy.qigua` 改成一个**全球唯一**的名字
   （免费账号下重名会签名失败，比如改成 `com.你的名字.qigua`）
4. iPhone 用数据线连上，顶部设备选择里选中它，按 ⌘R
5. 手机上会提示「不受信任的开发者」：设置 → 通用 → VPN 与设备管理 → 信任

免费 Apple ID 签出来的 App **7 天后过期**，每周重连一次 Xcode 重装即可。
想省掉这个麻烦就开 99 美元/年的开发者账号，能用 TestFlight（一个构建管 90 天）。

> 注意：`project.yml` 是工程的唯一真相。改了源文件不用动工程（XcodeGen 用目录扫描），
> 但**新增目录或改构建设置后要重新 `xcodegen generate`**。

## 目录

```
App/
├── project.yml              工程描述（XcodeGen）
├── Resources/               Info.plist 属性、Assets
└── Sources/
    ├── QiguaApp.swift       入口
    ├── AppState.swift       状态 · 起课流程 · 卦例存档
    ├── Theme.swift          中国风配色 · 液态玻璃封装
    ├── Narrative.swift      白话解读（离线模板；接模型后仍走同一份事实包）
    ├── AI/
    │   ├── AIModel.swift         服务商预设 · Key 分槽存钥匙串（不进 UserDefaults）
    │   ├── Interpreter.swift     请求与 SSE 流式解析 · 故障分类
    │   ├── FactPack.swift        事实包（卦象 + 命盘结论，不含生辰）
    │   └── AIReadingStore.swift  解读按事实包指纹缓存在本机
    ├── Views/
    │   ├── RootView.swift        底部导航（原生 TabView 玻璃条）
    │   ├── CastView.swift        起课（时刻起课 / 手动摇卦）
    │   ├── ReadingView.swift     结论 · 说人话 · 三法依据
    │   ├── RecordsView.swift     卦例档案与验课统计
    │   ├── ChartView.swift       紫微命盘
    │   └── SettingsView.swift    目录页 + 四个子页（解读来源 / 起课规则 / 断语知识库 / 关于）
    └── Components/
        ├── PalaceRing.swift      掌诀盘（六宫 / 九宫通用）
        ├── CoinBoard.swift       手动摇卦盘（三枚铜钱 · 六爻）
        └── YaoLine.swift         单爻画法 + 六爻卦象图
```

## 已实现

- **起课**：取按下那一刻，四柱与农历实时显示。首页保持克制——时刻卡、所问、类别、一个按钮；
  **六宫盘不常驻**，只在按下起课那一刻出现，按「月 → 日 → 时」逐步落定后退场，结果自动进入视野。
  空出的位置放了「静心，默念所问之事」的呼吸圈 —— 起课本就先要静下来
- **手动摇卦**（与时刻起课并列，首页顶部切换）：
  - **三枚铜钱掷六次**，自初爻起，掷满六爻自动落卦。一颗铜钱正面记背、反面记字，
    背数决定爻值：三背 9 老阳（重）· 两背 8 少阴（拆）· 一背 7 少阳（单）· 无背 6 老阴（交），
    概率 1/8 · 3/8 · 3/8 · 1/8 —— 与大衍筮法十八变的四象同分布
  - **起卦之时按第一爻定格**：第一爻一落，四柱、六神、旬空就不再随墙上时钟走
  - 六爻槽位自下而上排列（初 → 上），当前该摇的一爻高亮；可撤销一爻、可整盘重摇
  - 摇满 6 爻后仍按「月 → 日 → 时」数宫定势；**卦由手摇定，势仍以起卦之时数宫**
- **一事不二占**（两道闸）：
  1. **冷却**：两课之间至少隔 60 秒，按钮显示倒计时，到点自动恢复
  2. **同卦不重占**：同一个时辰里，同一个问题不能再起 —— 同一时辰起出来的卦本来就一样
- **三法合断**：结论卡（时宫 / 天地人三宫 / 势变细三层）+ 白话解读 + 可切换的三法依据
- **小六壬九宫**：默认走九宫完整版（大安 留连 速喜 赤口 小吉 空亡 病符 桃花 天德），
  设置里可切回六宫通行本；每条卦例记下当时的规则集，切换不影响旧卦例
- **梅花卦象**：本卦 / 互卦 / 变卦六爻图，动爻标红；多爻动按「动爻多者为用」取体用
- **摇卦核对**：手摇的课在梅花页排出六爻钱面（初 → 上），动爻标红，可逐爻回查
- **六十四卦经文**：梅花页随本卦给出卦辞、象传与断事要诀，动爻所变之卦另附卦辞
- **纳甲排盘**：六神 / 六亲 / 地支 / 世应 / 空亡 / 动爻与变爻
- **卦例档案**：每课连时刻、所问、三宫、结论、应期一起存档，可标记应验/未应验，自动统计应验率
- **导航**：用系统原生 `TabView`（iOS 26 的液态玻璃 Tab Bar），切换时是系统自己的玻璃动效；
  明确设成 `.tabBarMinimizeBehavior(.never)`，让三个页签始终带文字展开，不被滚动收起
- **大模型解读（自带 Key）**：设置 → 解读来源里填服务商的接口地址、模型名与 API Key，
  模型只把本机算好的结论写成白话，不改吉凶、不改应期。
  - **命与卦揉在一起**：事实包带一组「命卦相参」（落位 · 五行 · 四化 + 合成口径），
    提示词要求模型在同一段里把卦的判语和命盘的落点合起来讲，不许前半段只说卦、后半段只说命盘
  - **流式输出**：边收边写，读的时候字是一个个落下来的；服务商不认 `stream` 就自动退回整段返回
  - **本机缓存**：解读按**事实包指纹**存在本机，同一课重看直接读回，不再烧第二次 token；
    补了生辰、换了起课规则或换了问法，事实包变了才重新生成
  - **Key 安全**：API Key 只进钥匙串、按服务商分槽存；切服务商不会把上一家的 Key 带过去，
    UserDefaults 里只有地址和模型名
  - **故障分类**：Key 无效、余额不足、被限流、模型名不对、地址不对、断网分别给可操作的提示，
    不把服务端原文直接甩给用户

## 未实现

- **命卦相参**：八字喜用神 + 紫微宫位底色尚未接入（ZiweiCore 已就绪，缺「四柱 → 喜用神」那一层）
- **设置项可交互**：规则面板目前是只读展示
- 分享长图

## 授权与来源

**App 内的全部推演算法都是独立实现，没有引入任何第三方代码。** 这一点写在「设置 → 关于」里对用户可见。

- **历法**：农历采用通行的 1900–2100 历表；二十四节气由太阳视黄经推算（VSOP87 截断级数，Meeus《Astronomical Algorithms》所述方法）；ΔT 采用 Espenak & Meeus 分段多项式
- **术数**：小六壬掌诀、梅花体用、京房纳甲均据传统典籍与口诀整理，属公有领域；九宫掌诀的具体规则由使用者本人提供
- **三钱摇卦**：三枚铜钱的爻值口径属传统公有领域（与大衍筮法同分布），实现为自写
- **紫微斗数**：三合派口径，参照倪海厦先生《天纪》所述体系 —— 仅为流派说明，**未收录其讲义原文**，与权利人无隶属或授权关系

> 姓名写法：**倪海厦**（不是「倪海夏」）。那个 GitHub 仓库里有把名字写成「倪海夏」的地方，引用时注意别跟着写错。
- **开发期对照基准**（只用来核对口径，代码未进入 App，也不随应用分发）：
  - `6tail/lunar-javascript`（MIT）—— 历法对照
  - `kentang2017/ichingshifa`（MIT）—— 大衍筮法十八变，用来核对三钱法的四象分布
  - `sylarlong/iztro`（MIT）—— 紫微排盘口径
  - `Brhiza/mingyu`（AGPL-3.0）—— 只读过它的六爻/摇卦设计，**未取用其任何代码**（AGPL 与闭源分发不兼容）

### 以后要留意的地方

若日后接入外部内容库，需分清**代码许可**与**内容版权**：

- 倪海厦先生的天纪/人纪讲义、录音与书籍受版权保护，不能整段援引；即使某个仓库以 MIT 发布代码，其中的讲义转述也可能构成演绎作品
- 引用古籍原文（《火珠林》《梅花易数》《京房易传》等）没有这个问题，属公有领域

## App 图标

设计取**太极**。图标是 **`.icon` 多层格式**（Xcode 26 / Icon Composer），
放在 `App/Resources/AppIcon.icon/`：

```
AppIcon.icon/
├── icon.json          图层与效果（深浅色、着色版由系统按图层自动推导）
└── Assets/
    ├── 01-background.png   背景层：纸白铺满
    └── 02-taiji.png        太极层：四周透明
```

`icon.json` 里只有两个组：**太极组在前（在前＝在上）**、背景组在后；
太极组开了轻微投影与透明，这样在 iOS 26 上有层次。

**图层图片是代码画的，可复现**：

```bash
swift tools/icons/make-icons.swift App/IconDrafts   # 出方案草案供挑选
swift tools/icons/make-appicon.swift                # 重画图层，直接写进 .icon
```

> 两个坑：
> 1. **图层顺序是「前＝在上」**。一开始我把背景放前面，结果整个图标只剩一块底色。
> 2. `.icon` 要写进 `project.yml` 的 **`sources`**，不是 `resources` —— XcodeGen 没有 `resources` 这个键，
>    写错了会静默忽略，图标不进包也不报错。

> 为什么不用 AI 生图：图标要缩到 60×60 显示，太极的 S 曲线是精确几何，
> 生成模型会画歪。用代码画，几何精确、可复现、改一个参数就能重新生成。

## 界面截图怎么复现

`#if DEBUG` 下提供一组启动参数，方便自动化截图与核对：

```bash
xcrun simctl launch booted com.ashy.qigua -autocast      # 启动即起一课
xcrun simctl launch booted com.ashy.qigua -mode coins    # 直接进摇卦页
xcrun simctl launch booted com.ashy.qigua -mode coins -toss 3   # 预置已摇三爻
xcrun simctl launch booted com.ashy.qigua -autotoss      # 摇满六爻并落卦
xcrun simctl launch booted com.ashy.qigua -tab 2         # 直接打开设置页
xcrun simctl launch booted com.ashy.qigua -tab 2 -settings rules   # 直接打开某个设置子页
xcrun simctl launch booted com.ashy.qigua -autocast -detailtab 1   # 结论页直接切到梅花
xcrun simctl launch booted com.ashy.qigua -seedbirth -autocast -date "2026-10-04 14:50"  # 钉住起课时刻，复现同一课
xcrun simctl launch booted com.ashy.qigua -autocast -scrollto reading.timing   # 落定后直接滚到应期卡
xcrun simctl launch booted com.ashy.qigua -tab 3 -settings interpretation      # 直接进「解读来源」
xcrun simctl launch booted com.ashy.qigua -seedai -aimodel no-such-model       # 复现「模型名不对」
xcrun simctl launch booted com.ashy.qigua -seedai -aikey bad-key               # 复现「Key 无效」
```

`-settings` 后接 `interpretation` / `rules` / `knowledge` / `about` 之一。

## UI 回归测试

四组 UI 测试（会真的启动模拟器去点击）：

```bash
xcodebuild test -project Qigua.xcodeproj -scheme Qigua \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro Max'

# 只跑摇卦这组
xcodebuild test -project Qigua.xcodeproj -scheme Qigua \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro Max' \
  -only-testing:QiguaUITests/CoinsCastTests
```

`CoinsCastTests`（摇卦，2 条）：摇满六爻自动落卦并出结论 · 卦例里留下「手摇」 ·
摇两爻撤销回到第二爻且不落卦。

`SettingsNavigationTests`（设置页目录 / 返回，3 条）：

1. 依次进入四个子页，每次都用返回按钮回到目录
2. 连续两次进入同一个子页
3. 进子页 → 返回 → 切到别的页签 → 切回来，仍在目录页

> 之所以专门加这组测试：之前只用「直接改导航数组」的方式验证过，**绕过了真实点击**，
> 结果漏掉了一个真问题 —— 目录行的可点区域只有文字那一条（35pt），
> 而卡片视觉高度是 68pt，点在卡片上下边缘没反应，看起来就像返回逻辑坏了。
> 修法是给行加 `.contentShape`，让整块卡片可点。

`ChartTabTests`（命盘页，2 条）：没生辰时给录入入口 · 有生辰时出盘且起课解读带上命卦相参。

`AIKeySettingsTests`（解读来源，2 条）：Key 能在明文与密文间来回切 ·
换服务商不会把上一家的 Key 留在框里。

> 摇卦那组同样抓到过真问题：铜钱摇得好看、爻位也预置得对（`-toss 3` 截图里一切正常），
> 但**真按按钮一爻都摇不出来** —— 界面先置 `tossing = true` 再去调 `tossOne()`，
> 而 `tossOne()` 又用 `canToss`（含 `!tossing`）当闸门，两个判断叠在一起谁也过不去。
> 只有真点按钮才会碰到，靠截图核对永远发现不了。
