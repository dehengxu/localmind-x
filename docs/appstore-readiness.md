# iOS 上架合规清单（App Store 提审前逐项核对）

> **用途**：TestFlight 内测阶段就要按这份清单自查，正式提审前再逐行过一遍。
> **状态列含义**：
> - ✅ 已满足（代码里能核到证据）
> - ⚠️ 有条件满足 / 需在提审前处理
> - ❌ 未完成
> - ❓ 仓库内无法核实，需要仓库外的信息（App Store Connect 后台、真机实测、托管页面）
> - ➖ 本条款不适用（并写明理由）
>
> **核实基准**：本清单基于本仓库 `main` 分支代码逐条核实，证据列给出 `文件:行号`。
> 与仓库无关的动作（App Store Connect 后台填写、隐私政策托管页、TestFlight 实测）统一标为「仓库外」。

---

## 0. 本轮（W2）落地的合规底座

| 改动 | 文件 | 对应条款 | 为什么 |
| --- | --- | --- | --- |
| 新增隐私清单，声明 4 类 Required Reason API | `ios/Runner/PrivacyInfo.xcprivacy` | 隐私清单（Required Reason API） | 自 2024 年春季起，App Store Connect 对使用 Required Reason API 的 App 强制要求提交 `PrivacyInfo.xcprivacy`，缺失会在上传阶段被拒。 |
| 把隐私清单挂进 Runner target 的 Resources | `ios/Runner.xcodeproj/project.pbxproj:20,73,158,288` | 同上 | 文件必须落在 App bundle 根目录才会被 Apple 的静态分析器读到；只放在磁盘上不进 target 等于没提交。 |
| 删除 `NSAllowsArbitraryLoads`，只留 `NSAllowsLocalNetworking` | `ios/Runner/Info.plist:5-9` | 2.5.2 / ATS | 全局放开明文 HTTP 属于「例外过宽」，审核会追问。App 只需要连局域网里的 Ollama / LM Studio，`NSAllowsLocalNetworking` 恰好覆盖私有网段、`.local` 与无限定主机名，是最小必要例外。 |
| 删除硬编码的 `aps-environment = development` | `ios/Runner/Runner.entitlements:4-5` | 2.5.14 / 描述文件一致性 | 硬编码 `development` 会和发行描述文件里的 `production` 冲突，导致上传签名失败；且本项目没有任何 APNs 代码（仓库内无 `firebase_messaging` / `registerForRemoteNotifications`），该键应由描述文件决定，不需要写死。 |
| 确认 `ITSAppUsesNonExemptEncryption = false` | `ios/Runner/Info.plist:114-115` | 出口合规 | App 只用 HTTPS/TLS 等标准加密，不含非豁免加密功能，声明 `false` 即可跳过逐案评估（ERN）。 |
| 新增「开源许可」页面 | `lib/features/settings/views/open_source_licenses_screen.dart` | 5.2.1 / 4.3 | MIT 义务要求保留上游版权声明；App Review 5.2.1 要求显式呈现归属，fork 必须自证不是抄袭。 |
| 隐私政策入口改为应用内页面 | `lib/features/settings/views/settings_screen.dart:2407` | 5.1.1(ii) | 原来这一项直接跳上游作者的 `momin.pro` 隐私政策——对 fork 来说那是别人的政策，等于本 App 没有隐私政策。 |
| 移除 README 里指向上游 App Store / Play 的下载按钮 | `README.md`、`docs/appstore_download_button.svg` 等 | 5.2.1 / 4.3 | 上架后 README 里的商店链接会直接暴露上游商品页，是 5.2.1（商标 / 复制性名称）最容易被抓的把柄。 |

---

## 1. 逐条核对表

### 1.1 隐私与数据（Guideline 5）

