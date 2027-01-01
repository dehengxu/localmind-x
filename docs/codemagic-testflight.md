# LocalMind X → Codemagic CI + TestFlight 部署指引

> 本仓库已带 `codemagic.yaml`（workflow：`ios-testflight` 签名上传 + `ios-build-check` 只编译验证），
> 本文是把它跑通需要做的
> Apple 侧 + Codemagic 侧手动配置。**重要**：本仓库 fork 自 `abdulmominsakib/localmind`，
> 原 Bundle ID `pro.momin.localmind` 和原 DEVELOPMENT_TEAM `TZX5LG7ZW5` 均属原作者，本项目已改为
> Bundle ID `com.prodbits.apps.LocalLLMX`、Team ID `375GT6S3QN`（见 3.4）。
> App ID `com.prodbits.apps.LocalLLMX` 已在 Apple Developer 后台注册，并已启用
> Push Notifications capability。
> **当前状态（2027-01-01 实测）**：
> - **App Store Connect 应用记录已建好**：app id `6855117154`，name `LocalMind X`，
>   bundleId `com.prodbits.apps.LocalLLMX`，sku `20270101-LocalMindX`，primaryLocale `zh-Hans`，
>   平台 iOS、用户访问权限「完全访问权限」。上传 TestFlight 的最后一个阻塞点已解除。
> - **TestFlight 上传已跑通**（2027-01-01）：Codemagic 构建 `6b37af0e3663b079435c05be`（main，
>   workflow `ios-testflight`）全部步骤 success，ipa `localmind.ipa` 上传成功
>   （`UPLOAD SUCCEEDED with no errors`，Delivery UUID `d6b692b5-adc1-4ad6-8244-302486279d23`）；
>   ASC 侧 preReleaseVersion `7aaa616a-b92c-46be-b649-a8ab7b1d28b9`（iOS，version 1.9.1），
>   构建 id `d6b692b5-adc1-4ad6-8244-302486279d23`，version 15，processingState `VALID`。
> - 发布证书与 app_store 描述文件也已就绪（证书 `Apple Distribution: Deheng Xu`，两张，分别到
>   2027-10-13 / 2028-01-01；profile `33Z2NYLTLR` "LocalMind X ios_app_store 1798803281"，
>   ACTIVE，有效期到 2028-01-01）。
> - iOS 编译错误已全部修掉，`flutter build ipa` 现在能产出 ipa（69.0MB）。
> - **两件事必须分清**：描述文件（profiles）可以由 CI 里的 `fetch-signing-files --create` 自动建，
>   但 **ASC 应用记录（apps）建不了** —— ASC 公开 API 的 apps 资源不允许 CREATE
>   （`POST /v1/apps` → 403 `The resource apps does not allow CREATE`），只能人工在 ASC 网页端建。
>   **判断阻塞点要看 apps 记录，不要看 profiles**（见 2.3）。
> 签名走 Codemagic 官方 **alternative code signing methods**：构建脚本里用
> `app-store-connect fetch-signing-files --create` 从 Apple 侧取/建发布证书与 App Store
> 描述文件，再用 `xcode-project use-profiles` 写入工程签名设置；**不需要**往 Codemagic
> 控制台的 Code signing identities 里手动上传证书/描述文件（详见 3.5 / 3.6）。

## 一、前置条件