| 条款 | 要求 | 状态 | 证据 | 待办动作 |
| --- | --- | --- | --- | --- |
| 5.1.1(i) | 数据收集与存储 | ✅ | `lib/features/settings/views/privacy_policy_screen.dart`（应用内政策）；数据落地在 ObjectBox / SharedPreferences / 应用支持目录，见 `lib/core/storage/objectbox_store.dart:32`、`lib/core/providers/storage_providers.dart:16` | — |
| 5.1.1(ii) | 提供可访问的隐私政策 URL | ❌ | 应用内页面已就位（`privacy_policy_screen.dart`），入口在 `lib/features/settings/views/settings_screen.dart:2407`；但**托管的隐私政策 URL 还没有**，`privacy_policy_hosted_body` 目前写的是「待上架后回填」 | 仓库外：写一份托管在公网的隐私政策（域名待定），把 URL 填进 App Store Connect 的 *Privacy Policy URL*，并回填 `privacy_policy_screen.dart` 里的链接 |
| 5.1.1(iv) | 位置权限用途说明 | ⚠️ | `ios/Runner/Info.plist:108-113` 有 `NSLocationWhenInUseUsageDescription` 等 3 个键，但 `NSLocationAlwaysUsageDescription` / `NSLocationAlwaysAndWhenInUseUsageDescription` 早已被 iOS 废弃、不会再弹窗 | 删掉这两个废弃键（可选，不删也不拒审），避免审核误以为申请了「始终」定位 |
| 5.1.1(v) | 权限用途说明文案 | ✅ | `ios/Runner/Info.plist:98-101`（麦克风 / 语音识别）、`:96-97`（相册）、`:102-107`（日历）、`:108-113`（定位）、`:94-95`（本地网络）均有具体文案 | — |
| 5.1.1(v) | 账号删除 | ➖ | App 无账号体系、无自建服务器，数据全在本机，无可删除的远端账号 | — |
| 5.1.2(i) | 第三方数据共享需明示披露并取得明示同意 | ⚠️ | **披露文案已有**：`lib/features/servers/views/add_server_screen.dart:712-715` 在填入云端服务商时展示 `ollama_cloud_disclosure` / `requesty_disclosure` / `openrouter_disclosure`；**但只是被动提示，没有「同意」动作** | 仓库外/后续任务：首次向云端服务商发请求前加一个可勾选的明示同意（同意前不发请求），并在 App Store Connect 的 *App Privacy* 里如实申报数据流向 |
| 5.1.2(ii) | 需同意才收集数据 | ➖ | App 自身不收集数据（无自有服务器、无分析 SDK），数据只在用户主动配置云端服务商后才由该服务商处理 | 若后续接入自有统计/代理，必须先加同意流程 |
| 隐私清单 | 提交 `PrivacyInfo.xcprivacy` | ✅ | `ios/Runner/PrivacyInfo.xcprivacy`（已进 Runner target 的 Resources，见 `ios/Runner.xcodeproj/project.pbxproj:20,288`）；`plutil -lint` 通过 | 每次新增依赖后重跑一遍 Required Reason API 复核（见 §3） |

### 1.2 内容与用户（Guideline 4）

| 条款 | 要求 | 状态 | 证据 | 待办动作 |
| --- | --- | --- | --- | --- |
| 4.7.1 | 举报与屏蔽 | ➖ | App 无 UGC、无用户账号、无社交功能；`lib/core/services/review_prompt_service.dart` 里的 `in_app_review` 只是系统评分弹窗，不是内容举报 | 若以后加账号/分享功能，需补举报入口与屏蔽能力 |
| 4.7.5 | 年龄分级 | ❓ | 仓库内无法核实（App Store Connect 年龄分级问卷不在代码里）；应用内已声明不面向 13 岁以下儿童：`privacy_policy_children_body` | 仓库外：填问卷。本 App 不含 UGC、无广告、无购币，预期可评「4+」，但问卷要如实勾选 |
| 4.2.3 | App 体积 / 蜂窝网络下载披露 | ❓ | 模型不是随包分发，而是用户在「本地模型」里按需从 HuggingFace 下载（`lib/features/on_device/`），因此 4.2.3 的「随 App 下载内容」不适用；但**安装包本身**含 llama.cpp XCFramework、sherpa-onnx、MLX 等原生库，实际体积需实测 | 仓库外：真机构建一次量一下 `Runner.app` 体积；体积偏大时在审核备注里说明「模型按需下载、不内置」 |
| 4.3 | 重复应用 | ⚠️ | 本仓库是上游 LocalMind 的 fork：`LICENSE:3`（`Copyright (c) 2026 Abdul Momin Sakib`）保留，归属页 `open_source_licenses_screen.dart` 列出上游 | 仓库外：审核备注里主动说明 fork 关系、MIT 许可与归属页位置；App Store Connect 的**展示名不要**用 "LocalMind"（上游已占用） |

### 1.3 商业与设计（Guideline 2、3）

| 条款 | 要求 | 状态 | 证据 | 待办动作 |
| --- | --- | --- | --- | --- |
| 2.3.1 | 审核备注 | ❌ | 仓库内没有审核备注文档 | 仓库外：写审核备注，覆盖：① 无需 demo 账号；② 端侧推理怎么跑（下模型 → 加载 → 聊天）；③ 云端服务商需要用户自备 API Key；④ 为什么要本地网络权限；⑤ fork 与上游的关系 |
| 2.3.7 | App 名称 / 副标题 | ⚠️ | ASC 里已建的应用记录（app id `6855117154`）当前 name = `LocalMind X`、locale = `zh-Hans`、category = `UTILITIES`、copyright = `2027 Prodbits`、subtitle = `本地大模型 · 离线 AI 助手` | 仓库外：**展示名需要换**——"LocalMind" 已被上游占用。已完成命名检索（10 个候选 + App Store/USPTO/域名三重检索），Top3 = **Xobu 晓步 / Ruvek 睿维 / Runvi 润维**；推荐先用 `Xobu 晓步`（USPTO 存活商标 0、App Store 三区 0 精确同名、`.app`/`.ai` 均未注册）。**展示名可改，bundle id `com.prodbits.apps.LocalLLMX` 与 sku `20270101-LocalMindX` 不可改**——换名只改 ASC 的 name |
| 2.5.1 / 2.5.2 | 不得下载 / 执行代码 | ⚠️ | App 会让用户下载 GGUF / ONNX 模型并用**随包的**推理器（llama.cpp、sherpa-onnx）执行。模型是数据不是代码，但审核可能追问 | 仓库外：审核备注明写「下载的是模型权重数据，由 App 内置的固定推理引擎解析，不下载也不执行任何脚本 / 可执行文件」 |
| 2.5.4 / 2.5.14 | 后台服务与后台模式 | ⚠️ | `ios/Runner/Info.plist:87-91` 声明了 `UIBackgroundModes: [fetch, audio]`；仓库内**没有任何后台 fetch 代码**，`audio` 是 TTS 播放所需 | 删掉 `fetch`（只保留 `audio`），避免「声明了却不用」被追问 |
| 3.1.1 / 3.2.2 | 应用内购买 | ➖ | App 不售卖数字内容，无内购代码 | — |
| 5.2.1 | 商标 / 知识产权归属 | ✅ | 归属页 `open_source_licenses_screen.dart` + `lib/features/settings/data/open_source_licenses.dart`（LocalMind/MIT、llamadart/MIT、llama.cpp/MIT 等 7 项，含版权行与许可证链接）；`LICENSE:3` 保留上游版权声明（**不得删除**） | 上架后把仓库里的 README 徽章换成本项目仓库地址（MIT 署名仍需保留指向上游） |
| 5.2.2.1 | 不得使用他人商标 | ⚠️ | `lib/features/settings/views/settings_screen.dart:486`、`lib/features/sidebar/components/github_repo_card.dart:12`、`lib/core/services/crash_report_service.dart:152-153` 仍指向上游 `github.com/abdulmominsakib/localmind` | 这些是 MIT 署名要求，**保留**；但 App 的「报告问题」按钮现在把用户送进上游仓库的 issue 区，建议在本项目仓库地址确定后改指本项目 |
| 4.8 | 第三方登录 | ➖ | App 无账号体系 | — |

### 1.4 技术配置（不写条款号，但审核会查）

| 项 | 要求 | 状态 | 证据 | 待办动作 |
| --- | --- | --- | --- | --- |
| ATS | 只保留最小必要例外 | ✅ | `ios/Runner/Info.plist:5-9` 只剩 `NSAllowsLocalNetworking = true`；全局 `NSAllowsArbitraryLoads` 已删除 | **行为变化**：用户若把服务端点配成公网地址的 `http://`，系统会直接拦截（这是有意的收紧）；局域网 `192.168.x.x` / `10.x` / `172.16-31.x` / `.local` 仍可用 |
| 出口合规 | `ITSAppUsesNonExemptEncryption` | ✅ | `ios/Runner/Info.plist:114-115` = `false` | App Store Connect 的出口合规问卷选「否 / 仅标准加密」 |
| 推送 | `aps-environment` 不写死 | ✅ | `ios/Runner/Runner.entitlements:4-5` 已清空该键；仓库内无 APNs 代码 | 仓库外：App ID 上的 Push Notifications capability 现在对本 App 无用，可关掉以免审核追问「为什么有推送却不用」 |
| 隐私清单 | Required Reason API 声明 | ✅ | `ios/Runner/PrivacyInfo.xcprivacy`；逐条依据见 §3 | 新增依赖后复核 |
| 文件共享 | `UIFileSharingEnabled` | ⚠️ | `ios/Runner/Info.plist:92-93` 打开后，用户可用「文件」App 直接访问 App 沙盒里的 Documents 目录（含对话导出与模型目录） | 确认这是想要的（方便用户取模型/导出），否则关掉；不影响审核 |
| 最低系统版本 | 描述文件 / 版本号 | ✅ | `ios/Podfile:1`（`platform :ios, '17.6'`）、`pubspec.yaml`（`version: 1.9.1+96`） | 本轮不改 |