| 条件 | 说明 |
| --- | --- |
| **Apple Developer Program 付费账号**（$99/年） | TestFlight 发布的硬性要求；免费账号只能真机调试，不能上传 TestFlight |
| App Store Connect 访问权限 | 上面账号自带；**但只能人工在网页端建应用记录**，CI 建不了（见 2.3） |
| **ASC 里的应用记录（apps）** | bundle id = `com.prodbits.apps.LocalLLMX` 的记录必须存在，否则上传 TestFlight 必失败；已于 2027-01-01 建好（app id `6855117154`，见 2.3） |
| GitHub 账号（dehengxu） | Codemagic 用 GitHub OAuth 连仓库 |
| Codemagic 账号 | [codemagic.io](https://codemagic.io) 注册，无付费墙，按构建分钟计费 |
| **Codemagic 应用的 watched branches** | **必做项**：变量组 `app_store` 的签名凭据只注入 watched branches 里的分支，漏配会在签名阶段报 `Cannot save Signing Certificates without certificate private key`（见 3.3） |

计费参考：macOS M 系列实例约 $0.015–0.04/分钟，一次 iOS 构建约 20–40 分钟（≈ $0.5–1.5）。
免费额度是否覆盖 macOS 机型以 [codemagic.io/pricing](https://codemagic.io/pricing) 实际显示为准。

## 二、Apple Developer / App Store Connect 准备

### 2.1 注册 App ID（Bundle ID）

[developer.apple.com → Certificates, Identifiers & Profiles](https://developer.apple.com/account/resources/identifiers/list/bundleId) → Identifiers → 「+」：

- Type 选 **App IDs → App**
- Description：`LocalMind X`
- Bundle ID：**Explicit**，填 `com.prodbits.apps.LocalLLMX`
- Capabilities 勾选 **Push Notifications**（Info.plist 有 `aps-environment`，不勾首次签名导出会报错）

> 本项目的 App ID `com.prodbits.apps.LocalLLMX` 已在 Apple Developer 后台注册好，并已启用
> Push Notifications capability；所属 Team ID 为 `375GT6S3QN`。

### 2.2 生成 App Store Connect API Key

[appstoreconnect.com → Users and Access → Integrations](https://appstoreconnect.apple.com/access/integrations/api) → **Team Keys** → 「+」：

- 名称：`codemagic-ci`；角色选 **App Manager**（签名 + 上传必需）
- 生成后**立即下载 .p8 文件**（只能下载一次），并记下两个 ID：
  - **Key ID**（10 位）
  - **Issuer ID**（页面顶部，UUID 格式）

### 2.3 创建应用记录

[App Store Connect → Apps](https://appstoreconnect.apple.com/apps) → 「+」→ New App：

- Name：**LocalMind X**（全球唯一；`LocalMind` 已被原作者占用）
- Language：Simplified Chinese
- Bundle ID：选 2.1 注册的 `com.prodbits.apps.LocalLLMX`
- SKU：`localmind-x`

> TestFlight 构建会挂在这条记录下；后续正式上架也复用它。名称、图标、截图等可以之后再补，
> 但 **TestFlight 对外测试需要填完隐私政策等信息**；仅内部测试不强制。

> **已就位（2027-01-01，ASC API 核）**：app id `6855117154`，name `LocalMind X`，
> bundleId `com.prodbits.apps.LocalLLMX`，sku `20270101-LocalMindX`，primaryLocale `zh-Hans`，
> 平台 iOS、用户访问权限「完全访问权限」。

#### 2.3.1 应用记录只能人工建，CI 建不了

ASC 的**公开 API（`api.appstoreconnect.apple.com/v1`）里 apps 资源不允许 CREATE**：

```
POST /v1/apps
→ 403 The resource apps does not allow CREATE
```

也就是说 **CI 无法自动创建应用记录**，只能由 Account Holder 在 ASC 网页端（2.3 的那几个字段）
手工建。推论：

- **一旦 bundle id 变了，必须先人工建对应的应用记录，CI 才能跑通。**
  换 bundle id 时顺序是：① 开发者后台注册 App ID → ② ASC 网页端建应用记录 →
  ③ Codemagic 侧改 `BUNDLE_ID` / `BUNDLE_ID_OVERRIDE`（见 7.5）→ ④ 跑 `ios-testflight`。
  漏掉 ② 就会卡在上传阶段。
- 描述文件（profiles）可以由 CI 自动建，**但那不代表应用记录存在**（见下）。

#### 2.3.2 「描述文件存在 ≠ 应用记录存在」

Codemagic 的 `app-store-connect fetch-signing-files --create` 能为**还没在 ASC 建应用记录**的
bundle id 拉/建出 `IOS_APP_STORE` 描述文件 —— 本项目就踩过这个坑：
签名、导出、编译、ipa 全部成功，描述文件也取到了
（`LocalMind X ios_app_store 1798803281`，ACTIVE，有效期到 2028-01-01），
但上传阶段照样失败：

```
Unable to find Apple ID for Bundle ID 'com.prodbits.apps.LocalLLMX' on platform 'iOS App'.
Either create this app in App Store Connect first, or provide the Apple ID directly with --apple-id <id>. (19)
```

**所以判断阻塞点要看 `apps` 记录，不要看 `profiles`**：

```sh
# 正确的自查方式：查 apps（应用记录）
curl -s -H "Authorization: Bearer $ASC_TOKEN" \
  "https://api.appstoreconnect.apple.com/v1/apps?filter[bundleId]=com.prodbits.apps.LocalLLMX"
# 期望：返回 1 条（app id / name / sku）。返回 0 条 = 应用记录缺失 = 上传必然失败。
```

查 `profiles` 只能说明「签名材料齐了」，说明不了「能不能上传」。

### 2.4 创建内部测试组

[App Store Connect → Users and Access → Users](https://appstoreconnect.apple.com/access/users) 里把要测试的 Apple ID 加为 App Manager / Developer；
然后 [TestFlight → LocalMind X](https://appstoreconnect.apple.com/testflight) → 「+」添加 **Internal Testing** 分组。

> 内部测试组构建**无需 Beta App Review**，上传处理完即可安装；外部测试组才需要审核。

**当前已建好的组（2027-01-01）**：

| 项 | 值 |
| --- | --- |
| 组名 | `内部测试` |
| betaGroup id | `3b9ff429-e01f-4218-b741-043a9ad8424a` |
| 公共链接 | `https://testflight.apple.com/join/NRg5rWbW`（上限 100 人） |
| 组内构建 | `f7a40abb-194b-4ee3-a1ea-3be5c062a8c8`（version 17，`VALID`）、`d6b692b5-adc1-4ad6-8244-302486279d23`（version 15，`VALID`） |

> **建组时不必手点「添加构建」**：Codemagic 的 App Manager 集成上传成功后，可以在
> TestFlight 页面把该构建指派到组；或者用 App Store Connect 的内部 API 直接关联：
> `POST /iris/v1/betaGroups/{gid}/relationships/builds`，
> body 必须是**数组** `{"data":[{"type":"builds","id":"{buildId}"}]}`，成功返回 **204**（无响应体）。
> 开公共链接：`PATCH /iris/v1/betaGroups/{gid}`，
> body `{"data":{"type":"betaGroups","id":"{gid}","attributes":{"publicLinkEnabled":true,"publicLinkLimit":100}}}`。
> 注意 `hasAccessToAllBuilds` 不能出现在 PATCH 里（会 409）。

## 三、Codemagic 配置

本项目的签名走 Codemagic 官方文档里的 **alternative code signing methods**，**不再使用**
`environment.ios_signing`。原因：`ios_signing` 是按 `distribution_type` +
`bundle_identifier` 去 Codemagic 控制台的 **Code signing identities**（手动上传的证书/描述文件）
里取文件，取不到会在构建初始化阶段直接失败：

```
No matching profiles found for bundle identifier "com.prodbits.apps.LocalLLMX" and distribution type "app_store"
```

改成在构建脚本里用 CLI 直接从 Apple 侧取/建证书与描述文件，见 3.5 / 3.6。

### 3.1 注册并连接仓库

1. 打开 [codemagic.io](https://codemagic.io) → **Sign up with GitHub**（用 dehengxu 账号授权，省去配 SSH key）。
2. 登录后 Add application → 选 `dehengxu/localmind-x` → 项目类型选 **Flutter App**。

### 3.2 添加 App Store Connect 集成

右上角头像 → **Teams → Integrations → App Store Connect**（Developer Portal 部分）：

- Issuer ID：2.2 的 Issuer ID
- Key ID：2.2 的 Key ID（当前账号这把 key 的 Key ID 是 **`T68YDSF4ZT`**）
- 上传 `.p8` 私钥文件
- **集成名称就是 `App Manager`** —— 这就是 Codemagic 账号里 App Store Connect 集成
  的真实名称，与 `codemagic.yaml` 里 `integrations.app_store_connect:` 的值一致，
  CI 靠这个名字引用。
- ASC Key 自身的**名称只是显示名**（`codemagic-ci` 或别的都行），CI 不依赖它；
  真正必须对上的是**集成名称 `App Manager`** 和 Key ID `T68YDSF4ZT`。

### 3.3 选择 workflow（yaml 模式）+ 配置 watched branches（必做）

添加应用时或应用设置里：勾选 **List user workflows / based on codemagic.yaml** → 选中
`ios-testflight` 与 `ios-build-check`。
构建触发已配置为「`ios-testflight` 跟着 main 的 push、`ios-build-check` 跟着 `ci/**` 分支的 push」，
两条都可随时在应用页手动 **Start build**（选 workflow + 分支）。

**必做：把要跑构建的分支加进应用的 watched branches（分支过滤）。**

- 位置：codemagic.io → 应用 `localmind-x` → **Triggers**（触发）标签页 →
  **Watched branches / 关注的分支** 输入框（部分版本叫 **Build triggers**）→
  填 `main`（跑 `ios-testflight` 必需）和 `ci/**`（跑 `ios-build-check` 必需）。
  截图位置：`docs/images/codemagic-watched-branches.png`（待补）。
- **为什么是必做而不是可选项（2027-01-01 实测）**：**变量组 `app_store` 里的签名凭据
  （`APP_STORE_CONNECT_*`、`CERTIFICATE_PRIVATE_KEY`）只会注入到 watched branches 里分支的构建。**
  在没被 watch 的 `ci/w1-build-check` 上跑 `ios-testflight`，签名步骤直接失败：

  ```
  Cannot save Signing Certificates without certificate private key
  Step 7 script `Fetch signing files` exited with status code 1
  ```

  同样的 workflow 在 `main`（已 watch）上跑则一路正常，直到上传阶段。
  所以：**要跑 `ios-testflight` 的分支必须在 watched branches 里**，
  否则即使 ASC 应用记录、证书、描述文件都齐了也过不了签名这一步。
  （`ios-build-check` 不引用 `app_store` 变量组，不受这条影响。）
- **watched branches 与 `codemagic.yaml` 是两件事，别混**：
  `codemagic.yaml` 的 `triggering.branch_patterns` 管的是「哪些分支**归属哪个 workflow**」；
  控制台的 watched branches 管的是「哪些分支**允许触发构建**、以及**变量组凭据注入给谁**」。
  只改 yaml 不改控制台，push 过去不会自动起构建。
- 实在不想在控制台逐个加分支时，可以在应用页手动 **Start build**（或走 Builds API）跑同一条工作流，
  但**手动构建同样受 watched branches 限制** —— 变量组凭据照样按分支注入，
  非 watched 分支会报上面那个 `Cannot save Signing Certificates without certificate private key`。

### 3.4 配置 Team ID 环境变量（关键）

仓库 `ios/Runner.xcodeproj/project.pbxproj` 里的 3 处 `DEVELOPMENT_TEAM` 已改为
`375GT6S3QN`，CI 仍会在构建前用环境变量覆盖它（双保险）。应用设置 →
**Environment variables** 添加：

| Key | Value | 备注 |
| --- | --- | --- |
| `XCODE_TEAM_ID` | `375GT6S3QN` | 本项目 Apple Team ID（与 2MobileScreen 同一开发者账号），在 [developer.apple.com/account](https://developer.apple.com/account) Membership details 页查看 |

> 换用别的开发者账号时，把 pbxproj 的 3 处 `DEVELOPMENT_TEAM = 375GT6S3QN` 与这里的
> `XCODE_TEAM_ID` 一起改掉，本地 Xcode 构建与 CI 签名才会一致。

### 3.5 配置变量组 `app_store`（签名凭据）

`codemagic.yaml` 里 `environment.groups: [app_store]` 引用的是 Codemagic 账号下的
**团队变量组** `app_store`，里面放 App Store Connect 的凭据环境变量：

| Key | 说明 |
| --- | --- |
| `APP_STORE_CONNECT_KEY_ID` | ASC API Key ID（当前账号是 `T68YDSF4ZT`） |
| `APP_STORE_CONNECT_ISSUER_ID` | ASC Issuer ID |
| `APP_STORE_CONNECT_API_KEY` | `.p8` 私钥内容（整段 PEM） |
| `CERTIFICATE_PRIVATE_KEY` | 发布证书的 RSA 私钥（PEM，`-----BEGIN RSA PRIVATE KEY-----` 开头）；缺它时 `keychain add-certificates` 会报「找不到证书私钥」，需要补一个 |

> 这组变量既被 `app-store-connect fetch-signing-files --create` 用来去 Apple 侧
> 取/建发布证书与 App Store 描述文件（App ID `com.prodbits.apps.LocalLLMX`），
> 也提供 `keychain add-certificates` 装进 keychain 所需的私钥。

### 3.6 启动第一次构建

Start build → 选 `main` 分支 + `ios-testflight` workflow。流水线依次执行：

1. 覆盖 `DEVELOPMENT_TEAM`（`XCODE_TEAM_ID` = `375GT6S3QN`）
2. `flutter pub get`
3. `Resolve bundle id` —— 解析生效的 Bundle ID（`BUNDLE_ID_OVERRIDE` > `BUNDLE_ID` > 默认值），
   写进 `CM_ENV` 供后续步骤使用，见 7.5
4. `keychain initialize` —— 初始化用于签名的 keychain
5. `app-store-connect fetch-signing-files "$BUNDLE_ID" --type IOS_APP_STORE --create`
   —— 从 Apple 取/建发布证书与 App Store 描述文件（首次会自动创建）
6. `keychain add-certificates` —— 把证书与私钥装进 keychain
7. `xcode-project use-profiles --export-options-plist ...` —— 写入工程签名设置，
   并生成 export options plist 供 `flutter build ipa` 使用
8. `flutter build ipa`（构建号取 Codemagic 自增的 `PROJECT_BUILD_NUMBER`，
   保证 TestFlight 要求的 CFBundleVersion 递增）
9. 上传 App Store Connect → 自动提交到 TestFlight 的 `Internal Testers` 组

> 上传这一步需要 **ASC 里已存在对应 bundle id 的应用记录**，否则报
> `Unable to find Apple ID for Bundle ID '...' ... Either create this app in App Store Connect first`
> （原文见 7.2）。

## 四、验证

1. Codemagic 构建日志全绿，结尾出现 TestFlight 提交成功提示。
2. App Store Connect → TestFlight → 该 build 处理完成（约 5–15 分钟，状态变 **Ready to Test**）。
3. iPhone 装 TestFlight App → 登录已加入 `Internal Testers` 的 Apple ID → LocalMind X 出现 → Install。

> **实测结果（2027-01-01）**：上面三步已全部走通 ——
> 构建 `6b37af0e3663b079435c05be`（main）状态 `finished`，全部步骤 success，
> 上传日志 `UPLOAD SUCCEEDED with no errors`；ASC 侧构建 id
> `d6b692b5-adc1-4ad6-8244-302486279d23`，version 15，processingState `VALID`。

## 五、注意事项

- **推送通知**：App ID 开了 Push Notifications capability 即可上传安装；真机收推送还需要在
  Developer Portal 生成 APNs Key 并配到服务端，TestFlight 本身不校验。
- **构建号冲突**：重复上传相同 build 号会被拒；本项目用 `PROJECT_BUILD_NUMBER` 自动递增避免。
- **手动触发新版本**：改版本号只需改 `pubspec.yaml` 的 `version: 1.9.1+96`（+ 后的 build 号在 CI 被覆盖）。
- **首次上架 App Store**：应用记录需补全截图、描述、隐私问卷后走 App Review，与本 CI 流程无关。

## 六、常见问题排查

| 现象 | 处理 |
| --- | --- |
| `No profiles for 'com.prodbits.apps.LocalLLMX' were found` | App ID 未注册或没勾 Push Notifications → 重做 2.1 |
| 构建初始化阶段报 `No matching profiles found for bundle identifier "..." and distribution type "app_store"` | 用了 `environment.ios_signing`，但控制台 Code signing identities 里没有该 bundle id 的描述文件 → 本项目已改用 CLI 自动签名，见 3.5 / 3.6 |
| `keychain add-certificates` 报找不到证书私钥 | 变量组 `app_store` 里缺 `CERTIFICATE_PRIVATE_KEY` → 补一个 RSA 私钥（PEM，`-----BEGIN RSA PRIVATE KEY-----` 开头） |
| API key 相关 401/403 | `.p8`/Key ID/Issuer ID 不匹配，或 API Key 角色不是 App Manager → 重做 2.2 |
| 签名阶段报 team 不符 | Codemagic 环境变量 `XCODE_TEAM_ID` 没配或填错 → 检查 3.4 |
| 上传后 App Store Connect 看不到 | 记录的 Bundle ID 与构建包不一致 → 核对 2.1 与仓库 pbxproj |
| `flutter: 3.44.2` 在 Codemagic 找不到 | Codemagic 会按需安装；若报版本不存在，把 yaml 里 `flutter:` 改成其控制台列出的最近版本 |
| 本地 `flutter build ipa` 报签名错 | 本地没覆盖 DEVELOPMENT_TEAM → 手动改 pbxproj 的 3 处 Team ID |

## 七、两条工作流分工与当前构建结论

### 7.1 分工：把「能不能编译」和「能不能签名上传」拆开

| 工作流 | 验证什么 | 需要 ASC 应用记录？ | 触发方式 |
| --- | --- | --- | --- |
| `ios-build-check` | 代码 + 依赖 + Flutter 3.44.2 + Xcode 能不能编译过（不签名、不上传） | **不需要** | push 到 `ci/**` 分支；或在 Codemagic 控制台手动 Start build |
| `ios-testflight` | 完整签名链路 + 上传 TestFlight（能不能分发） | **需要**（上传必须有 ASC 应用记录；描述文件本身 CI 能自动建） | push 到 `main`；或在 Codemagic 控制台手动 Start build |

`ios-build-check` 的脚本只有两步：`flutter pub get` → `flutter build ios --release --no-codesign`
（若某个 Flutter 版本去掉了 `--no-codesign`，脚本会自动退化成 `flutter build ios --simulator --release`，
两者都不需要签名，也都不需要 ASC 应用记录）。它不引用 `app_store` 变量组，也不挂 `app_store_connect` 集成。

**为什么拆成两条**：上传 TestFlight 必须有 ASC 里**已存在**的应用记录，而应用记录只能人工建
（ASC 公开 API 不允许 CREATE apps，见 2.3.1）。应用记录没建好之前，`ios-testflight` 必然在
签名或上传阶段失败，而「代码本身编不编得过」这件事一次都没被验证过 ——
签名/上传错误会把编译错误一起盖住。有了 `ios-build-check`，在 ASC 记录建好之前就能先证明
编译这层是通的，把「代码问题」和「账号/签名问题」分开定位。

`ios-build-check` **刻意不挂 main**：main 的 push 交给 `ios-testflight`，避免每次提交都跑两条
iOS 构建、白白多花一份 `mac_mini_m2` 的构建分钟数。

> 想让 `ci/**` 的 push 真的自动起构建，**以及**让 `ios-testflight` 在非 main 分支上能拿到签名凭据，
> 都必须在 Codemagic 控制台把对应分支加进应用的 **watched branches**（必做项，见 3.3）。

### 7.2 `ios-testflight` 构建记录（从失败到跑通）

Codemagic 应用 `localmind-x`（workflow `ios-testflight`）的构建记录，按时间顺序：

| 构建 ID | 结果 |
| --- | --- |
| `6b378adab54557beaf60d7d5` | failed：`No matching profiles found for bundle identifier "com.prodbits.apps.LocalLLMX" and distribution type "app_store"` |
| `6b378bea0da2ce827fdef717` | failed：同上 |
| `6b378e21a348387bbac3abf1` | failed：已越过签名，卡在 Swift 编译 `Cannot find 'OsBackgroundDownloadManager' in scope`（`ios/Runner/AppDelegate.swift:35`、`:46`） |
| `6b3792aea348387bbac3ae1b` | failed：已越过签名，仍卡在 Swift 编译 `'async' property access in a function that does not support concurrency`（`ios/Runner/OsBackgroundDownloadManager.swift:128`） |
| `6b379c3040b7659d78a631b0` | failed：**签名、编译、ipa 全通**，只卡在上传：`Unable to find Apple ID for Bundle ID 'com.prodbits.apps.LocalLLMX' on platform 'iOS App'. Either create this app in App Store Connect first, or provide the Apple ID directly with --apple-id <id>. (19)` |
| `6b37af0e3663b079435c05be` | **finished（success）**：ASC 应用记录建好后重跑，ipa `localmind.ipa` 上传成功（`UPLOAD SUCCEEDED with no errors`，Delivery UUID `d6b692b5-adc1-4ad6-8244-302486279d23`） |

解释：

1. **前两次是签名阶段的硬阻塞**。`app-store-connect fetch-signing-files --create` 要为
   `com.prodbits.apps.LocalLLMX` 生成 app_store 描述文件，而描述文件依赖 App Store Connect 里
   已存在的应用记录。当时 ASC 里还没有这条记录 → 拿不到描述文件 → 报
   `No matching profiles found for bundle identifier "..." and distribution type "app_store"`。
   **这一步只能由账号的 Account Holder 在网页端建应用记录，CI 绕不过去**（见 2.3）。
   现状：该应用记录已建好（app id `6855117154`，sku `20270101-LocalMindX`，locale `zh-Hans`），
   最后一次构建 `6b37af0e3663b079435c05be` 已跑通。
2. **签名/导出链路现在是通的**（但这不代表应用记录存在）：main 构建
   `6b3792aea348387bbac3ae1b` 与 `6b379c3040b7659d78a631b0` 里
   `Fetch signing files` 成功取到了 `IOS_APP_STORE LocalMind X ios_app_store 1798803281`
   （bundle id = `com.prodbits.apps.LocalLLMX`，Team `375GT6S3QN`，证书 `Apple Distribution: Deheng Xu`，
   证书到期 2027-10-13），`Set up code signing settings` 也成功写好了 `ExportOptions-CI.plist`。
   **注意**：这个 profile 是 `--create` 顺手建的，只要求 bundle id 在开发者后台注册过，
   **不要求 ASC 有应用记录**（ASC API 查 `com.prodbits.apps.LocalLLMX` 仍是 0 条）。
3. **iOS 编译错误已全部修掉**（与 ASC 无关）：
   - `ios/Runner/OsBackgroundDownloadManager.swift` 曾**没有被加入 Xcode 工程的 Sources 编译阶段**
     （`ios/Runner.xcodeproj/project.pbxproj` 里查不到这个文件），所以 `AppDelegate.swift`
     引用不到 `OsBackgroundDownloadManager` 这个类型；
   - `override func application(_:handleEventsForBackgroundURLSession:completionHandler:)`：
     Flutter 新版本的 `FlutterAppDelegate` 已不再声明这个方法，`override` 无处可覆写。

   前两条已在 main 上修掉（提交 `fix(ios): 把 OsBackgroundDownloadManager 加入 Xcode 编译并适配
   Flutter 3.44 的 AppDelegate`），修完之后暴露出第三条：`OsBackgroundDownloadManager.swift:129`
   的 `session?.allTasks` 在同步函数里访问 —— 新版 SDK 里 `URLSession.allTasks` 已是 `async` 属性，
   报 `'async' property access in a function that does not support concurrency`。
   第三条也已由 main 上的 `fix(ios): 用本地任务表替代 async 的 URLSession.allTasks 以通过新版 SDK 编译`
   修掉（改用本地任务表，不再读 `allTasks`）。

   这类问题正是 `ios-build-check` 这条工作流能提前暴露的：不签名、不依赖 ASC 应用记录，
   几分钟就能把「代码编不编得过」单独验出来。

4. **现在只剩「ASC 应用记录」这一步**。构建 `6b379c3040b7659d78a631b0`（main，workflow `ios-testflight`）
   的步骤结果：`Override Xcode development team` → `Get Flutter packages` → `Set up keychain` →
   `Fetch signing files` → `Add certificates to keychain` → `Set up code signing settings` →
   **`Build ipa` 全部 success**（`✓ Built IPA to build/ios/ipa (69.0MB)`，产物 `localmind.ipa`，
   Version 1.9.1 / build 13），只在最后的 **Publishing** 阶段失败。原文：

   ```
   Publishing artifact localmind.ipa
   Publish "/Users/builder/clone/build/ios/ipa/localmind.ipa" to App Store Connect
   App name: LocalMind
   Bundle identifier: com.prodbits.apps.LocalLLMX
   Certificate expires: 2027-10-13T00:47:10.000+0000
   Distribution type: App Store
   Version code: 13
   Version: 1.9.1

   2027-01-01 12:42:15.513 ERROR: [altool.761F0359C0] Unable to find Apple ID for Bundle ID
   'com.prodbits.apps.LocalLLMX' on platform 'iOS App'. Either create this app in App Store Connect
   first, or provide the Apple ID directly with --apple-id <id>. (19)
   2027-01-01 12:42:15.513 ERROR: [altool.main] ExitFailure (31)

   Failed to upload archive at "/Users/builder/clone/build/ios/ipa/localmind.ipa"
   Failed to publish /Users/builder/clone/build/ios/ipa/localmind.ipa

   Publishing failed :|
   Failed to publish localmind.ipa to App Store Connect.
   ```

   报错本身就把结论写明了：**「Either create this app in App Store Connect first」** ——
   缺的是 ASC 应用记录，**不要**改 bundle id 去绕。Account Holder 在网页端建完记录后，
   重跑一次 `ios-testflight` 即可（同一份 ipa 也能用 Transporter 手工上传）。

5. **应用记录建好后，同一条命令直接跑通**：构建 `6b37af0e3663b079435c05be`（main，workflow
   `ios-testflight`）全部步骤 success，上传日志：

   ```
   UPLOAD SUCCEEDED with no errors
   Delivery UUID: d6b692b5-adc1-4ad6-8244-302486279d23
   Transferred 68778389 bytes in 5.179 seconds (13.3MB/s, 106.240Mbps)

   No errors uploading archive at '/Users/builder/clone/build/ios/ipa/localmind.ipa'.
   Build completed successfully.
   Following submissions will start shortly after App Store Connect completes processing of uploaded artifacts: TestFlight.
   ```

   ASC 侧：preReleaseVersion `7aaa616a-b92c-46be-b649-a8ab7b1d28b9`（iOS，version 1.9.1），
   构建 id `d6b692b5-adc1-4ad6-8244-302486279d23`，version 15，processingState `VALID`，
   uploadedDate `2027-01-01T06:01:47-08:00`。
   **签名、编译、ipa、上传、TestFlight 校验全部通过。**

### 7.3 `ios-build-check` 实测结果（四次）

四次都跑在分支 `ci/w1-build-check`、workflow `ios-build-check` 上。

| 构建 ID | 代码状态 | 结果 |
| --- | --- | --- |
| `6b37918d0fdfac735f6f09c5` | iOS 编译错误修复前 | **failed** —— 两个 Swift 编译错误 |
| `6b3793ed0ebdf1dee9368280` | 合入 main 的第一个 iOS 修复后 | **failed** —— 前两个错误消失，剩第三个 Swift 编译错误 |
| `6b37967bd76aa94f0a4e2171` | 合入 main 的第二个 iOS 修复后 | **finished（success）** —— `✓ Built build/ios/iphoneos/Runner.app (131.2MB)` |
| `6b37b2c2639a86337f37f10a` | 再合入 main 的合规底座（隐私清单/ATS/entitlements 等）后 | **finished（success）** —— `✓ Built build/ios/iphoneos/Runner.app (131.2MB)` |

两次都是 `Get Flutter packages` → success，`Build iOS without code signing` → failed，
**失败在 Xcode 编译阶段，不是签名阶段**。日志关键行：

```
构建命令：flutter build ios --release --no-codesign
Warning: Building for device with codesigning disabled. You will have to manually codesign before deploying to device.
...
::error::iOS 编译失败，日志尾部如下：
...
```

第一次（修复前）：

```
Swift Compiler Error (Xcode): Method does not override any method from its superclass
/Users/builder/clone/ios/Runner/AppDelegate.swift:40:18
Swift Compiler Error (Xcode): Cannot find 'OsBackgroundDownloadManager' in scope
/Users/builder/clone/ios/Runner/AppDelegate.swift:35:8
Swift Compiler Error (Xcode): Cannot find 'OsBackgroundDownloadManager' in scope
/Users/builder/clone/ios/Runner/AppDelegate.swift:46:8
```

第二次（合入 `fix(ios): 把 OsBackgroundDownloadManager 加入 Xcode 编译并适配 Flutter 3.44 的 AppDelegate` 之后）：

```
Swift Compiler Error (Xcode): 'async' property access in a function that does not support concurrency
/Users/builder/clone/ios/Runner/OsBackgroundDownloadManager.swift:128:26
```

结论：

1. **这条工作流按预期工作**：它确实跑到了真正的编译阶段，且全程没有碰签名 —— 说明
   「代码 + 依赖 + Flutter 3.44.2 + Xcode」这一层可以独立验证，完全不依赖 ASC 应用记录。
   （`Warning: Building for device with codesigning disabled` 也证明了 `--no-codesign` 在
   Flutter 3.44.2 上可用；失败时脚本会打 `::error::` 并把日志尾部 100 行贴出来。）
2. **四次运行把三个编译错误逐层剥出来，修完后转绿**：先是 `OsBackgroundDownloadManager` 不在
   Xcode 编译范围 + `override` 无处可覆写，再是 `session?.allTasks` 在同步函数里访问 `async` 属性。
   三条都在 iOS 侧修掉后，第三次运行 `6b37967bd76aa94f0a4e2171` 全绿；第四次
   `6b37b2c2639a86337f37f10a` 在合入 main 的合规底座（隐私清单 / ATS / entitlements 等）后仍然全绿，
   产物都是 `build/ios/iphoneos/Runner.app`（131.2MB，真机 arm64 架构、无签名）。
   **这就是这条工作流的价值**：在 ASC 应用记录还没就绪的时候，它照样能回答
   「代码这一层到底通不通」。
3. **实测注意（平台行为）**：这三次构建都是用 `POST /builds` 手动触发的。
   变量组 `app_store` 的凭据**只注入 watched branches 里的分支**，而 `ci/w1-build-check`
   不在 watched branches 里 —— 所以在这条分支上跑 `ios-testflight` 会在签名阶段失败
   （`Cannot save Signing Certificates without certificate private key`）。
   `ios-build-check` 不引用变量组，因此不受影响；这也是它能在非 watched 分支上工作的原因。

### 7.4 App Store Connect 应用记录建好后的验收步骤

前提：ASC 里已存在 bundle id = `com.prodbits.apps.LocalLLMX` 的应用记录（操作见 2.3）。
**这一步已于 2027-01-01 完成**（app id `6855117154`），下面四步也已全部执行通过。

1. **先跑 `ios-build-check`**：push 到任意 `ci/**` 分支，或在控制台手动 Start build 并选
   `ios-build-check`。目的是先确认代码这层是绿的，别把编译错误带进签名阶段。
2. **再跑 `ios-testflight`**：push 到 `main`，或控制台手动 Start build 选 `ios-testflight` + `main`。
   预期产物：`build/ios/ipa/*.ipa` 被收集为构建产物，日志结尾出现 TestFlight 提交成功提示。
   （**注意**：`ios-testflight` 必须跑在 watched branches 里的分支，否则拿不到签名凭据，见 3.3。）
3. **上传验收**：ASC → TestFlight → LocalMind X → 构建列表，等 5–15 分钟处理完，
   状态变成 **Ready to Test**；iPhone 装 TestFlight App 即可安装（详见第四节）。
4. **如果 ASC 上用的 bundle id 不是 `com.prodbits.apps.LocalLLMX`**：不用改仓库，
   在 Codemagic 变量组 `app_store` 里加一个变量即可（二选一）：
   - `BUNDLE_ID_OVERRIDE` = 你的 bundle id（**推荐，优先级最高，一定生效**）；
   - `BUNDLE_ID` = 你的 bundle id（同名覆盖，依赖 Codemagic 侧的同名变量解析，见 7.5）。

   `codemagic.yaml` 里 `vars.BUNDLE_ID` 只是默认值，生效值由 `ios-testflight` 的
   **Resolve bundle id** 步骤算出，结果写进 `CM_ENV` 传给后面的签名步骤（签名逻辑本身没改）。

### 7.5 `BUNDLE_ID` 解析优先级的验证方式

`ios-testflight` 的 **Resolve bundle id** 步骤按下面的顺序算出生效值，并写进 `CM_ENV`：

```
BUNDLE_ID_OVERRIDE（变量组） > BUNDLE_ID（变量组同名 / yaml vars 默认值） > 硬编码兜底 com.prodbits.apps.LocalLLMX
```

**验证方式（一次就能验完，推荐在控制台做）**：

> **前置**：`Resolve bundle id` 步骤目前只在 `ci/w1-build-check` 分支的 `codemagic.yaml` 里，
> 尚未合入 `main`（合入后 `main` 的 `ios-testflight` 也会带上这一步）。
> 在合入之前，`main` 上的 `ios-testflight` 直接用 `vars.BUNDLE_ID` 的默认值，
> 行为等价于本节说的「未设覆盖」那一种。

1. Codemagic 控制台 → 应用 `localmind-x` → **Environment variables** → 变量组 `app_store` →
   新增变量 `BUNDLE_ID_OVERRIDE` = `com.probe.example`（随便一个测试用 bundle id）。
2. 触发一次 `ios-testflight`（控制台 Start build 选 `ios-testflight` + `main`，
   或 `POST /builds` 带 `{"appId":"6b2096ef026f018c9f2c981a","workflowId":"ios-testflight","branch":"main"}`）。
3. 看构建日志里 **Resolve bundle id** 步骤的输出，应打印：

   ```
   生效的 Bundle ID：com.probe.example
   ```

   这行就是生效值；后面的 `Fetch signing files` 会拿它去 Apple 侧找描述文件
   （测试 bundle id 找不到描述文件是预期结果，说明覆盖确实生效了）。
4. 把 `BUNDLE_ID_OVERRIDE` 删掉（或改回目标 bundle id），再跑一次，应打印
   `生效的 Bundle ID：com.prodbits.apps.LocalLLMX`。

**已验证 / 未验证（截至 2027-01-01）**：

| 项 | 状态 | 证据 |
| --- | --- | --- |
| 步骤能跑、生效值会打印 | ✅ 已验证 | 构建 `6b3799cf23ec5b5808165c1b`，日志 `生效的 Bundle ID：com.prodbits.apps.LocalLLMX` |
| 优先级逻辑本身 | ✅ 已验证 | 脚本按 5 种输入（默认值 / 同名覆盖 / OVERRIDE / 全空 / 无 `CM_ENV`）本地跑过，结果符合预期 |
| `BUNDLE_ID_OVERRIDE` 覆盖生效 | ⚠️ **未能在本部署实测** | 本部署的 `POST /builds` 会忽略 `environmentVariables` 参数（带 `BUNDLE_ID_OVERRIDE=com.override.probe.example` 触发，步骤仍打印 yaml 默认值）；只能等控制台里真的加了变量再验 |
| 变量组同名 `BUNDLE_ID` 压过 yaml `vars` | ⚠️ **未验证** | 同上，同名变量与 yaml `vars` 冲突时哪边赢，属于 Codemagic 平台行为，本部署无法模拟；**因此请优先用 `BUNDLE_ID_OVERRIDE`**（名字不同，不会同名冲突，脚本里优先级最高） |

> **另外一个坑（实测，已升级为正式前置步骤）**：变量组 `app_store` 里的签名凭据
> （`APP_STORE_CONNECT_*`、`CERTIFICATE_PRIVATE_KEY`）**只会被注入到「已加入 watched branches」
> 分支的构建**。在 `ci/w1-build-check` 上跑 `ios-testflight` 时，`Fetch signing files` 直接报
> `Cannot save Signing Certificates without certificate private key` —— 因为那个分支没在
> watched branches 里；同一个 workflow 在 `main`（已 watch）上则一路正常。
> 详见 3.3，**已列为必做前置步骤**。`ios-build-check` 不需要这些凭据，所以不受影响。

## 八、控制台一次性配置 checklist（含截图位置）

> 下面几项都在 **Codemagic 控制台**（codemagic.io）里做，每次改应用配置时对照勾一遍。
> 截图放到 `docs/images/` 下对应文件名，方便以后照着做。

- [ ] **【必做】把要跑构建的分支加进 watched branches**（`main` + `ci/**`）
  - 不做的后果（两条都要命）：
    ① push 到 `ci/*` 分支不会自动起构建；
    ② **变量组 `app_store` 的签名凭据不会注入**，在非 watched 分支上跑 `ios-testflight` 会报
    `Cannot save Signing Certificates without certificate private key`（见 3.3）。
  - 位置：codemagic.io → 应用 `localmind-x` → **Triggers**（触发）标签页 →
    **Watched branches / 关注的分支** 输入框（部分版本叫 **Build triggers**）→
    填 `main` 和 `ci/**`。
  - 截图位置：`docs/images/codemagic-watched-branches.png` —— 截「Triggers 标签页 + Watched branches
    输入框里已填 `main` 与 `ci/**`」这一块，入镜包含左侧应用名与标签页。
  - 验证：往 `ci/` 下任意分支 push 一次，应用页 **Builds** 里应出现新的 workflow 运行记录。
    不出现就回头看本项。

- [ ] **【必做】ASC 里存在 bundle id = `com.prodbits.apps.LocalLLMX` 的应用记录**（见 2.3）
  - **CI 建不了**（`POST /v1/apps` → 403 `The resource apps does not allow CREATE`），
    只能 Account Holder 在 ASC 网页端人工建。
  - 自查：`GET /v1/apps?filter[bundleId]=com.prodbits.apps.LocalLLMX` 返回 1 条才算就绪；
    返回 0 条就是上传必然失败（报错原文见 7.2）。**别拿 profiles 当证据**。
  - 当前：app id `6855117154`，name `LocalMind X`，sku `20270101-LocalMindX`（2027-01-01 已建）。

- [ ] **确认 webhook 已创建**（push 事件的入口）
  - 位置：应用 `localmind-x` → **Webhooks** → 复制 payload URL（官方口径：从应用设置里复制，不要自己拼）。
  - 截图位置：`docs/images/codemagic-webhooks.png`（待补）。

- [ ] **变量组 `app_store` 里配签名凭据**（见 3.5）
  - 位置：应用 `localmind-x` → **Environment variables** → 组 `app_store`。
  - 截图位置：`docs/images/codemagic-env-vars-app-store.png`（待补，**注意别把私钥原文截进去**）。

- [ ] **（可选）变量组 `app_store` 里加 `BUNDLE_ID_OVERRIDE`**：只在 ASC 应用的 bundle id
  与 `com.prodbits.apps.LocalLLMX` 不同时才需要，验证方式见 7.5。