---

## 2. 还需要人来做的事（按优先级）

1. **写隐私政策正文并托管**（5.1.1(ii)）——应用内那页只是摘要，App Store Connect 要的是一个公网 URL。
2. **写审核备注**（2.3.1）——本文件 §1.3 的表格可以直接当草稿改。
3. **填 App Store Connect 表单**：App 名称、副标题、年龄分级、App Privacy 数据申报、出口合规问卷。
4. **加云端服务商的明示同意**（5.1.2(i)）——当前只有被动披露文案，没有「同意」动作，App Review 5.1.2(i) 明确要求明示同意。
5. **清理 `UIBackgroundModes` 里的 `fetch`**，并考虑关掉 App ID 上用不到的 Push Notifications capability。
6. **确定本项目的仓库地址**后，把「报告问题」和侧栏 GitHub 卡片指过去（MIT 署名用的上游链接保留）。

---

## 3. 隐私清单声明与代码依据

`ios/Runner/PrivacyInfo.xcprivacy` 里的每一类 API 都能在仓库里找到调用点，不是照模板抄的：

| API 类别 | 理由码 | 仓库里的调用点 |
| --- | --- | --- |
| `NSPrivacyAccessedAPICategoryUserDefaults` | `CA92.1` | `shared_preferences` 全面在用：`lib/core/providers/storage_providers.dart:11`、`lib/core/downloads/download_engine.dart:23`、`lib/core/services/review_prompt_service.dart:44`、`lib/bootstrap/bootstrap_host.dart:72`、`lib/features/on_device/data/imported_gguf_model_repository.dart:214` |
| `NSPrivacyAccessedAPICategoryFileTimestamp` | `C617.1` | `dart:io` 的 `stat()`：`lib/features/on_device/data/on_device_chat_service.dart:958`（`File(path).stat()`）、`lib/features/tts/data/sherpa_bundle_downloader.dart:51`（`FileSystemEntity.typeSync`）；原生侧 `ios/Runner/OsBackgroundDownloadManager.swift:164`（`attributesOfItem`） |
| `NSPrivacyAccessedAPICategoryDiskSpace` | `E174.1` | `lib/core/utils/disk_space.dart:53` 直接 FFI 调 `statvfs` 取剩余空间，下载前在 `lib/core/downloads/download_engine.dart:720` 判断空间是否够 |
| `NSPrivacyAccessedAPICategorySystemBootTime` | `35F9.1` | 计时用途：`lib/features/chat/data/tools/tool_execution_loop.dart:167`、`lib/features/local_api/data/local_api_server.dart:194`、`lib/features/servers/data/server_api_service.dart:56` 的 `Stopwatch`（Dart VM 在 Darwin 上走 `mach_absolute_time`） |

`NSPrivacyTracking = false`、`NSPrivacyTrackingDomains = []`、`NSPrivacyCollectedDataTypes = []`：App 不做追踪、不自建服务、不收集数据（用户主动配置的云端服务商按其自身政策处理数据，那是它们的收集行为，不是本 App 的）。

> **复核命令**
> ```sh
> plutil -lint ios/Runner/PrivacyInfo.xcprivacy
> plutil -lint ios/Runner/Info.plist
> plutil -lint ios/Runner/Runner.entitlements
> ```
> 新增依赖后，重跑一遍 Required Reason API 复核（第三方 SDK 若自带 `PrivacyInfo.xcprivacy`，Xcode 会自动合并；没带的要在本文件里补声明）。

---

## 4. 相关文档

- [`docs/codemagic-testflight.md`](codemagic-testflight.md) —— Codemagic + TestFlight 的构建与 Apple 后台配置
- [`docs/local-api.md`](local-api.md) —— 本地 API（仅 Android，iOS 不启用）
- [`LICENSE`](../LICENSE) —— MIT，上游版权声明**必须保留**
