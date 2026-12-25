# TR-20261225-扫描王Papercrisp复刻升级-操作指南

> **本文档目标**：任何 LLM / 开发者拿到本文档后，可以从零复刻并超越「汉王扫描王」类文档扫描 App，做出一款面向美国市场、纯英文、在功能 / UI / 体验 / 价格四个维度全面碾压竞品的 iOS 原生 App。
> **复刻对象**：汉王扫描王（Hanvon Scanner，id6445907276，中国区 4.9★；核心卖点：一键扫描 / 自动抠边 / 去折痕 / 去手指 / 曲面矫正 / 拍图识字 / PDF↔Word·Excel / **试卷去手写** / 屏幕去摩尔纹 / 证件管理）
> **美国市场真实对手**：CamScanner、Scanner Pro（Readdle）、Adobe Scan、iScanner、Genius Scan、SwiftScan、Apple 备忘录/文件内置扫描、Microsoft Lens（2026 已退役，用户正在迁移）
> **我们的产品**：**Papercrisp**（Paper + Crisp，"让任何一页纸，一拍即脆"）
> **一句话定位**：The scanner that thinks. 一拍成扫描件，AI 自己起名、归档、提取，还能把写满字的练习纸还原成空白卷重印。
> **目标市场**：美国（App Store US，英文）
> **文档日期**：2026-12-25
> **技术基线**：iOS 17.0+（AI 增强能力在 iOS 26+ 走 Apple Foundation Models，低版本自动降级到 GLM-5.3-Flash / BYO）
> **AI 组合**：Apple 端侧 AI（Vision + Foundation Models + Translation，免费无限）＋ 内置 GLM-5.3-Flash（自有 Key，走 Cloudflare Worker 代理，**仅付费订阅用户可用、按积分消耗、绝不买断无限**）＋ BYO 自带 Key（多模型，付费后无限次，可买断）
> **命名合规**：全文档主名 **Papercrisp** 不含冒号、不采用"主词：副词"结构；2026-12-25 经 App Store 搜索 + 全网检索零冲突（详见第一部分）。
> **配套文档**：GLM 代理配置规范见私有仓库 `https://github.com/asunnyboy861/GLM-Cloudflare`（本工作区 `GLM-Cloudflare-api/` 为同源副本）与《TR-20260930-CramJam-Cloudflare配置与API对接完全指南.MD》；配置方式按 "glm api config skill" 标准执行，本文档不重复展开部署过程，只给 Papercrisp 专属契约与代码。

---

# ⭐ 第零部分：APP 命名与副标题（最优先，直接可用）

## 0.1 最终命名方案

| 项目 | 内容 | 约束校验 |
|---|---|---|
| **APP 名称（品牌）** | **Papercrisp** | 10 字母，3 音节 PA-per-crisp；无冒号；非"主词：副词" |
| **App Store 完整标题** | `Papercrisp AI PDF Scanner` | **25 / 30** 字符；无冒号；含 AI、PDF、Scanner 三个高权重词 |
| **副标题** | `Snap it. Crisp it. Done.` | **24 / 30** 字符；三拍节奏，读完就会用 |
| **Slogan / 动词化口号** | `Crisp it.` | 10 字符；可当动词用（"Just crisp it."），UGC 标签 #Crispit |
| **中文工程代号** | 脆纸（仅内部沟通用，不上架） | — |
| **Bundle ID 建议** | `com.<team>.papercrisp` | 上架前在 Developer 后台锁定 |
| **域名建议** | `papercrisp.app`（主）/ `getpapercrisp.com`（备） | 上线前查询并注册 |
| **社交账号** | @papercrisp（TikTok / IG / X / YouTube） | 品牌统一 |
| **主图标意象** | 一张微微翘起的纸角被"压平"成一条笔直的钴蓝扫描线，纸面右下角有一个极小的"脆边"缺口 | 不用放大镜、不用相机、不用字母 P 老套路 |

## 0.2 命名深度分析（为什么是 Papercrisp）

### 候选名淘汰记录（2026-12-25 已逐一双渠道核查：App Store 美国区搜索 + 全网检索）

| 候选名 | 核查结果 | 结论 |
|---|---|---|
| CamScanner / Scanner Pro / Adobe Scan / iScanner / Genius Scan / SwiftScan / TapScanner / vFlat | ❌ 竞品在售名 | 严禁使用 |
| Papermint | ❌ App Store 已有 `Papermint PDF`、`Papermint: Document Scanner` 两款在架 | 淘汰 |
| Scanmint | ❌ App Store 已有 `ScanMint AI: Scanner & Wallet`、`Scanmint: PDF Document Scanner` 等多款 | 淘汰 |
| Scandex | ❌ App Store 已有 `Scandex - Photos & Documents`（功能几乎同构） | 淘汰 |
| Snapflat | ❌ 柏林创业公司 SnapFlat UG（snapflat.app，租房自动申请）已占品牌与域名 | 淘汰 |
| ReceiptVault / ReceiptSnap | ⛔ 本团队归档指南已用作品牌，禁止跨产品复用 | 淘汰 |
| **Papercrisp** | ✅ App Store 美国区搜索零命中；全网检索零结果；域名未注册；无同名商标记录 | **✅ 选用** |
| 备用 1：Crispen | 检索无 App Store 冲突（"crisp 的动词化"，与主名同调性） | 备选 |
| 备用 2：Paperloom | 检索无冲突（"把散纸张织成文档"） | 备选 |
| 备用 3：Papertide | 检索无冲突 | 备选 |

> 上架前最后一道保险：在 App Store Connect 预占 App 名称 + 提交前做一次 USPTO TESS 近似检索（Class 9 / 42）。若主名被抢注，按"备用 1 → 备用 2 → 备用 3"顺序替换，标题结构不变：`<Brand> AI PDF Scanner`。

### 五维度评分（满分 5）

| 维度 | 得分 | 分析 |
|---|---|---|
| **ASO 搜索优化** | 4.5 | 品牌词本身不含 "scan"，但完整标题 `Papercrisp AI PDF Scanner` 同时吃下 **scanner / PDF / AI / scanner app** 核心词；"paper" 本身是美国区高频联想词（paper scanner、paper to PDF）。副标题不堆词，把关键词额度全部留给 100 字符 Keywords 字段 |
| **品牌记忆度（最最关键）** | 5 | 两个都是 4 岁小孩都会的英语词：paper + crisp。**听一遍会拼、看一遍会读**；P 头 + p 尾 + crisp 收尾，读起来有节奏；"crisp" 自带触感（脆、挺括、干净），是扫描件最理想的形容词。10 个字母，比 "CamScanner"（10）更好读，比 "Scanner Pro"（11）更有品牌感 |
| **功能描述性（很关键）** | 4.5 | 不用看副标题就知道是"把纸变干净挺括"的工具；标题补上 Scanner 后零歧义。产品内部主引擎直接命名 **Crisp Engine**，品牌即功能 |
| **情感共鸣** | 4.5 | 拍照扫描最爽的瞬间 = 皱巴巴、歪斜、带手指阴影的纸变成一张干净挺括的扫描件。"crisp" 就是那个爽感的词；"Crisp it." 是一句可以对着镜头说的动词指令 |
| **国际化适配** | 4.5 | 两个词都是全球通用英语词；日/德/法/西语区读音友好（ペーパークリスプ / Papier-Krisp）；无负面谐音；无宗教/地域歧义 |

### 病毒传播机制（命名配套，写进产品）

1. **动词化**：所有引导文案只用 `Crisp it.` / `Crisped ✓`，把品牌名训练成用户嘴里的动词（"I just crisped my lease."）。
2. **#Crispit 前后对比模板**：结果页自带"前后对比滑动条"（0.4 秒自动擦除演示），一键导出竖屏 9:16 对比卡片（带 `papercrisp.app` 角标，可关闭），天然适配 TikTok / Reels。
3. **空白试卷挑战**：`Erase handwriting → blank worksheet` 是美国教师/家长圈的强传播素材（"Teachers, you'll never buy photocopies again"），产品内一键生成"Before / After"双联图。
4. **口头禅**：`Snap it. Crisp it. Done.` 三个词覆盖三个动作，是视频的天然三秒脚本。
5. **无痕分享**：PDF 永不加产品水印；只有"分享卡片"带品牌角标（增长靠自愿，不靠强制水印——这本身就是对 CamScanner 水印策略的降维打击）。

## 0.3 App Store 元数据全套（可直接粘贴）

```
App Name (30):      Papercrisp AI PDF Scanner        (25 字符)
Subtitle (30):      Snap it. Crisp it. Done.         (24 字符)
Keywords (100):     scan,scanner,ocr,receipt,notes,homework,worksheet,erase,handwriting,sign,taxes,translate,doc,id,copy   (100 字符)
Promo Text (170):   Scan any page in one tap. Papercrisp flattens, cleans and names it for you. No watermark, no ads, no account. Erase handwriting so worksheets print blank again.   (160 字符)
Support URL:        https://papercrisp.app/support
Marketing URL:      https://papercrisp.app
Primary Category:   Business（首选，类目竞争低于 Productivity 头部；次选 Productivity）
Secondary Category: Productivity
Age Rating:         4+
```

**Description 开头三行（决定转化率，必须逐字使用）：**

```
• Snap it. It's already cropped, flattened, cleaned, named and filed. No "Retake?", no filter wheel, no account.
• Erase handwriting from any worksheet — print it blank again in one tap.
• On-device by default. No watermark, no ads, no dark patterns. Free to scan forever.
```

**Description 正文骨架（按顺序写，每段一个卖点，配 1 张截图）：**

1. `WHY PAPERCRISP` — 3 秒完成一次扫描：拍 → 自动裁边/展平/去阴影 → AI 起名 → 自动归档。
2. `CRISP ENGINE` — 去折痕 / 去手指 / 去卷曲 / 去屏幕摩尔纹 / 自适应增强 / 自适应黑白阈值。
3. `PRINT AGAIN (Erase handwriting)` — 练习纸、体检表、合同签名页，手写擦除，印刷内容保留，可打印空白卷。
4. `AI THAT FINISHES THE JOB` — 自动标题/自动文件夹/收据转表格/文档问答/合同要点/手写转文字。
5. `PRIVATE BY DEFAULT` — 不上传、不需要账号、Apple 端侧 AI 完成 90% 的工作；云端 AI 只在用户每次主动点击时发送当前页，且仅用于本次推理。
6. `PRICING THAT MAKES SENSE` — 免费：无限次扫描 + OCR + 导出，无水印无广告；Pro：$3.99/月 或 $19.99/年；Lifetime $49.99；绝无 $9.99/周 的陷阱。
7. `WORKS WITH YOUR iPHONE` — iCloud 私有同步、Spotlight、锁屏小组件、Shortcuts、Files、Share Extension、iPad、实时活动批量扫描。
8. 结尾：`Privacy Policy` / `Terms` 链接 + 订阅说明（自动续订、随时在设置中取消、退款走 Apple）。

**What's New（首版模板）：**

```
First release. Crisp it.
• One-tap capture with auto-shutter and continuous multi-page mode
• Erase handwriting (Print Again) — white-out marker, blue pen, red pen
• Auto title, auto file, receipt → CSV, ask any document
• No watermark. No ads. No account.
```

## 0.4 一句警示

> 严禁把竞品名写进 App 名称、副标题或 Keywords 字段（Apple 2.3.10 隐性品牌词会拒审，例如写 "CamScanner alternative"）。例如"超 CamScanner"只能写在不露名的对比广告素材里。

---

# 一、竞品深度分析（2026-12-25 实时核查）

## 1.1 美国市场第一屏（App Store US 搜 `document scanner`）

| 排名 | App | 开发商 | 评分 / 评分数 | 我们的攻击点 |
|---|---|---|---|---|
| 1 | Scanner App. JPG, Photo to PDF | Municorn | 4.77 / 7.5 万 | 广告换功能、导出付费 |
| 2 | CamScanner - PDF Scanner App | INTSIG | 4.84 / 202 万 | 周付陷阱、水印、强登录、云默认上传 |
| 3 | Adobe Scan: PDF & Doc Scanner | Adobe | 4.87 / 162 万 | 强绑定 Adobe 账号与 Acrobat 订阅、重 |
| 4 | Scanner App: Genius Scan | The Grizzly Labs | 4.90 / 139 万 | OCR 要 Ultra $39.99/年，无 AI 整理 |
| 5 | iScanner: PDF Document Scanner | BP Mobile | 4.76 / 142 万 | 免费版有广告 + 每天限分享 5 个文件 |
| 6 | Document Scanner by Lufick | Lufick | 4.77 / 1.5 千 | 小厂、功能单一 |
| 7 | Document Scanner, Scan to PDF | Creative Technologies | 4.76 / 128 | 无 AI |
| 8 | Document Scanner App- PDF Scan | Hareshbhai Issamaliya | 4.21 / 1.8 千 | 体验粗糙 |
| 10 | Scanner – Scan PDF, ID & Docs | Luni | 4.73 | 订阅贵 |
| — | Apple 备忘录 / 文件内置扫描 | Apple | 系统自带 | 免费但不会起名、不能结构化提取、不能擦手写、不会整理 |

> 类目体量：CamScanner 单款 202 万评分、Adobe Scan 162 万、iScanner 142 万、Genius Scan 139 万——**"扫描"是美国 App Store 的超级刚需大类目**，用户已被充分教育，不需要解释"什么是扫描 App"，我们只需要解释"为什么换 Papercrisp"。

## 1.2 逐款拆解

### CamScanner（市场第一，也是差评最多）

| 维度 | 现状 |
|---|---|
| 美国 iOS 价格 | $9.99/周、$9.99/月、$59.99/年（多个渠道 2026 年实测；周付折合 $519/年） |
| 免费层 | 有广告；导出 PDF 带 **"Scanned with CamScanner" 水印**；核心 OCR/导出/PDF 工具分级锁 |
| 账号与云 | 强制注册账号；扫描件默认同步 CamScanner 云 |
| 历史包袱 | 2019 年检测到恶意模块事件；云上传默认开启长期被隐私社区诟病 |
| 差评核心 | 取消订阅仍被扣款、不退费（2025-10 用户："I canceled during the 3-day trial yet was charged for a full year"）；7 天试用后未通知直接扣年费；"$4.99/week" 中招人群巨大 |

### Scanner Pro（Readdle，体验标杆）

| 维度 | 现状 |
|---|---|
| 价格 | 免费下载带水印；**Plus 低至 $7.99/月**（年付约 $59.99–$95.88 区间，随促销波动） |
| 优势 | 端侧 OCR 准；iOS 26 上了端侧翻译（20+ 语言，本地）；无广告；自动化（Workflows）强 |
| 弱点 | OCR、去水印、密码保护、合并、Auto-Upload 全锁 Plus；**没有 AI 起名/归档/问答/手写擦除/收据转表格**；价格高 |
| 我们的打法 | 能力上做它没做的"AI 闭环"；价格做到它的 1/3（$19.99/年 vs $95.88/年 月付价） |

### Adobe Scan

- 价格：免费可用，但 PDF 高级工具/AI 助手要 Acrobat 订阅（约 $19.99/月，年付约 $239.88/年）。
- 优势：Adobe 生态、品牌信任、OCR 质量好、导出 PDF 干净。
- 弱点：**必须 Adobe 账号**；云优先；App 体量大；离线体验一般；无 AI 自动整理；无手写擦除；订阅是类目最贵之一。

### iScanner

- 价格：免费版有广告、每天限分享 5 个文件；Pro 约 $39.99/年（也有周付档）。
- 卖点：AI 编辑/自动化、PDF 工具多。
- 弱点：广告 + 分享限制激怒免费用户；无端侧隐私叙事；AI 是"工具箱式"而非"替你把事做完"。

### Genius Scan

- 价格：免费无限扫描、无需账号、无广告（类目良心）；Ultra **$39.99/年**（OCR、云同步、智能重命名、Face ID）。
- 弱点：OCR 要付费；智能重命名只是规则式；无 AI 问答/提取/手写擦除；UI 偏老派工具感。

### SwiftScan

- 价格：免费试用 + 付费（年付约 $49.99 档）。
- 卖点：多格式、条形码、OCR。
- 弱点：订阅贵、无 AI 闭环。

### Microsoft Lens

- **2026 年已退役**（官方停止服务），大量存量用户正在找替代品 → 这是 2026 Q4–2027 Q1 的**窗口期流量**，ASO 与 Search Ads 要主动承接 "microsoft lens replacement / lens alternative" 类搜索。

### Apple 备忘录 / 文件内置扫描

- 免费、抠边准、iOS 26 加了滤镜/闪光灯。
- 但：**不会自动命名**、**不能把收据转成表格**、**不能擦手写**、**不会语义检索**、OCR 文本出不了备忘录、不能做专业 PDF（压缩、密码、合并、签名流程化）、无批量收据。
- 结论：**Apple 帮我们教育了"扫描"，但把"整理 + 再利用 + AI 理解"整块留给了我们**。我们的 UX 必须比系统扫描还快，否则用户会想"用备忘录不就行了"。

### 新势力（AI 扫描 2026）

- 已出现 Scanify AI、Filex AI、LumiDoc 等"AI 扫描/自动归档/文档问答"产品，说明**趋势已从"扫得清"转向"扫完替我做完"**。
- 但它们普遍：AI 能力靠云、免费额度低、没有"手写擦除/试卷还原"、没有 BYO、没有把 Apple 端侧 AI 用满。
- **空位结论**：没有任何一款同时做到 **3 秒零操作扫描 + 手写擦除重印 + AI 自动起名归档 + 端侧优先隐私 + 透明低价（含一次买断）+ 多模型 BYO**。这就是 Papercrisp 的位置。

## 1.3 汉王扫描王（复刻源）拆解：值得抄的 & 必须扔的

| 汉王扫描王的做法 | 我们的处理 |
|---|---|
| 一键扫描、自动抠边、自动矫正、智能去背景 | ✅ 抄，并且提速到自动快门 + 连续多页，零确认 |
| 去折痕 / 去手指痕迹 / 曲面矫正 / 屏幕去摩尔纹 | ✅ 抄进 **Crisp Engine**，做成默认自动，不用用户选滤镜 |
| 拍图识字 OCR、PDF→Word/Excel、PDF 合并 | ✅ 抄，且用 iOS 26 `RecognizeDocumentsRequest` 直接保留段落/表格结构，导出真正的 DOCX / XLSX |
| **试卷去手写（99.9% 去除率）** | ✅ 抄成海外版 **Print Again**：不限试卷，任何"印刷底 + 手写层"的纸都能擦（练习纸、表单、合同签名页、体检表）；这是美国市场空白，也是病毒素材 |
| 证件管理（身份证/护照/驾照） | ✅ 抄成 **ID Kit**：单面/双面合成一张 A4、自动纠偏、可加 "For [用途] only" 防盗用水印（自愿开启） |
| 会员制：1 个月 ¥15 / 12 个月 ¥118，新人首年低价 | ❌ 扔。价格透明、无首年陷阱、年付 $19.99 |
| 核心功能（去手写/转 Word/导出）逐项锁会员 | ❌ 扔。扫描、OCR、PDF 导出、端侧 AI 起名**永久免费**；只有"云端大模型重活"和"批量/专业增强"进 Pro |
| 自动续费 + 退款难（黑猫投诉：2026-03 用户 ¥89 购买后不给退；2026-12 仍有投诉） | ❌ 扔。App 内一键管理订阅、取消路径写进设置首屏、无默认勾选、无强制试用 |
| 广告位 / 弹窗促销 | ❌ 扔。永无广告、永无开屏促销 |
| 强账号 + 云端处理 | ❌ 扔。无账号、端侧优先、iCloud 私有同步 |
| 信息密度高、功能堆满首页 | ❌ 扔。首页即相机，全功能 ≤ 2 次点击 |

---

# 二、痛点研究结论（痛点 → 功能 → 证据 一一对应）

## 2.1 目标用户画像（美国）

| 人群 | 占比预估 | 真实场景 | 最痛的点 | 付费意愿 |
|---|---|---|---|---|
| 教师 / 家庭学校家长（K-12） | 20% | 把写过的练习纸还原成空白卷、把教材/讲义数字化 | 复印机排队、手抄、扫描 App 不会擦手写 | 高（$19.99/年 秒接受） |
| 小生意主 / 自由职业者（1099） | 20% | 收据、发票、W-2/1099、合同、报税季归档 | 收据要手打进 Excel；文件命名乱；报税季崩溃 | 高（能省报税时间） |
| 房产 / 保险 / 法律 / 医疗行政 | 15% | 租约、保单、病历、法院文件、ID 复印 | 敏感文件不敢传云；要可搜索；要签署 | 很高（可接受订阅） |
| 学生 / 研究生 | 15% | 借来的笔记、教材章节、错题、手写讲义 | OCR 认不出手写；要转 Word/Markdown 整理 | 中（Lifetime 或年付） |
| 普通家庭 | 20% | 账单、保修卡、学校表格、医疗账单 | 拍完就扔相册再也找不到；系统扫描不会起名 | 中低（免费层+年付促销） |
| 隐私敏感 / 苹果生态用户 | 10% | 所有上述场景，但拒绝 CamScanner | 强制账号、云默认上传、恶名历史 | 高（为隐私付费） |

## 2.2 痛点评级（金 / 银 / 铜）

### 🥇 金级痛点（决定胜负，必须做到 10 分）

| # | 痛点 | 证据（2026-12 核查） | Papercrisp 的解法 | 竞品现状 |
|---|---|---|---|---|
| G1 | **订阅陷阱与价格失控**：周付 $9.99、试用后静默扣年费、取消仍扣款、退款难 | CamScanner 美国 $9.99/周·$9.99/月·$59.99/年；2025-10 用户取消 3 天试用仍被扣全年；Scanner Pro Plus $7.99/月起；汉王扫描王 2026-03 黑猫投诉 ¥89 不退、自动续费投诉持续到 2026-12 | 免费层永久可用；Pro $3.99/月、$19.99/年；Lifetime $49.99；**无自动试用陷阱**；付费前明示价格、续费日、取消路径；取消入口在设置一级页面 | 全类目通病 |
| G2 | **核心动作被水印/广告/付费墙截胡**：导出带水印、免费版有广告、OCR 要付费 | CamScanner 免费 PDF 带水印；Scanner Pro 免费导出带水印；iScanner 免费版有广告且每天限分享 5 个文件；Genius Scan OCR 要 Ultra | 扫描、增强、OCR、PDF 导出、自动命名、本地搜索**永久免费且无水印无广告**；只有"云端大模型重活"消耗积分 | 全类目通病 |
| G3 | **隐私与信任**：强制注册、默认上传云、敏感文件不敢扫 | CamScanner 强制账号 + 云默认；Adobe 强绑账号；医疗/法律/房产用户明确拒绝云 | **无账号**；默认 100% 端侧；云端 GLM 只在用户每次点击时发送当前页、不落盘、不训练；App Privacy 可申报 "Data Not Collected"（BYO/纯端侧路径）；设置页内置"隐私仪表盘"可看每一次外发记录 | 仅 Scanner Pro 部分做到端侧 OCR |
| G4 | **拍歪、卷曲、折痕、手指、阴影、屏幕摩尔纹**：一拍就废，要反复重拍调滤镜 | 汉王把"去折痕/去手指/曲面矫正/去摩尔纹"当核心卖点，说明这是真实高频痛点；类目差评常见 "can't fix curl / shadow / glare" | **Crisp Engine** 全自动：文档分割 → 四点透视 → 网格展平（曲面书页）→ 手指/阴影/折痕遮罩 → 自适应增强/自适应阈值；用户零选择 | 多数竞品要手动拖角、手动选滤镜 |
| G5 | **扫完就乱**：相册/App 里一堆 `Scan_2026-12-25_001.pdf`，找不到、不会命名、不会分类 | 类目第一差评维度之一（组织与查找）；Genius Scan 的"智能重命名"只是规则式，仍需付费 | **AI 自动标题 + 自动文件夹 + 语义搜索 + Spotlight 系统级检索**；命名示例 `2026-12-18_CVS_Receipt_$42.17.pdf`、`2026_Lease_Apartment_12B.pdf` | 无一款做到端侧自动命名 |
| G6 | **纸不能二次利用**：写过的练习纸/表单/合同签名页只能手抄或重买 | 汉王"试卷去手写 99.9%"是其在中国的头号传播点；美国同类产品**零覆盖**（本轮检索无英文同类 App） | **Print Again**：一键擦除手写（蓝笔/黑笔/铅笔/红笔批改），保留印刷内容，输出可打印空白页；支持整本批量 | 美国市场空白 |
| G7 | **收据/发票要手打进表格**：报税季 1099 人群的噩梦 | 收据扫描类目在美极热（ReceiptVault/ReceiptSnap 等独立产品存在即证明）；通用扫描 App 的收据提取要么锁付费、要么只给文本 | 批量拍收据 → 自动切边 → 提取商户/日期/金额/税/类别 → **一键导出 CSV / XLSX / Apple Numbers**；全程端侧 OCR + 结构化，Pro AI 可选校验 | CamScanner 收费且重；Scanner Pro 无收据表 |
| G8 | **手写体认不出**：OCR 只认印刷体，会议笔记、老师批注、医生字迹全废 | Vision 端侧对印刷体极强、对手写体有限；汉王卖点之一就是 OCR 多语言与手写 | 印刷体走 Vision（免费无限）；手写/潦草/表格走 **GLM-5.3-Flash 视觉理解**（Pro 积分为单位）；可 BYO 自己的模型 | 无端云协同分级方案 |

### 🥈 银级痛点（做出差异，80 分即可）

| # | 痛点 | 解法 |
|---|---|---|
| S1 | 扫描件要翻译 | iOS 26 `Translation` 端侧翻译（免费）；复杂版式走 GLM |
| S2 | 合同看不懂、怕签错 | Pro AI「Contract Check」：3 个最需注意条款 + 风险点 + 缺失项，输出 5 行以内，带原文定位 |
| S3 | 扫描件要签名 / 填表 | 手写签名库 + 放置/缩放/日期；PDF 表单字段识别（`RecognizeDocumentsRequest`） |
| S4 | 证件复印要拼 A4 正反面 | ID Kit：双面合成、1:1 尺寸、防盗用水印 |
| S5 | 文件太大发不出去 | 导出可选 高质量/标准/邮件（≤2MB）/自动分卷；智能压缩不糊字 |
| S6 | 多页顺序错、要合并拆分、删页 | 拖拽重排、长按拆分、跨文档合并；批量扫描时支持边拍边删 |
| S7 | 跨设备（iPhone → iPad → Mac） | CloudKit 私有库同步 + Files 集成 + Mac 可读的 PDF/PNG |
| S8 | 重复扫描同一页 | 感知哈希 + OCR 文本指纹去重，提示 "Already scanned on Dec 18 — open?" |
| S9 | 批量扫描时要一直按快门 | 自动快门 + 连续模式 + Live Activity 显示页数 |
| S10 | 扫描件要加密/打码 | PDF 密码、敏感区域涂黑（可撤销，原图保留） |

### 🥉 铜级痛点（加分项，60 分）

| # | 痛点 | 解法 |
|---|---|---|
| B1 | 屏幕反光、摩尔纹 | Crisp Engine 摩尔纹抑制预设（自动识别屏幕拍摄） |
| B2 | 低光噪点 | 多帧合成降噪（可选，默认关） |
| B3 | 手写笔记要变 Markdown/闪卡 | GLM 整理为结构化笔记/Markdown；后续可导 Anki |
| B4 | 两个版本合同对比差异 | Pro AI「Compare」：逐条差异 + 风险变化 |
| B5 | 书页弯曲、中缝阴影 | 曲面展平 + 中缝阴影校正 |
| B6 | 扫描件需要 OCR 层可复制/可搜索 | 生成带不可见文本层的 searchable PDF |
| B7 | 要打印成 A4/Letter 规格 | 导出纸张预设 Letter / A4 / Legal / Receipt 80mm |
| B8 | 怕误删 | 最近删除 30 天；原图永不覆盖（copy-on-write） |

## 2.3 用户原话（语料汇总，用于截图文案与广告素材）

> "I canceled my subscription during the 3-day free trial period, yet I was still charged for a full year's subscription." —— CamScanner 美国用户，2025-10
> "CS 全能扫描王 1 分钱 7 天，第 7 天直接扣 66 元，没有任何通知" —— 消费保投诉，2026-12-03
> "汉王扫描王购买了会员不退费……商家不予退款，自己指定霸王条款" —— 黑猫投诉，2026-03-22
> "扫描全能王开屏就提示 1 元畅享 30 天会员，点进去直接跳付款" —— 现代快报 2024-03-12 调查
> "免费版导出还要带 CamScanner 水印，我扫的是给客户的合同。" —— Reddit r/ios 常见吐槽（2025–2026 多帖）
> "All I want is to point my phone, get a clean PDF with a sensible name, and not think about it." —— 产品北极星，直接写成 Slogan：`Snap it. Crisp it. Done.`

## 2.4 痛点 → 功能 → 定价 总映射表

| 痛点 | 功能模块 | 引擎 | 免费 | Pro | Lifetime | BYO |
|---|---|---|---|---|---|---|
| G1 价格/订阅 | 透明定价 + 无试用陷阱 | StoreKit 2 | 永久免费层 | $3.99/月·$19.99/年 | $49.99 | — |
| G2 水印/广告 | 永无水印/广告 | — | ✅ | ✅ | ✅ | ✅ |
| G3 隐私 | 无账号 + 端侧优先 + 隐私仪表盘 | Vision/Foundation Models | ✅ | ✅ | ✅ | ✅ |
| G4 拍歪/卷曲/阴影 | Crisp Engine 自动矫正 | Core Image + Vision + vImage | ✅ | ✅ | ✅ | ✅ |
| G5 扫完就乱 | 自动标题/归档 + 语义搜索 + Spotlight | Foundation Models / NLEmbedding | 20 次/月 AI 起名 | 无限 | 无限 | 无限 |
| G6 纸不能再用 | **Print Again** 手写擦除 | 自定义分割模型 + CV + (Pro AI 校验) | 3 页/月 | 无限 | 无限 | 无限 |
| G7 收据手打 | Receipt → CSV/XLSX | RecognizeDocumentsRequest | 单张 | 批量无限 + 校验 | 无限 | 无限 |
| G8 手写认不出 | 手写转录 / 复杂表格还原 | **GLM-5.3-Flash** | 20 试用积分 | 60 积分/月 | 不含积分（另购） | 无限（自己 Key） |
| S1–S10 银级 | 翻译/合同/签名/ID/压缩/同步 | 端侧 + GLM | 部分 | ✅ | ✅ | ✅ |
| 文档问答/合同审查/对比 | Ask / Contract Check / Compare | **GLM-5.3-Flash** | 20 试用积分 | 60 积分/月 | 不含积分（另购） | 无限（自己 Key） |

---

# 三、GitHub 二次开发项目研究（2026-12-25 GitHub MCP 实时审计）

## 3.1 选定项目矩阵

| 项目 | 星标 | 协议 | 最后推送 | 技术栈 | 我们的用法 | 改造点 |
|---|---|---|---|---|---|---|
| **[pencilresearch/OpenScanner](https://github.com/pencilresearch/OpenScanner)** | 1,123 | MIT | 2024-09-17 | SwiftUI、Core Data、CloudKit、VisionKit、DataScanner、Widget、App Intents、iOS 16+/visionOS | **主基座**：扫描采集 → 本地库 → iCloud 同步 → 小组件 → 快捷指令 的端到端骨架 | ① 换 SwiftData + 新数据模型（加 OCR/字段/嵌入/原始图层）② 把"拍完直接存"改成"拍完自动流水线"③ 换全套视觉系统与品牌 ④ 接入 StoreKit 2、GLM 客户端、BYO、Crisp Engine、Print Again、Ask |
| **[adorsys/YesWeScan](https://github.com/adorsys/YesWeScan)** | 113 | Apache-2.0 | 2025-12-18 | Swift、UIKit 扫描 VC、裁剪/旋转/边缘 | 采集层备选方案 / 参考实现（自定义取景框、闪光灯、对焦、连拍逻辑） | 只借鉴采集与裁剪 UI 逻辑；不整包引入，避免二套采集栈 |
| **[ad-si/awesome-scanning](https://github.com/ad-si/awesome-scanning)** | 539 | ISC | 2026-11-02 | 清单 | 检索"文档处理/去扭曲/OCR"外围项目的地图 | 只作研究索引 |
| **[weichsel/ZIPFoundation](https://github.com/weichsel/ZIPFoundation)** | 2,769 | MIT | 2026-12-17 | Swift | **DOCX / XLSX 导出**（OOXML 是 zip 包，自己写最小 OOXML 即可，不引入重型 Office 库） | 直接 SwiftPM 依赖 |
| **[RevenueCat/purchases-ios](https://github.com/RevenueCat/purchases-ios)** | 3,110 | MIT | 2026-12-24 | Swift | **可选**：订阅/买断/积分包的跨设备权益管理与退款/撤单事件；MVP 可先用原生 StoreKit 2 | 若接，只做 entitlement 同步，积分账本仍在我们 Worker |
| **[opencv/opencv](https://github.com/opencv/opencv)** | 92,161 | Apache-2.0 | 2026-12-24 | C++ | **v2 可选**：高级曲面展平（Thin-Plate Spline）、自适应二值化、透视校正的兜底实现 | 默认不打包（体积 +60–100MB，超 App Store 蜂窝下载提示阈值）；仅当 Crisp Engine 自研展平不达标时以 xcframework 引入 |
| **[docling-project/docling](https://github.com/docling-project/docling)** | 72,410 | MIT | 2026-12-24 | Python | **服务端参考**：复杂版面/表格解析思路，用于生成训练数据与提示词设计；不上端、不上 Worker | 仅研究，不部署 |
| **[PaddlePaddle/PaddleOCR](https://github.com/PaddlePaddle/PaddleOCR)** | 94,940 | Apache-2.0 | 2026-12-03 | Python | **服务端参考/兜底**：手写与竖排中文识别能力强；用于离线合成训练数据、评估端侧模型；不上端 | 仅研究 |
| Apple 一方框架（无需依赖） | — | — | iOS 26 | VisionKit、Vision（`RecognizeDocumentsRequest` / `RecognizeTextRequest` / `DetectDocumentSegmentationRequest`）、Core Image、**Foundation Models**、Translation、NaturalLanguage（`NLEmbedding`）、PDFKit、CoreSpotlight、AppIntents、ActivityKit、StoreKit 2、CloudKit、App Attest、CryptoKit | 全部核心能力的一等公民 | 0 依赖、0 体积增长、隐私可申报 |

> 审计说明：本轮 MCP 搜索 `document scanner ios swift`、`scanner pdf ocr ios stars:>100` 等关键词，确认 **OpenScanner 是唯一仍在维护、MIT、功能覆盖"采集+库+云同步+小组件"的完整 iOS 扫描 App 级开源项目**（App Store 在架，评分良好，作者 Pencil Research 明确允许二次分发）。其他结果多为 Flutter/Android/商业 SDK 示例（Scanbot、Dynamsoft）或停更项目（如 WeScan 原仓已不可用），不适合作为基座。

## 3.2 OpenScanner 结构与我们的一一映射

```
OpenScanner 现有                             Papercrisp 改造后
scanner/UIKit/DocumentCameraWrapper.swift  → CrispCaptureView.swift（封装 VNDocumentCameraViewController + 自定义自动快门/连续模式）
scanner/UIKit/DataScannerViewController    → 保留用于收据条码/二维码（QR/条码入库）
scanner/Views/HomeView / PageScan          → 重写：CameraFirstHome、ResultCard、Library、Ask、Paywall
scanner/Data/Persistence.swift (CoreData)  → CrispStore.swift（SwiftData + CloudKit private DB）
scanner/AppIntents.swift                   → 扩展：Scan Intent、Ask Intent、Erase Handwriting Intent
ScannerWidget/                             → 扩展：锁屏小组件（最近扫描/一键扫描）、Live Activity（批量扫描进度）
scanner/Views/LiveScanSummary              → 实时取景层（边缘高亮、稳定度进度环）
新增                                        → CrispEngine/（矫正/展平/增强/摩尔纹/去手指/去折痕）
新增                                        → CrispAI/（OCR、AutoTitle、Ask、GLM、BYO、路由）
新增                                        → CrispErase/（Print Again 分割/修复）
新增                                        → CrispPay/（StoreKit 2 + 积分）
新增                                        → CrispExport/（PDF 文本层、DOCX、XLSX、CSV、压缩）
新增                                        → PapercrispWidget/、PapercrispShare/、PapercrispIntents/
Worker 侧                                   → papercrisp-proxy（Cloudflare Worker + D1，GLM 代理 + 积分账本 + IAP 验签）
```

**合规注意**：fork OpenScanner 后必须保留 MIT LICENSE 与版权声明（`THIRD_PARTY_NOTICES`），但 App Store 展示名、图标、UI 全部重做；不要复用其 App 图标/名称/截图。

## 3.3 核心技术决策（为什么这么选）

| 决策 | 选择 | 理由 |
|---|---|---|
| 采集 | VisionKit `VNDocumentCameraViewController`（系统级抠边，免费、准、支持多页） | 最快最稳；自定义取景层用 VisionKit `ImageAnalyzer` 做实时高亮（iOS 16+ 的 DataScanner 也可以，但文档专用用 VNDocumentCamera 更稳） |
| 透视矫正 | Vision 文档分割/四点 → Core Image `CIPerspectiveCorrection` | 0 依赖、GPU 加速、精度足够 95% 场景 |
| 曲面/折痕展平 | 自定义：8×8 网格位移场 + `CIBumpDistortion`/Metal 网格重采样；v2 可换 OpenCV TPS | 体积小、可调；先把 95% 平整页做到极致，曲面作为"自动检测到才启用"的增强 |
| 增强/黑白 | Core Image 链 + 自写 Metal 自适应阈值（局部均值） | 比固定阈值抗阴影；速度 <150ms/页 |
| 摩尔纹 | 频域陷波（vImage FFT）或小波去噪 + 轻微降采样 | 只在检测到"屏幕拍摄"特征时触发，避免糊字 |
| OCR | Vision `RecognizeDocumentsRequest`（iOS 26，保留段落/表格/列表）+ `RecognizeTextRequest` 兜底（iOS 17–25） | 系统级、26 语言、离线、免费、准确率类第一 |
| 手写擦除 | 端侧：颜色/笔画特征 + OCR 印刷文字框 + 轻量 Core ML 笔画分割模型（U-Net MobileNetV3，512×512，int8 ≈ 4MB）→ 背景修复 | 端侧免费、无限、隐私；GLM 只做"擦除结果校验"（可选 Pro AI） |
| 端侧理解 | Foundation Models（iOS 26，4K token/会话，`@Generable` 结构化输出）+ NLEmbedding + CoreSpotlight | 免费、离线、隐私；拿不到模型时降级到规则 + GLM/BYO |
| 云端重活 | GLM-5.3-Flash（320B MoE/18B active，原生多模态，1M 上下文，强制思考，档位 low/high/max） | 图片理解 + 推理 + 长文档一次到位；价格极低（约 $0.15/M 输入、$0.50/M 输出量级，单次成本 ≈ $0.001–0.003） |
| 密钥安全 | GLM Key 只存 Worker Secret；App 只带 `AppTransaction` JWS + 设备 UUID + App Attest | 绝不把 Key 打进 IPA；防白嫖与刷积分 |
| BYO | Keychain 存 Key；协议适配 OpenAI/Anthropic/Gemini/DeepSeek/GLM/自定义 OpenAI 兼容端点 | 满足"多模型、可自定义、付费后无限、可买断"，且 0 边际成本 |
| 订阅 | StoreKit 2 + Worker 验签 + D1 积分账本 | 无第三方抽成；支持退款/撤单/家庭共享？(订阅可开家庭共享，积分不可) |
| 同步 | CloudKit private DB（SwiftData 自动同步） | 无账号、免费、端到端加密（Apple 托管密钥） |
| 最低系统 | iOS 17.0；AI 新特性 `if #available(iOS 26.0, *)` | 覆盖面 vs 能力兼顾；iOS 26 用户解锁满血端侧 AI |

# 四、总体架构与技术栈

## 4.1 分层架构图

```mermaid
flowchart TB
  subgraph UI["表现层 SwiftUI (iOS 17+ / iOS 26 Liquid Glass)"]
    A1[CameraFirstHome 相机即首页]
    A2[ResultCard 结果卡]
    A3[Library 文档库]
    A4[Ask 问答与搜索]
    A5[Paywall / Credits 商店]
    A6[Settings 隐私仪表盘]
    A7[Widgets / Live Activity / Share Extension / App Intents]
  end

  subgraph DOMAIN["领域层（纯 Swift，可单测）"]
    B1[CrispCapture 采集编排]
    B2[CrispPipeline 处理管线状态机]
    B3[CrispEngine 矫正/展平/增强/摩尔纹]
    B4[CrispErase Print Again 手写擦除]
    B5[CrispOCR 版面结构与文本]
    B6[CrispAI 路由: 端侧FM / GLM / BYO]
    B7[CrispExport PDF/DOCX/XLSX/CSV]
    B8[CrispSearch FTS + 向量 + Spotlight]
    B9[CrispPay 权益与积分]
  end

  subgraph INFRA["基础设施层"]
    C1[SwiftData + CloudKit private DB]
    C2[Documents/Scans 加密文件存储]
    C3[Keychain: 设备UUID / BYO Key]
    C4[StoreKit 2 + AppTransaction JWS]
    C5[App Attest]
    C6[Cloudflare Worker papercrisp-proxy + D1]
    C7[GLM api.z.ai]
    C8[BYO Providers OpenAI/Anthropic/Gemini/DeepSeek/GLM/Custom]
  end

  UI --> DOMAIN
  B2 --> B3 --> B4
  B2 --> B5
  B6 -->|iOS26+ 且可用| FM[Apple Foundation Models 端侧]
  B6 -->|Pro AI 积分| C6 --> C7
  B6 -->|BYO Key| C8
  B9 --> C4
  B9 --> C6
  C1 --- C2
```

## 4.2 工程目录（建议：单 App target + 4 个 Swift Package，便于单测与复用）

```
Papercrisp/
├── App/
│   ├── PapercrispApp.swift            // @main, ModelContainer, 环境注入
│   ├── RootView.swift                 // 三 Tab + 全屏扫描入口
│   └── AppDelegate.swift              // 通知、后台任务、Spotlight 注册
├── Packages/
│   ├── CrispKit/                      // 领域模型 + 存储 + 管线
│   │   ├── Models/Document.swift, Page.swift, EditRecipe.swift, OCRDocument.swift
│   │   ├── Store/CrispStore.swift, FileVault.swift, MigrationPlan.swift
│   │   ├── Pipeline/CrispPipeline.swift, PageStage.swift
│   │   └── Search/Indexer.swift, EmbeddingStore.swift
│   ├── CrispEngine/                   // 图像算法（无 UI）
│   │   ├── DocumentRectifier.swift    // 文档分割 + 透视
│   │   ├── Dewarper.swift             // 曲面展平（网格）
│   │   ├── ScanPresets.swift          // 增强/黑白/灰度/屏幕/ID
│   │   ├── MoireSuppressor.swift
│   │   └── ArtifactMasker.swift       // 手指/阴影/折痕检测
│   ├── CrispAI/
│   │   ├── AIPolicyEngine.swift       // 任务→引擎路由
│   │   ├── AppleFM/                   // Foundation Models 封装
│   │   ├── Cloud/GLMClient.swift, ProxyClient.swift, CreditClient.swift
│   │   ├── BYO/BYOKeyStore.swift, ProviderAdapters.swift
│   │   └── Tasks/AutoTitleTask.swift, AskTask.swift, ReceiptTask.swift, ContractTask.swift
│   ├── CrispErase/                    // Print Again
│   │   ├── InkMaskBuilder.swift
│   │   ├── StrokeClassifier.swift     // CoreML 模型封装
│   │   ├── BackgroundInpainter.swift
│   │   └── EraseVerifier.swift        // 可选 GLM 校验
│   └── CrispPay/
│       ├── ProductCatalog.swift
│       ├── EntitlementStore.swift
│       └── TransactionSyncer.swift
├── Targets/
│   ├── PapercrispWidget/              // 锁屏/桌面小组件 + Live Activity
│   ├── PapercrispShare/               // 分享扩展：从其他 App 导入图片/PDF
│   └── PapercrispIntents/             // App Intents: Scan / Ask / Erase
├── Resources/
│   ├── Assets.xcassets                // 图标/色彩/启动图
│   ├── Localizable.xcstrings          // en-US 主语言
│   ├── PrivacyInfo.xcprivacy
│   └── THIRD_PARTY_NOTICES.md         // OpenScanner MIT 等
├── Worker/papercrisp-proxy/           // Cloudflare Worker（见 §9.6）
│   ├── src/index.js, src/appleJWS.js, src/credits.js, src/glm.js
│   ├── schema.sql
│   └── wrangler.toml
└── Tests/
    ├── CrispEngineTests/              // 黄金样本图像对比
    ├── CrispEraseTests/               // IoU/保留率
    └── WorkerTests/                   // vitest
```

## 4.3 依赖清单（全部 MIT/Apache，零商业 SDK）

| 依赖 | 版本 | 用途 | 是否必须 |
|---|---|---|---|
| OpenScanner（源码 fork，MIT） | 主分支快照 2024-09 | 采集与库骨架参考 | 建议（可完全自写） |
| ZIPFoundation | 0.9.x | DOCX/XLSX 打包 | 是 |
| RevenueCat purchases-ios | 5.x | 可选权益同步 | 否（MVP 用原生 StoreKit 2） |
| swift-collections / swift-async-algorithms | 1.x | 管线并发工具 | 可选 |
| OpenCV xcframework | 4.x | v2 曲面展平兜底 | 否（默认不引入） |

---

# 五、实现流程图（工程实现顺序 + 单页管线）

## 5.1 工程里程碑（每个阶段有可验收的 Exit Criteria）

```mermaid
flowchart LR
  M0["M0 立项与骨架<br/>Xcode 工程 + fork OpenScanner + MIT 声明<br/>Bundle ID / 最低 iOS 17"] --> M1
  M1["M1 采集与库<br/>相机首页 + 自动快门 + 连续多页<br/>SwiftData + 文件保险库 + iCloud 同步"] --> M2
  M2["M2 导出闭环<br/>PDF 多页 + 页序 + 压缩 + 分享"] --> M3
  M3["M3 Crisp Engine<br/>分割→透视→展平→去手指→增强/黑白/摩尔纹"] --> M4
  M4["M4 OCR 与整理<br/>RecognizeDocumentsRequest + 文本层PDF<br/>自动标题 + 文件夹 + 搜索 + Spotlight"] --> M5
  M5["M5 Print Again<br/>手写擦除端侧管线 + CoreML 模型 + 批量"] --> M6
  M6["M6 商业化与云 AI<br/>StoreKit2 + Worker + 积分 + GLM-5.3-Flash<br/>收据CSV / Ask / 合同"] --> M7
  M7["M7 BYO + 打磨<br/>多模型 BYO + 翻译 + 签名 + 可访问性<br/>TestFlight → 提审"]
```

| 阶段 | 交付物 | Exit Criteria（全部满足才进下一阶段） |
|---|---|---|
| M0 | 工程可编译、Bundle ID、隐私清单、第三方声明 | 真机启动 ≤1.2s；无任何竞品名/资源；`PrivacyInfo.xcprivacy` 通过 Xcode 校验 |
| M1 | 相机首页、采集、自动快门、连续模式、库、同步 | 单页从举起到入库 ≤3.0s（iPhone 14 基准）；连续 20 页不卡顿；飞行模式可完整工作；iCloud 双设备 10 秒内同步 |
| M2 | PDF 导出（Letter/A4/原尺寸）、合并/拆分/重排/删页、压缩档位 | 20 页 PDF 导出 <3s；邮件档 ≤2MB 仍可读；导出的 PDF 在 macOS 预览/Acrobat 可打开 |
| M3 | Crisp Engine 五种预设全自动选择 | 黄金样本集（200 张真实照片：桌面/床单/手持/屏幕/低光/卷曲/折痕/手指）自动选择正确率 ≥90%；单页处理 ≤800ms（A16 及以上） |
| M4 | OCR、文本层 PDF、自动标题、自动文件夹、全文搜索、Spotlight | 印刷体 OCR 词准确率 ≥98%（英文印刷基准）；自动标题 90% 无需手改；搜索命中 ≤300ms / 5000 页 |
| M5 | Print Again（擦手写）端侧 + 批量 + 对比导出 | 手写像素去除率 ≥98%，印刷文字误擦率 ≤1%；单页 ≤1.5s；打印结果肉眼干净 |
| M6 | 订阅/买断/积分包 + Worker + GLM + 收据 CSV + Ask | 沙盒购买→积分入账→GLM 返回端到端 ≤8s；402/401/5xx 错误路径全有 UI；收据提取 10 张正确率 ≥95% |
| M7 | BYO 六类 Provider、翻译、签名、ID Kit、可访问性、本地化 | VoiceOver 全流程可操作；Dynamic Type XXL 不截断；App Review 预审清单全绿；TestFlight 反馈 P0/P1 清零 |

## 5.2 单页处理管线（CrispPipeline 状态机）

```mermaid
stateDiagram-v2
  [*] --> captured: 快门/相册导入
  captured --> rectified: 文档分割 + 四点透视
  rectified --> flattened: 检测到曲面/折痕? 网格展平 : 跳过
  flattened --> cleaned: 手指/阴影/折痕遮罩 + 增强预设决策
  cleaned --> erased: 用户点 Print Again? 手写擦除 : 跳过
  cleaned --> ocrDone: Vision 版面识别
  erased --> ocrDone
  ocrDone --> indexed: 文本索引 + 嵌入 + Spotlight
  indexed --> titled: 端侧 FM 自动标题/分类(可用时) 否则规则
  titled --> ready: 原子提交
  captured --> failed: 解码失败
  rectified --> failed: 未检测到文档
  cleaned --> failed: 编码失败
  ocrDone --> partial: OCR 失败但页面可用
  failed --> retry: 用户重试(从失败阶段恢复)
  retry --> captured
  ready --> [*]
```

**关键设计**：每个阶段都把**该阶段产物落盘为独立派生文件**（`p0_raw.heic → p1_rect.jpg → p2_flat.jpg → p3_clean.jpg → p3e_erased.jpg → p4_text.json → p5_meta.json`），阶段可重入、可回滚、可只重跑后半段（改滤镜不重跑 OCR；改标题不重跑图像）。**原图 `p0_raw.heic` 永不修改**。

---

# 六、用户使用流程图（极端重要：零学习成本 + 爽感引擎）

## 6.1 设计铁律（所有流程必须满足）

1. **0 注册、0 引导轮播、0 教程**：首启直接是相机取景器；唯一的系统权限弹窗之前，用一行浮层文案解释"只用于扫描，不上传"。
2. **3 秒定律**：从举起手机到"已归档"≤3 秒；从打开 App 到第一次捕获 ≤1 秒（相机常驻）。
3. **2 次点击定律**：任何核心结果（PDF / 复制文字 / 擦手写 / 分享）≤2 次点击可达。
4. **默认全对**：自动快门、自动抠边、自动展平、自动增强、自动命名、自动归档——用户什么都不用选。所有"自动"结果都可在结果卡里一键改，但**不要求**用户确认。
5. **永不惩罚**：不弹"你确定不升级吗"、不在失败时弹付费墙、不在第 1 次成功前弹付费墙。
6. **爽感三件套**：触感（快门轻震 + 完成双击震）、动效（0.35s 前后对比擦除 + 标题打字机）、语言（`Crisped ✓` / `Filed under Receipts` / `Print Again ready`）。

## 6.2 首次启动（≤10 秒进入拍摄，全程无表单）

```mermaid
flowchart TD
  A[点击图标] --> B{相机权限?}
  B -->|未询问| C[全屏取景器 + 半透明提示: Point at any page. We never upload.]
  C --> D[iOS 系统弹窗: 允许相机]
  D -->|允许| E[取景器激活: 实时边缘高亮 + 稳定度环]
  D -->|拒绝| F[单屏: 需要相机才能扫描 + 打开设置按钮 + 从相册导入]
  B -->|已允许| E
  E --> G[用户举起手机对准任意纸张]
  G --> H[0.4s 稳定 → 自动快门 + 轻震]
  H --> I[0.8s 处理中: 进度条 + 缩略图翻牌]
  I --> J[结果卡从底部滑出: 干净预览 + 自动标题 + 建议文件夹:]
  J --> K[自动入库: 'Filed ✓' 轻提示; 用户可 0 点击继续拍下一页]
```
> 首次启动**不**弹订阅页、**不**要账号、**不**要通知权限（通知权限推迟到用户第一次设置提醒时才问）。

## 6.3 核心拍摄循环（爽感引擎）

```mermaid
flowchart LR
  S[相机常驻] -->|对准纸张| A[边缘变绿 + 稳定环走满 0.4s]
  A -->|自动快门| B[轻震 + 快门白闪 80ms]
  B --> C[0.8s 处理 + 自动标题]
  C --> D[结果卡: 前后对比 0.35s 自动擦除演示]
  D --> E[自动归档 'Filed under Receipts']
  E -->|继续拍| S
  E -->|点 PDF| F[系统分享面板 1 次点击]
  E -->|点文字| G[复制全部文字 1 次点击]
  E -->|点 Print Again| H[擦手写预览: 2 选 1 保留/擦除]
```

**结果卡布局（ASCII 线框，iPhone 393×852pt）：**

```
┌──────────────────────────────────────┐
│  ‹ Library                 ⋯  Edit   │  ← 顶部只有返回、更多、编辑
├──────────────────────────────────────┤
│                                      │
│        [ 干净扫描件大图 ]             │  ← 圆角 20，纸白底
│        左右可拖: 前后对比             │
│                                      │
├──────────────────────────────────────┤
│  2026-12-18 CVS Receipt $42.17       │  ← AI 标题，可点改
│  🏷 Receipts · Taxes 2026     ✎      │  ← 自动归档建议已生效
├──────────────────────────────────────┤
│  [ PDF ]  [ Copy text ]  [ Share ]   │  ← 3 个主按钮，全部 1 击
│  ✨ Erase handwriting   💬 Ask  🔤  │  ← 增强动作一行横滑
└──────────────────────────────────────┘
```

**零操作路径**：用户只需举起手机 → 自动拍 → 自动裁 → 自动命名 → 自动归档 → 结果卡出现。整个过程**点击 0 次**；要分享时点 1 次 PDF → 系统分享面板即可发送。

## 6.4 Print Again（手写擦除）流程：病毒级爽点

```mermaid
flowchart TD
  A[结果卡 或 库内任意页面] --> B[点 ✨ Erase handwriting]
  B --> C[0.6s 端侧处理: 手写层识别 + 擦除 + 背景修复]
  C --> D[全屏对比: 左原图 / 右空白页, 中间可拖]
  D --> E{满意?}
  E -->|是| F[一键: Print / Share / Save as new page]
  E -->|还有残留| G[点 More clean 滑杆: 1 次加强]
  G --> C
  F --> H[输出: blank.png / blank.pdf, 可选 'Keep a copy of original']
```
- **零学习成本**：按钮就是结果描述——`Erase handwriting`；结果就是用途——`Print blank copy`。
- **免费层**：每月 3 页；Pro/Lifetime 无限；**不加水印**。
- **教师场景**：支持"整份 12 页练习册一次性擦除"，进度以 Live Activity 展示。

## 6.5 收据批量 → 表格流程（报税季杀手锏）

```mermaid
flowchart TD
  A[相机首页 左滑切换 Receipts 模式] --> B[连续拍 10–25 张收据<br/>自动快门, Live Activity 显示已拍张数]
  B --> C[点 Done]
  C --> D[端侧: 切边+增强+OCR+字段抽取<br/>商户/日期/合计/税/类别]
  D --> E[表格预览: 每行可左右滑修改]
  E --> F[一键导出: CSV / XLSX / Numbers / 分享]
  E -->|免费用户第 2 张起| G[透明提示: 单张免费; 批量需 Pro 或 20 试用积分]
```

## 6.6 全功能 ≤2 点击可达表

| 目标动作 | 路径 | 点击数 |
|---|---|---|
| 扫描一页 | 打开 App（相机即首页）→ 自动快门 | 0 |
| 连续扫多页 | 自动继续；结束点 ✓ | 0–1 |
| 导出 PDF | 结果卡 → PDF | 1 |
| 复制文字 | 结果卡 → Copy text | 1 |
| 擦手写 | 结果卡 → Erase handwriting | 1 |
| 改标题/文件夹 | 结果卡 → 点标题 | 1 |
| 查找任意文档 | 库 → 搜索框；或系统 Spotlight | 1 |
| 对文档提问 | 结果卡 → Ask / 库 → Ask Tab | 1 |
| 翻译 | 结果卡 → 更多 → Translate | 2 |
| 签名 | 结果卡 → Edit → Sign | 2 |
| 合并两份文档 | 库长按 A → Merge with… | 2 |
| 收据转表格 | 首页左滑 Receipts → Done → Export | 2 |
| 管理订阅 | 设置 → Subscription | 1（且设置入口常驻） |

## 6.7 付费墙出现规则（反反感设计）

| 规则 | 说明 |
|---|---|
| 何时出现 | 仅在用户**主动点击**超出免费额度的 Pro 动作时（如第 4 页 Erase、第 21 次 AI 起名、批量收据第 2 张、Pro AI 积分用尽） |
| 何时永不出现 | 首启、扫描中、失败时、导出 PDF 时、OCR 时、搜索时 |
| 页面结构 | 顶部一句话说明"你刚刚用的功能是 Pro"→ 三类价格卡（月/年/买断，年付标 `Save 58%`）→ 积分包折叠区 → `Not now` 灰字按钮（不隐藏不缩小到点不到） |
| 必须明示 | 价格、计费周期、续费日期、取消路径（Settings → Subscription 或系统设置）、退款由 Apple 处理、"Lifetime 不含云 AI 积分，可另购或用自己的 API Key" |
| 禁止 | 倒计时假折扣、摇一摇跳转、连续弹窗、把关闭按钮做小、默认勾选试用 |

## 6.8 异常与兜底体验（每条都要有"人话"文案）

| 情况 | 处理 | 用户看到的文案 |
|---|---|---|
| 相机被拒 | 引导开设置 + 相册导入可用 | "Camera is off. Turn it on in Settings, or import from Photos." |
| 未检测到纸张 | 保留全图，提示重试 | "Couldn't find the page edges. Try again or use the full photo." |
| 太暗/太糊 | 端侧质量分；<阈值提示 | "A little dark. Hold steady — or tap Retake." |
| 识别到重复页 | 提示已存在 | "This looks like a page you already scanned on Dec 18. Open it?" |
| 离线 + Pro AI | 入队，联网自动跑；不阻塞扫描 | "Saved. We'll run Ask when you're back online." |
| 积分不足（402） | 显示剩余 + 两个选择 | "You're out of AI credits. Buy a pack or use your own API key." |
| GLM 5xx/超时 | 自动重试 2 次，失败退积分 | "The AI is busy. Your credit was refunded — try again." |
| 低存储 | 启动时检查 <500MB，提示清理 | "Storage is almost full. Delete old originals? Your PDFs stay." |
| 订阅恢复 | 设置 → Restore Purchases | "Restore purchases" |
| 儿童/家庭共享 | 端侧功能可开家庭共享；积分不可共享（清晰标注） | — |

---

# 七、软件数据流图（极端重要：合理、防错、可信赖）

## 7.1 总体数据流（0→1 全链路）

```mermaid
flowchart TB
  subgraph IN["输入"]
    I1[相机 VNDocumentCameraViewController]
    I2[相册/分享扩展/拖拽]
    I3[PDF 导入]
  end

  subgraph VAULT["文件保险库 Documents/Scans/<docID>/"]
    V0[p0_raw.heic 原图 只写一次]
    V1[p1_rect.jpg]
    V2[p2_flat.jpg]
    V3[p3_clean.jpg]
    V4[p3e_erased.jpg 可选]
    V5[p4_text.json 版面+文本+表格]
    V6[p5_meta.json 标题/标签/来源/引擎]
    V7[export/*.pdf|docx|xlsx|csv 按需生成]
  end

  subgraph DB["SwiftData + CloudKit private DB"]
    D1[Document]
    D2[Page]
    D3[ExtractedField]
    D4[EmbeddingRecord]
    D5[AIProvenance]
    D6[ChatThread / ChatMessage]
    D7[ExportRecord]
  end

  subgraph IDX["检索"]
    X1[反向索引 FTS 端侧]
    X2[NLEmbedding 向量]
    X3[CoreSpotlight 系统索引]
  end

  I1 --> V0
  I2 --> V0
  I3 --> V0
  V0 --> V1 --> V2 --> V3 --> V4
  V3 --> V5
  V5 --> D2
  V5 --> X1
  V5 --> X2
  V5 --> X3
  V3 --> D2
  D1 --- D2
  D2 --- D3
  V6 --> D1
  D1 --> V7
  D3 --> V7
  D5 -.记录每次 AI 结果来源.- D3
```

## 7.2 存储布局与命名（文件系统即真相，数据库只是索引）

```
Documents/
└── Scans/
    └── <documentUUID>/
        ├── p0_raw.heic                 // 原图（HEIC/JPEG/PDF 渲染页），永不改写
        ├── p0_1_raw.heic …             // 多页
        ├── p1_rect_<page>.jpg           // 透视校正后
        ├── p2_flat_<page>.jpg           // 展平后（未检测到曲面则软链/跳过）
        ├── p3_clean_<page>.jpg          // 增强后（展示/导出主图）
        ├── p3e_erased_<page>.png        // 擦手写结果（派生，可重算）
        ├── p4_text_<page>.json          // OCR 版面
        ├── p5_meta.json                 // 标题/标签/引擎版本/时间
        └── exports/<exportUUID>.pdf     // 导出物（可重建，可清理）
Library/
└── (SwiftData store: Papercrisp.store, 由 CloudKit 同步)
```

**文件命名铁律**：① 目录用 UUID，不用用户输入做路径（防路径注入与重名）；② 所有写入用 `Data.write(options: .atomic)` + `.completeFileProtection`；③ 派生文件可随时删了重算，原图是唯一需要备份的真相；④ iCloud 同步只同步数据库记录 + `p3_clean`/`p0_raw`（CloudKit Asset），其余派生文件**不同步**，换机后按需重算（省流量、省空间）。

## 7.3 数据模型（SwiftData，字段级）

| 实体 | 关键字段 | 约束/索引 | 说明 |
|---|---|---|---|
| `Document` | `id UUID`、`title String`、`folder FolderKind`、`tags [String]`、`createdAt`、`updatedAt`、`pageCount`、`source SourceKind(camera/photo/share/pdf)`、`lang String`、`isFavorite`、`deletedAt Date?`、`contentHash String` | `id` unique；`updatedAt` 索引；`contentHash` 索引（去重） | 一个文档 = 一份 PDF 的语义单位 |
| `Page` | `id UUID`、`documentID UUID`、`index Int`、`rawAsset Data`（或 externalStorage）、`stageRaw Stage`（枚举）、`width/height`、`preset Preset`、`ocrConfidence Double`、`qualityScore Double`、`dHash String` | `(documentID,index)` 唯一；`dHash` 索引 | 每页独立状态机 |
| `ExtractedField` | `id`、`pageID`、`docID`、`kind(merchant/date/total/tax/name/idNumber/address/other)`、`value String`、`confidence Double`、`bbox CGRect`、`engine EngineTag` | `(pageID,kind)` 索引 | 收据/证件/合同抽取结果；带原文位置 |
| `AIProvenance` | `id`、`docID`、`task(TaskKind)`、`engine(.appleFM/.vision/.glm/.byo)`、`model String`、`promptVersion String`、`createdAt`、`tokensIn/tokensOut`、`creditCost Int`、`status` | 追加写，不更新 | 可审计、可复现、隐私仪表盘数据源 |
| `EmbeddingRecord` | `docID`、`chunkIndex`、`vector Data`（Float32 × 512）、`textHash`、`modelVersion` | `(docID,chunkIndex)` 唯一 | 语义搜索；模型版本变化时重建 |
| `ChatThread` / `ChatMessage` | `threadID`、`docIDs [UUID]`、`role`、`content`、`citations [Citation]`、`engine`、`createdAt` | — | Ask 问答；回答必须带页码引用 |
| `ExportRecord` | `id`、`docID`、`format`、`quality`、`filePath`、`createdAt`、`bytes` | — | 导出审计；清理依据 |
| `CreditLedgerLocal`（缓存） | `balance Int`、`updatedAt`、`lastServerSeq` | 只读镜像 | 真相在 Worker D1，端侧只做展示缓存 |

## 7.4 十道数据完整性保险（防错设计）

| # | 规则 | 实现 |
|---|---|---|
| 1 | **原图只写一次** | `p0_raw` 用 `.withoutOverwriting` 原子写；任何编辑都写新派生文件 |
| 2 | **派生可重建** | `EditRecipe` 记录"用了哪个预设、哪个版本、哪些参数"；算法升级后可一键重算（保留用户手动调整的覆盖值） |
| 3 | **阶段幂等** | 每阶段写文件用"临时文件 → rename"；崩溃后按 `Page.stageRaw` 从断点续跑 |
| 4 | **提交原子性** | 一页 `ready` 才计入 `Document.pageCount`；文档级导出前校验所有页 `stage ∈ {ready, partial}` |
| 5 | **去重双指纹** | `dHash`（感知哈希，汉明距离 ≤6 视为相似）+ `contentHash`（SHA-256 原图）双层；提示但不自动删 |
| 6 | **AI 永不改真相** | AI 产物只写 `ExtractedField` / `AIProvenance` / 标题建议；原文 `p0_raw`、OCR 原文 `p4_text.json` 不可被 AI 覆盖；用户手改优先（`userOverridden` 标记） |
| 7 | **AI 输出 Schema 校验** | 端侧 FM 用 `@Generable`；GLM 用 `json_object` + `JSONDecoder` 严格解码；校验失败→重试 1 次→标记失败，不落半成品 |
| 8 | **积分先冻结后提交** | Worker `reserve → GLM → commit/void`；GLM 失败必退；幂等键 `requestId`（UUID）防重复扣费 |
| 9 | **IAP 幂等入账** | 以 Apple `transactionID` 为唯一键；同一交易重复通知只入一次；退款/撤单走 `REFUND` 反向分录 |
| 10 | **删除可恢复** | 软删 30 天（`deletedAt`）；到期后后台任务清文件；iCloud 同步删除遵循同一时间线 |

## 7.5 单页数据流（详细字段变化）

```mermaid
sequenceDiagram
  autonumber
  participant CAM as 相机/导入
  participant PIPE as CrispPipeline
  participant ENG as CrispEngine
  participant OCR as Vision OCR
  participant FS as FileVault
  participant DB as SwiftData
  participant IDX as Index/Spotlight
  participant FM as Apple FM (可选)

  CAM->>FS: 写入 p0_raw.heic (atomic, 加密保护)
  CAM->>DB: 插入 Page(stage=.captured, dHash, contentHash)
  PIPE->>ENG: rectify(p0)
  ENG-->>FS: p1_rect.jpg
  PIPE->>DB: stage=.rectified
  PIPE->>ENG: dewarp?(p1) — 仅当曲率评分>阈值
  ENG-->>FS: p2_flat.jpg 或沿用 p1
  PIPE->>DB: stage=.flattened
  PIPE->>ENG: clean(p2) — 手指/阴影/折痕遮罩 + 自动预设
  ENG-->>FS: p3_clean.jpg
  PIPE->>DB: stage=.cleaned, preset=auto
  PIPE->>OCR: RecognizeDocuments(p3)
  OCR-->>FS: p4_text.json (段落/表格/列表/条码)
  OCR-->>DB: ocrConfidence, stage=.ocrDone
  PIPE->>IDX: 写入 FTS + 向量 + Spotlight item
  PIPE->>DB: stage=.indexed
  opt iOS26+ 且 FM 可用且免费额度未用尽
    PIPE->>FM: 标题/分类/摘要(@Generable)
    FM-->>DB: title候选 + folder候选 + AIProvenance(.appleFM)
  end
  PIPE->>FS: 写 p5_meta.json
  PIPE->>DB: stage=.ready, Document.pageCount 提交
```

## 7.6 云端 AI（GLM-5.3-Flash）请求生命周期与积分账本

```mermaid
sequenceDiagram
  autonumber
  participant UI as 用户点击 Pro AI
  participant APP as iOS App
  participant W as Worker papercrisp-proxy
  participant D1 as D1 账本
  participant GLM as api.z.ai (glm-5.3-flash)

  UI->>APP: Ask / Contract Check / Transcribe
  APP->>APP: 取当前页 p3_clean 缩放到 ≤1536px JPEG 0.8<br/>构造请求(requestId UUID, task, promptVersion)
  APP->>APP: 检查额度缓存（>0 才发；离线则入队）
  APP->>W: POST /v1/ai {deviceId, appTransactionJWS, appAttestKeyId, requestId, task, messages}
  W->>W: 校验 JWS 证书链(Apple Root CA G3)+bundleId+productId<br/>校验 App Attest(生产)
  W->>D1: SELECT plan, credits; 若 credits<cost → 402
  W->>D1: UPDATE credits = credits - cost WHERE credits >= cost (原子)<br/>INSERT ledger(-cost, 'reserve', requestId)
  alt 扣减成功
    W->>GLM: POST /chat/completions {model:"glm-5.3-flash", messages, thinking:{level:"low"}, max_tokens:8192, response_format:json_object}
    GLM-->>W: choices[0].message.content
    W->>W: 校验 JSON 可解析 & 非空
    W->>D1: INSERT ledger(status='commit', requestId)
    W-->>APP: 200 {content, usage, creditsRemaining}
    APP->>APP: 校验 schema → 写 ExtractedField(engine:.glm) → UI 展示
  else GLM 超时/5xx/空内容
    W->>D1: INSERT ledger(+cost, 'void', requestId) 退回
    W-->>APP: 502 {error:"upstream", refunded:true}
    APP->>APP: 重试≤2(退避) → 仍失败则提示并保持文档不变
  end
```

**积分规则（写死，不在端上计算）**：扣费发生在**转发前**（原子 UPDATE 防并发超扣）；GLM 失败则 `void` 原路退回；同一 `requestId` 的重复请求直接返回上次结果（幂等表保留 24h）。

## 7.7 积分与订阅类型（Worker 侧真相）

| 事件 | 来源 | 账本动作 |
|---|---|---|
| 月/年订阅首购或续订 | App Store Server Notification / AppTransaction 校验 | 按周期发放月额度（月付 60 / 年付按年发放 720 但按月释放 60，防止一次用完后退款套利） |
| 买断（lifetime） | 非消耗型交易 | 标记 `plan=lifetime`，不发积分；端侧解锁全部本地能力 + BYO |
| 积分包（消耗型） | `transactionID` 唯一 | `+N` credits，永不过期（需在协议与 App 内明示） |
| 使用消耗 | `/v1/ai` | `-cost`，写 `reserve/commit` 两笔 |
| 退款/撤单 | Server Notification `REFUND` / `REVOKE` | 反向分录：收回未使用积分，已消耗不追缴（体验优先）；plan 降级 |
| 试用赠送 | 首次验证设备 | `+20` 一次性（防重复：App Attest key + 设备指纹 + D1 唯一索引） |

D1 表结构：

```sql
CREATE TABLE devices (
  device_id TEXT PRIMARY KEY,
  plan TEXT NOT NULL DEFAULT 'free',          -- free | pro_monthly | pro_yearly | lifetime
  credits INTEGER NOT NULL DEFAULT 0 CHECK (credits >= 0),
  monthly_grant INTEGER NOT NULL DEFAULT 0,
  grant_anchor TEXT,                           -- 发放锚点(周期内)
  trial_granted INTEGER NOT NULL DEFAULT 0,
  app_attest_key_id TEXT,
  updated_at TEXT DEFAULT (datetime('now'))
);
CREATE TABLE ledger (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  device_id TEXT NOT NULL,
  delta INTEGER NOT NULL,                      -- 正=入账 负=消耗
  kind TEXT NOT NULL,                          -- trial | grant | pack | reserve | commit | void | refund | revoke
  request_id TEXT,
  apple_txn_id TEXT,
  meta TEXT,
  created_at TEXT DEFAULT (datetime('now'))
);
CREATE UNIQUE INDEX idx_ledger_txn ON ledger(apple_txn_id, kind) WHERE apple_txn_id IS NOT NULL;
CREATE UNIQUE INDEX idx_ledger_req ON ledger(request_id, kind) WHERE request_id IS NOT NULL;
CREATE INDEX idx_ledger_device ON ledger(device_id, created_at);

CREATE TABLE idempotency (
  request_id TEXT PRIMARY KEY,
  device_id TEXT NOT NULL,
  response TEXT NOT NULL,
  expires_at TEXT NOT NULL
);
```

## 7.8 AI 路由决策（端侧优先，云端兜底，BYO 最强）

```mermaid
flowchart TD
  Q[AI 任务请求] --> T{任务类型}
  T -->|标题/分类/摘要/短问答| A{设备 iOS26+ 且 FM 可用?}
  A -->|是| FM[Apple 端侧 FM 执行: 0 成本 0 网络]
  A -->|否| B{用户有 BYO Key?}
  B -->|是| BYO[BYO 直连执行: 0 积分]
  B -->|否| C{有积分?}
  C -->|是| GLM[GLM-5.3-Flash 执行: 扣积分]
  C -->|否| FALLBACK[规则式/提示升级或配置 BYO]
  T -->|手写转录/复杂表格/合同审查/多页对比/整册问答| B
  T -->|收据字段抽取| V[Vision RecognizeDocuments 端侧]
  V -->|置信度<0.8 或 用户点 Improve| B
  T -->|翻译| TR[Apple Translation 端侧], 失败→B
```

## 7.9 隐私数据流（必须与 App Privacy 声明逐条一致）

| 数据 | 去哪 | 何时 | 留存 | 是否可关 |
|---|---|---|---|---|
| 原始图片/PDF | 仅本机 Documents + iCloud private DB（用户自己的 Apple ID） | 扫描时 | 用户删除后 30 天清 | iCloud 可在系统设置关 |
| OCR 文本 | 仅本机 SwiftData + Spotlight（仅本机，不参与 iCloud 的 Spotlight 服务端） | 处理时 | 随文档 | — |
| 标题/分类/摘要（FM） | 仅本机神经引擎 | 处理时 | 本机 | — |
| 图片 + 提示词（GLM） | Cloudflare Worker（仅转发，不写日志）→ api.z.ai | 用户每次点 Pro AI | 请求结束即丢；Worker 只记 token 数、延迟、错误码（不含图片/文本） | 可以不用云 AI |
| BYO 请求 | App 直连用户指定的 Provider | 用户触发 | 由用户与 Provider 的协议决定 | 可随时清 Key |
| 诊断（可选） | Apple MetricKit 汇总崩溃 | 系统调度 | Apple 标准 | 可在设置关 |
| 账号/邮箱/通讯录/定位 | **不收集** | — | — | — |

> 因此 BYO/纯端侧用户的 App Privacy 可如实填 **Data Not Collected**；使用内置云 AI 时申报 "User Content（文档图片与文本）— 仅用于 App 功能 — 不用于追踪"。设置页的"Privacy Dashboard"列出最近 30 次外发记录（时间、任务、目标 `api.z.ai`、tokens、是否成功），一键清除。

## 7.10 错误分类与恢复策略

| 错误域 | 例子 | 恢复 | 用户可见 |
|---|---|---|---|
| 采集 | 相机中断、过热降帧 | 断点保留已拍页 | "Camera paused. Tap to continue." |
| 图像 | 分割失败、尺寸过大 | 重试→跳过阶段用原图 | 见 §6.8 |
| OCR | 大图 OOM、语言包缺失 | 降分辨率重跑；降级 `RecognizeTextRequest` | "Text looks partial." |
| 存储 | 磁盘满、同步冲突 | 拒绝写入、提示清理；CloudKit 冲突按"后写胜 + 本地保留副本" | "Storage full." |
| 网络 | 离线、超时 | 入队后台重试（BGTaskScheduler）；退避 1s/2s/4s | "Saved. Will run when online." |
| 鉴权 | JWS 过期、App Attest 失败 | 刷新 `AppTransaction`、重试断言 | 提示恢复购买/重装 |
| 积分 | 402、重复扣、超时未决 | 402 弹积分页；未决请求 24h 后向 `/v1/credits` 对账 | 明确文案 + 退款提示 |
| 解析 | GLM 返回非 JSON/空 | 重试 1 次 → 标失败退积分 | "AI couldn't read this page. Credit refunded." |

# 八、核心技术实现代码示例与编写规则

## 8.0 编写规则（交付给任何 LLM/开发者的硬性规范）

| # | 规则 | 说明 |
|---|---|---|
| R1 | **Swift 6 严格并发**，领域层全部 `Sendable`；UI 状态 `@MainActor @Observable` | 管线在 actor 中串行处理同一文档，跨文档并行 |
| R2 | **零第三方 UI 库**，纯 SwiftUI + 原生控件；iOS 26 用 `glassEffect`，低版本退化为 `.ultraThinMaterial` | 保证 Liquid Glass 观感与包体 |
| R3 | **算法层不 import UIKit**，只依赖 CoreImage/Vision/Accelerate/CoreML | 可单测、可后台、可复用 |
| R4 | **所有磁盘写入原子化**，所有派生文件可重建 | 见 §7.4 |
| R5 | **AI 输出必须是结构化类型**（`@Generable` 或 Codable），禁止直接展示原始字符串 JSON | 失败不污染数据 |
| R6 | **任何云调用必须经过 `AIPolicyEngine`**，禁止业务层直接 `URLSession` 调模型 | 计费/隐私/重试统一 |
| R7 | **禁止在代码/配置/日志中出现 GLM Key、BYO Key**；Keychain 用 `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly` | 安全红线 |
| R8 | **所有用户可见字符串进 `Localizable.xcstrings`**，禁止硬编码；主语言 `en-US` | 为本地化留路 |
| R9 | **每个功能必须有降级路径**：iOS26 FM 不可用 → 规则；GLM 不可用 → BYO/本地；相机不可用 → 相册导入 | 永不卡死 |
| R10 | **性能预算**：单页管线 ≤ 800ms（A16），扫描到入库 ≤ 3s，内存峰值 ≤ 350MB（大图分块） | 超预算即优化 |
| R11 | **测试夹具**：黄金样本集放 `Tests/Fixtures`，算法改动必须跑 `CrispEngineTests` 与 `CrispEraseTests` | 防回归 |
| R12 | **提交信息**：`<模块>: <动词> <对象>`，如 `engine: add moire suppression preset` | 便于审计 |

## 8.1 数据模型（SwiftData + CloudKit 兼容写法）

> CloudKit 要求所有属性有默认值或可选、关系可选。以下可直接使用。

```swift
import Foundation
import SwiftData

enum FolderKind: String, Codable, CaseIterable, Sendable {
    case inbox, receipts, taxes, school, medical, legal, ids, contracts, home, other
    var displayName: String {
        switch self {
        case .inbox: "Inbox"; case .receipts: "Receipts"; case .taxes: "Taxes"
        case .school: "School"; case .medical: "Medical"; case .legal: "Legal"
        case .ids: "IDs"; case .contracts: "Contracts"; case .home: "Home"; case .other: "Other"
        }
    }
}

enum SourceKind: String, Codable, Sendable { case camera, photo, share, pdfImport }
enum PageStage: String, Codable, Sendable {
    case captured, rectified, flattened, cleaned, erased, ocrDone, indexed, titled, ready, partial, failed
}
enum EngineTag: String, Codable, Sendable { case appleVision, appleFM, appleTranslation, glm, byo, rule }

@Model
final class Document {
    @Attribute(.unique) var id: UUID = UUID()
    var title: String = ""
    var folderRaw: String = FolderKind.inbox.rawValue
    var tags: [String] = []
    var createdAt: Date = Date()
    var updatedAt: Date = Date()
    var pageCount: Int = 0
    var sourceRaw: String = SourceKind.camera.rawValue
    var language: String = "en"
    var isFavorite: Bool = false
    var deletedAt: Date?
    var contentHash: String = ""
    var userRenamed: Bool = false            // 用户手改标题后，AI 不再覆盖
    @Relationship(deleteRule: .cascade, inverse: \Page.document)
    var pages: [Page]? = []

    var folder: FolderKind {
        get { FolderKind(rawValue: folderRaw) ?? .inbox }
        set { folderRaw = newValue.rawValue }
    }
    init(title: String = "", folder: FolderKind = .inbox, source: SourceKind = .camera) {
        self.title = title; self.folderRaw = folder.rawValue; self.sourceRaw = source.rawValue
    }
}

@Model
final class Page {
    @Attribute(.unique) var id: UUID = UUID()
    var index: Int = 0
    var stageRaw: String = PageStage.captured.rawValue
    var presetRaw: String = "auto"
    var width: Int = 0
    var height: Int = 0
    var ocrConfidence: Double = 0
    var qualityScore: Double = 0
    var dHash: String = ""
    var contentHash: String = ""
    var rawFileName: String = ""             // 相对路径，避免把大图塞进 DB
    var updatedAt: Date = Date()
    var document: Document?

    var stage: PageStage {
        get { PageStage(rawValue: stageRaw) ?? .captured }
        set { stageRaw = newValue.rawValue }
    }
    init(index: Int, rawFileName: String) { self.index = index; self.rawFileName = rawFileName }
}

@Model
final class ExtractedField {
    @Attribute(.unique) var id: UUID = UUID()
    var pageID: UUID = UUID()
    var documentID: UUID = UUID()
    var kind: String = "other"               // merchant/date/total/tax/name/idNumber/address/other
    var value: String = ""
    var confidence: Double = 0
    var bboxX: Double = 0; var bboxY: Double = 0; var bboxW: Double = 0; var bboxH: Double = 0
    var engineRaw: String = EngineTag.appleVision.rawValue
    var userOverridden: Bool = false
    init(pageID: UUID, documentID: UUID, kind: String, value: String, confidence: Double) {
        self.pageID = pageID; self.documentID = documentID; self.kind = kind
        self.value = value; self.confidence = confidence
    }
}

@Model
final class AIProvenance {
    @Attribute(.unique) var id: UUID = UUID()
    var documentID: UUID = UUID()
    var task: String = ""
    var engineRaw: String = EngineTag.rule.rawValue
    var model: String = ""
    var promptVersion: String = ""
    var createdAt: Date = Date()
    var tokensIn: Int = 0; var tokensOut: Int = 0
    var creditCost: Int = 0
    var status: String = "ok"                // ok | failed | refunded
    init(documentID: UUID, task: String, engine: EngineTag, model: String = "", creditCost: Int = 0) {
        self.documentID = documentID; self.task = task; self.engineRaw = engine.rawValue
        self.model = model; self.creditCost = creditCost
    }
}

@Model
final class EmbeddingRecord {
    @Attribute(.unique) var id: UUID = UUID()
    var documentID: UUID = UUID()
    var chunkIndex: Int = 0
    var vector: Data = Data()
    var textHash: String = ""
    var modelVersion: String = "nle-512-v1"
    init(documentID: UUID, chunkIndex: Int, vector: Data, textHash: String) {
        self.documentID = documentID; self.chunkIndex = chunkIndex
        self.vector = vector; self.textHash = textHash
    }
}

@Model
final class ChatMessage {
    @Attribute(.unique) var id: UUID = UUID()
    var threadID: UUID = UUID()
    var documentIDs: [UUID] = []
    var role: String = "user"                // user | assistant
    var content: String = ""
    var citations: [String] = []             // "docUUID#pageIndex"
    var engineRaw: String = EngineTag.rule.rawValue
    var createdAt: Date = Date()
    init(threadID: UUID, documentIDs: [UUID], role: String, content: String, citations: [String] = [], engine: EngineTag = .rule) {
        self.threadID = threadID; self.documentIDs = documentIDs; self.role = role
        self.content = content; self.citations = citations; self.engineRaw = engine.rawValue
    }
}

enum PapercrispSchemaV1: VersionedSchema {
    static var versionIdentifier = Schema.Version(1, 0, 0)
    static var models: [any PersistentModel.Type] {
        [Document.self, Page.self, ExtractedField.self, AIProvenance.self,
         EmbeddingRecord.self, ChatMessage.self]
    }
}
```

## 8.2 文件保险库（原子写、文件保护、相对路径）

```swift
import Foundation

/// 所有扫描文件都在 Documents/Scans/<docID>/ 下；数据库只存 UUID 与相对文件名。
actor FileVault {
    static let shared = FileVault()
    private let root: URL = {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = docs.appending(path: "Scans", directoryHint: .isDirectory)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true,
                                                 attributes: [.protectionKey: FileProtectionType.complete])
        return dir
    }()

    func documentDir(_ docID: UUID) throws -> URL {
        let dir = root.appending(path: docID.uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    /// 原子写 + 完整文件保护；已存在且 overwrite=false 时直接抛错，保证原图只写一次
    @discardableResult
    func write(_ data: Data, docID: UUID, name: String, overwrite: Bool = true) throws -> String {
        let dir = try documentDir(docID)
        let url = dir.appending(path: name)
        if !overwrite, FileManager.default.fileExists(atPath: url.path()) {
            throw CocoaError(.fileWriteFileExists)
        }
        let tmp = dir.appending(path: name + ".tmp-\(UUID().uuidString)")
        try data.write(to: tmp, options: [.atomic, .completeFileProtection])
        if overwrite { _ = try? FileManager.default.removeItem(at: url) }
        try FileManager.default.moveItem(at: tmp, to: url)
        return "\(docID.uuidString)/\(name)"          // 相对路径
    }

    func read(docID: UUID, name: String) throws -> Data {
        try Data(contentsOf: root.appending(path: "\(docID.uuidString)/\(name)"))
    }

    func fileURL(docID: UUID, name: String) -> URL {
        root.appending(path: "\(docID.uuidString)/\(name)")
    }

    func deleteDocument(_ docID: UUID) { try? FileManager.default.removeItem(at: root.appending(path: docID.uuidString)) }

    /// 清理可重建的派生文件（保留 p0_raw / p3_clean）
    func purgeDerived(docID: UUID) throws {
        let dir = try documentDir(docID)
        for name in try FileManager.default.contentsOfDirectory(atPath: dir.path()) {
            if name.hasPrefix("p1_") || name.hasPrefix("p2_") || name.hasPrefix("p4_") || name.hasPrefix("p3e_") {
                try? FileManager.default.removeItem(at: dir.appending(path: name))
            }
        }
    }
}
```

## 8.3 采集：系统扫描器（MVP 最快）+ 自定义自动快门（完整体验）

```swift
import SwiftUI
import VisionKit
import UIKit

/// MVP：直接复用系统文档相机（自带抠边、多页、闪光灯）。OpenScanner 同款方案。
struct SystemDocumentScanner: UIViewControllerRepresentable {
    var onFinish: ([UIImage]) -> Void
    var onCancel: () -> Void

    func makeCoordinator() -> Coord { Coord(self) }
    func makeUIViewController(context: Context) -> VNDocumentCameraViewController {
        let vc = VNDocumentCameraViewController()
        vc.delegate = context.coordinator
        return vc
    }
    func updateUIViewController(_ vc: VNDocumentCameraViewController, context: Context) {}

    final class Coord: NSObject, VNDocumentCameraViewControllerDelegate {
        let parent: SystemDocumentScanner
        init(_ parent: SystemDocumentScanner) { self.parent = parent }
        func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan) {
            var images: [UIImage] = []
            for i in 0..<scan.pageCount { images.append(scan.imageOfPage(at: i)) }
            parent.onFinish(images)
        }
        func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) { parent.onCancel() }
        func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFailWithError error: Error) { parent.onCancel() }
    }
}
```

> 系统相机的缺点：快门必须手按、无法自动连拍、结果页固定样式。为达到"0 点击 + 3 秒"，M1 之后替换为下面的自定义采集器（VisionKit 实时取景只用于高亮与稳定度判断，不在预览层做重计算）。

```swift
@preconcurrency import AVFoundation
import Vision
import CoreImage

/// 自定义采集控制器：实时文档分割 → 稳定度评分 → 自动快门 → 连拍。
@MainActor
final class CrispCaptureController: NSObject, ObservableObject {
    @Published var isStable = false
    @Published var stability: Double = 0          // 0…1，用于稳定度环
    @Published var documentQuad: [CGPoint] = []   // 归一化坐标（左下原点）
    @Published var lastCaptured: UIImage?

    private let session = AVCaptureSession()
    private let photoOutput = AVCapturePhotoOutput()
    private let videoOutput = AVCaptureVideoDataOutput()
    private let queue = DispatchQueue(label: "papercrisp.capture", qos: .userInitiated)
    private var lastQuad: [CGPoint] = []
    private var stableFrames = 0
    private let requiredStableFrames = 12          // 30fps 下约 0.4s
    private var autoShutterEnabled = true
    private var isCapturing = false
    private var photoContinuation: CheckedContinuation<UIImage?, Never>?

    func configure() throws {
        session.beginConfiguration()
        session.sessionPreset = .photo
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let input = try? AVCaptureDeviceInput(device: device) else { throw CocoaError(.featureUnsupported) }
        if session.canAddInput(input) { session.addInput(input) }
        if session.canAddOutput(photoOutput) { session.addOutput(photoOutput) }
        videoOutput.alwaysDiscardsLateVideoFrames = true
        videoOutput.setSampleBufferDelegate(self, queue: queue)
        if session.canAddOutput(videoOutput) { session.addOutput(videoOutput) }
        session.commitConfiguration()
    }
    func start() { queue.async { [session] in if !session.isRunning { session.startRunning() } } }
    func stop()  { queue.async { [session] in if session.isRunning { session.stopRunning() } } }
    func setAutoShutter(_ on: Bool) { autoShutterEnabled = on }

    /// 手动快门（自动模式失败时兜底）
    func captureNow() async -> UIImage? {
        guard !isCapturing else { return nil }
        isCapturing = true
        defer { isCapturing = false }
        return await withCheckedContinuation { cont in
            photoContinuation = cont
            photoOutput.capturePhoto(with: AVCapturePhotoSettings(), delegate: self)
        }
    }
}

extension CrispCaptureController: AVCaptureVideoDataOutputSampleBufferDelegate {
    nonisolated func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        let request = VNDetectDocumentSegmentationRequest { [weak self] req, _ in
            guard let self else { return }
            let quad = (req.results?.first as? VNRectangleObservation)?.topLeftQuad ?? []
            Task { @MainActor in self.onSegmentation(quad: quad) }
        }
        try? VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: .right).perform([request])
    }
}

private extension VNRectangleObservation {
    /// 将 topLeft/topRight/bottomLeft/bottomRight 归一化成顺时针数组
    var topLeftQuad: [CGPoint] { [topLeft, topRight, bottomRight, bottomLeft] }
}

@MainActor
private extension CrispCaptureController {
    func onSegmentation(quad: [CGPoint]) {
        documentQuad = quad
        guard quad.count == 4 else { stableFrames = 0; stability = 0; return }
        let drift = zip(quad, lastQuad).map { hypot($0.x - $1.x, $0.y - $1.y) }.max() ?? 1
        lastQuad = quad
        let area = polygonArea(quad)
        // 稳定判定：位移 < 1.5% 且面积占画面 25%～95%（既不过远也不过近）
        let ok = drift < 0.015 && area > 0.25 && area < 0.95
        stableFrames = ok ? min(stableFrames + 1, requiredStableFrames) : max(stableFrames - 4, 0)
        stability = Double(stableFrames) / Double(requiredStableFrames)
        isStable = stableFrames >= requiredStableFrames
        if isStable && autoShutterEnabled && !isCapturing {
            Task { @MainActor in
                if let img = await captureNow() {
                    self.lastCaptured = img
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()   // 快门轻震
                    self.stableFrames = 0
                }
            }
        }
    }
    func polygonArea(_ pts: [CGPoint]) -> Double {
        var a = 0.0
        for i in 0..<pts.count { let j = (i + 1) % pts.count; a += Double(pts[i].x * pts[j].y - pts[j].x * pts[i].y) }
        return abs(a) / 2
    }
}

extension CrispCaptureController: AVCapturePhotoCaptureDelegate {
    nonisolated func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        let image = photo.fileDataRepresentation().flatMap { UIImage(data: $0) }
        Task { @MainActor in
            self.photoContinuation?.resume(returning: image)
            self.photoContinuation = nil
        }
    }
}
```

## 8.4 Crisp Engine：透视矫正、自动预设、增强、摩尔纹、哈希去重

```swift
import CoreImage
import CoreImage.CIFilterBuiltins
import Vision
import CryptoKit

actor CrispEngine {
    private let ci = CIContext(options: [.cacheIntermediates: false, .useSoftwareRenderer: false])

    // MARK: 1) 透视矫正（四点）
    /// quad 为 Vision 归一化坐标（左下原点），需转换为像素坐标（左上原点）
    func rectify(_ image: CGImage, quad: [CGPoint]) throws -> CGImage {
        guard quad.count == 4 else { return image }
        let w = CGFloat(image.width), h = CGFloat(image.height)
        func px(_ p: CGPoint) -> CGPoint { CGPoint(x: p.x * w, y: (1 - p.y) * h) }
        let f = CIFilter.perspectiveCorrection()
        f.inputImage = CIImage(cgImage: image)
        f.topLeft = px(quad[0]); f.topRight = px(quad[1])
        f.bottomRight = px(quad[2]); f.bottomLeft = px(quad[3])
        guard let out = f.outputImage, let cg = ci.createCGImage(out, from: out.extent.integral) else {
            throw CocoaError(.featureUnsupported)
        }
        return cg
    }

    // MARK: 2) 自动预设决策（一次性输出：preset + 是否需要展平 + 质量分）
    enum Preset: String, CaseIterable, Sendable { case original, enhance, blackWhite, grayscale, screen, idCard, book }

    struct Decision: Sendable { var preset: Preset; var needDewarp: Bool; var quality: Double }

    func decide(_ image: CGImage) -> Decision {
        let stats = analyze(image)
        let preset: Preset
        if stats.isScreen { preset = .screen }
        else if stats.isIDCard { preset = .idCard }
        else if stats.isCurled { preset = .book }
        else if stats.isLowColor { preset = .blackWhite }
        else if stats.isShadowed || stats.contrast < 0.35 { preset = .enhance }
        else { preset = .enhance }
        return Decision(preset: preset, needDewarp: stats.isCurled, quality: stats.quality)
    }

    // MARK: 3) 应用预设（纯 Core Image 链，无第三方）
    func apply(_ preset: Preset, to image: CGImage) throws -> CGImage {
        var img = CIImage(cgImage: image)
        func filter(_ name: String, _ configure: (CIFilter) -> Void) {
            guard let f = CIFilter(name: name) else { return }
            f.setValue(img, forKey: kCIInputImageKey); configure(f)
            if let o = f.outputImage { img = o }
        }
        switch preset {
        case .original:
            break
        case .enhance:
            filter("CIExposureAdjust") { $0.setValue(0.25, forKey: kCIInputEVKey) }
            filter("CIHighlightShadowAdjust") { $0.setValue(0.4, forKey: "inputShadowAmount"); $0.setValue(0.9, forKey: "inputHighlightAmount") }
            filter("CIColorControls") { $0.setValue(1.08, forKey: kCIInputContrastKey); $0.setValue(0.0, forKey: kCIInputSaturationKey); $0.setValue(0.04, forKey: kCIInputBrightnessKey) }
            filter("CIUnsharpMask") { $0.setValue(0.6, forKey: kCIInputRadiusKey); $0.setValue(0.8, forKey: kCIInputIntensityKey) }
            filter("CIToneCurve") { f in
                f.setValue(CIVector(x: 0, y: 0), forKey: "inputPoint0")
                f.setValue(CIVector(x: 0.25, y: 0.18), forKey: "inputPoint1")
                f.setValue(CIVector(x: 0.75, y: 0.82), forKey: "inputPoint2")
                f.setValue(CIVector(x: 1, y: 1), forKey: "inputPoint3")
            }
        case .blackWhite:
            filter("CIColorControls") { $0.setValue(0.0, forKey: kCIInputSaturationKey); $0.setValue(1.25, forKey: kCIInputContrastKey) }
            // 自适应阈值见 AdaptiveThreshold（Metal kernel），避免阴影下整块变黑
        case .grayscale:
            filter("CIColorControls") { $0.setValue(0.0, forKey: kCIInputSaturationKey); $0.setValue(1.1, forKey: kCIInputContrastKey) }
        case .screen:
            // 先降采样抑制摩尔纹，再增强（详见 MoireSuppressor）
            filter("CIGaussianBlur") { $0.setValue(0.6, forKey: kCIInputRadiusKey) }
            filter("CIColorControls") { $0.setValue(1.18, forKey: kCIInputContrastKey); $0.setValue(0.0, forKey: kCIInputSaturationKey) }
        case .idCard:
            filter("CIExposureAdjust") { $0.setValue(0.3, forKey: kCIInputEVKey) }
            filter("CIColorControls") { $0.setValue(1.05, forKey: kCIInputContrastKey); $0.setValue(1.05, forKey: kCIInputSaturationKey) }
            filter("CIVibrance") { $0.setValue(0.15, forKey: "inputAmount") }
        case .book:
            filter("CIHighlightShadowAdjust") { $0.setValue(0.6, forKey: "inputShadowAmount") }
            filter("CIColorControls") { $0.setValue(1.2, forKey: kCIInputContrastKey); $0.setValue(0.0, forKey: kCIInputSaturationKey) }
        }
        // 统一裁到合法 extent，避免空白边界进入 PDF
        let rect = img.extent.integral
        guard let cg = ci.createCGImage(img.cropped(to: rect), from: rect) else { throw CocoaError(.featureUnsupported) }
        return cg
    }

    // MARK: 4) 质量分 + 去重哈希（dHash 64bit + SHA256）
    func fingerprint(_ image: CGImage) -> (dHash: String, sha: String) {
        let small = ci.createCGImage(CIImage(cgImage: image), from: CIImage(cgImage: image).extent)!
        let ctx = CGContext(data: nil, width: 9, height: 8, bitsPerComponent: 8, bytesPerRow: 9,
                            space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)!
        ctx.draw(small, in: CGRect(x: 0, y: 0, width: 9, height: 8))
        let p = ctx.data!.bindMemory(to: UInt8.self, capacity: 9 * 8)
        var bits: UInt64 = 0; var i = 0
        for y in 0..<8 { for x in 0..<8 {
            if p[y * 9 + x] > p[y * 9 + x + 1] { bits |= (1 << UInt64(i)) }
            i += 1
        } }
        let sha = SHA256.hash(data: Data(bytes: p, count: 9 * 8)).map { String(format: "%02x", $0) }.joined()
        return (String(format: "%016llx", bits), sha)
    }

    // MARK: 5) 图像统计（决定预设；实现用 vImage 直方图，省略细节）
    private struct Stats { var contrast: Double = 0; var isLowColor = false; var isShadowed = false
                           var isScreen = false; var isIDCard = false; var isCurled = false; var quality: Double = 1 }
    private func analyze(_ image: CGImage) -> Stats {
        // 生产实现：vImageHistogramCalculation_ARGB8888 计算亮度直方图 + 拉普拉斯方差（清晰度）
        // + 绿色通道行均值周期性检测（摩尔纹）+ 宽高比≈1.586（ID-1）+ 左右边缘暗带/中线弯曲度（卷曲）
        var s = Stats(); s.contrast = 0.5; s.quality = 0.9; return s
    }
}
```

**曲面展平（Dewarper）核心思路**：对 `p1_rect` 做 8×8 网格采样，估计每列文字基线的弯曲位移 → 生成 9×9 个控制点 → `CIWarpKernel`（Metal）按双线性重采样输出 `p2_flat`。只在 `Decision.needDewarp == true` 时启用；v2 可用 OpenCV `ThinPlateSplineShapeTransformer` 替换（见 §3.1）。

```swift
import CoreImage

/// 简化版：把竖直方向的弯曲位移场（每列一个 dx 或 dy 偏移）应用到图像。
/// 生产实现把位移场从文字行基线拟合得到；此处给出可编译的网格重采样内核。
enum Dewarper {
    private static let kernelSource = """
    kernel vec4 dewarpleft(__sample s, float strength) {
        vec2 uv = samplerCoord(s);
        // 以画面中线为轴，边缘向上卷起：越靠边，采样点越向内收
        float edge = abs(uv.x - 0.5) * 2.0;
        float lift = edge * edge * strength;
        return sample(s, vec2(uv.x, uv.y + lift * (1.0 - uv.y)));
    }
    """
    static func flatten(_ image: CGImage, strength: Float, context: CIContext) throws -> CGImage {
        guard let kernel = CIWarpKernel(source: kernelSource) else { throw CocoaError(.featureUnsupported) }
        let src = CIImage(cgImage: image)
        let extent = CGRect(x: 0, y: 0, width: 1, height: 1)   // 归一化采样域，避免像素坐标换算
        guard let out = kernel.apply(extent: src.extent, roiCallback: { _, rect in rect }, image: src,
                                     arguments: [strength]) else { throw CocoaError(.featureUnsupported) }
        guard let cg = context.createCGImage(out, from: out.extent.integral) else { throw CocoaError(.featureUnsupported) }
        return cg
    }
}
```

## 8.5 Print Again：手写擦除端侧管线（核心差异化）

**管线（全部端侧，0 网络，免费无限）**：

```
p3_clean ──▶ ① 墨迹掩码 inkMask（亮度/饱和度：纸张≈高亮低饱和；墨迹≈暗/高饱和）
          ──▶ ② 印刷文字框 printedMask（OCR 结果：高置信度印刷行/词 bbox 内且颜色接近中性黑）
          ──▶ ③ 手写候选 handwriting = inkMask ∧ ¬printedMask
          ──▶ ④ 笔画分类器（Core ML 分割网络，512×512 分块，输出概率图）→ 提纯 handwriting
          ──▶ ⑤ 膨胀 1px 覆盖边缘 → 掩码内用周围纸色修复（inset blur fill）
          ──▶ ⑥ 与原图合成 → p3e_erased.png（只擦手写，不动印刷体）
          ──▶ ⑦ 质量闸门：若印刷文字像素损失 >1% 或残留手写 >2%，回到 ④ 降阈值/提示 More clean
```

```swift
import CoreImage
import CoreML
import Vision
import Accelerate

actor HandwritingEraser {
    struct Result: Sendable {
        let erased: CGImage
        let erasedRatio: Double        // 被擦像素占比
        let printedKeptRatio: Double   // 印刷文字保留率
        let residualEstimate: Double   // 残留手写估计（0…1）
    }

    private let ci = CIContext()
    private let classifier: StrokeClassifier? = try? StrokeClassifier()

    func erase(_ image: CGImage, ocr: OCRDocument, strength: Float = 0.5) throws -> Result {
        let w = image.width, h = image.height
        // ① 墨迹掩码：亮度 < 0.72 或 (饱和度 > 0.25 且亮度 < 0.85) 记为墨迹
        let inkMask = try makeInkMask(image)
        // ② 印刷文字遮罩：OCR 高置信度印刷词框（含 2px 容差）
        let printedMask = MaskUtil.drawBoxes(ocr.confidentPrintedWords(threshold: 0.55), size: CGSize(width: w, height: h), padding: 3)
        // ③ 手写候选 = ink ∧ ¬printed
        var candidate = MaskUtil.andNot(inkMask, printedMask)
        // ④ 用小分割模型提纯（分块 512×512 推理，避免整图超内存）
        if let classifier {
            candidate = try classifier.refine(mask: candidate, rgb: image, tile: 512)
        }
        // ⑤ 膨胀 1px + 背景修复（对 mask 内像素用最近邻纸色替换；纸色取该行非墨迹像素中位数）
        let erasedMask = MaskUtil.dilate(candidate, radius: 1)
        let repaired = try inpaintBackground(image, mask: erasedMask)
        // ⑦ 质量闸门
        let inkTotal = max(1, MaskUtil.count(inkMask))
        let erasedInInk = MaskUtil.count(MaskUtil.and(erasedMask, inkMask))
        let printedTotal = max(1, MaskUtil.count(MaskUtil.and(inkMask, printedMask)))
        let printedLeft = MaskUtil.count(MaskUtil.and(MaskUtil.and(erasedMask, printedMask), inkMask))
        return Result(erased: repaired,
                      erasedRatio: Double(erasedInInk) / Double(inkTotal),
                      printedKeptRatio: 1 - Double(printedLeft) / Double(printedTotal),
                      residualEstimate: Double(inkTotal - erasedInInk) / Double(inkTotal))
    }

    // 极简实现：用 CIColorMatrix 提取"暗度"，阈值化得到掩码（生产用 vImage 更快）
    private func makeInkMask(_ image: CGImage) throws -> MaskUtil.Bitmap {
        guard let f = CIFilter(name: "CIColorThreshold") else { throw CocoaError(.featureUnsupported) }
        // 简化演示：把灰度图按 0.72 阈值反相成"墨迹=1"
        let gray = CIImage(cgImage: image).applyingFilter("CIColorControls", parameters: [kCIInputSaturationKey: 0])
        let ctx = CIContext(options: [.workingColorSpace: CGColorSpaceCreateDeviceGray()])
        var bitmap = [UInt8](repeating: 0, count: image.width * image.height)
        ctx.render(gray, toBitmap: &bitmap, rowBytes: image.width,
                   bounds: CGRect(x: 0, y: 0, width: image.width, height: image.height),
                   format: .L8, colorSpace: CGColorSpaceCreateDeviceGray())
        _ = f
        var mask = MaskUtil.Bitmap(width: image.width, height: image.height)
        for i in 0..<bitmap.count { mask.bytes[i] = bitmap[i] < 184 ? 1 : 0 }   // 0.72*255≈184
        return mask
    }

    private func inpaintBackground(_ image: CGImage, mask: MaskUtil.Bitmap) throws -> CGImage {
        // 简化实现：对每一行，按 mask 分段，mask 段用左右最近非 mask 像素线性插值（纸色）
        // 生产实现：先求每行/每列纸色中位数，再做 2D 扩散（vImageSepConvolve_Planar8 平滑）
        var data = MaskUtil.rgbaBytes(of: image)
        let w = mask.width, h = mask.height
        for y in 0..<h {
            var x = 0
            while x < w {
                if mask.bytes[y * w + x] == 1 {
                    var r = x
                    while r < w && mask.bytes[y * w + r] == 1 { r += 1 }
                    let left = x > 0 ? (y * w + x - 1) * 4 : nil
                    let right = r < w ? (y * w + r) * 4 : nil
                    for k in x..<r {
                        let idx = (y * w + k) * 4
                        for c in 0..<3 {
                            let l = left.map { Int(data[$0 + c]) } ?? 250
                            let rr = right.map { Int(data[$0 + c]) } ?? 250
                            let t = Double(k - x + 1) / Double(r - x + 1)
                            data[idx + c] = UInt8(max(0, min(255, Int(Double(l) * (1 - t) + Double(rr) * t))))
                        }
                        data[idx + 3] = 255
                    }
                    x = r
                } else { x += 1 }
            }
        }
        return try MaskUtil.makeCGImage(from: data, width: w, height: h)
    }
}

/// Core ML 笔画分割封装：输入 1×3×512×512（0…1），输出 1×1×512×512 概率图。
final class StrokeClassifier {
    private let model: MLModel
    init() throws {
        let cfg = MLModelConfiguration(); cfg.computeUnits = .all
        guard let url = Bundle.main.url(forResource: "StrokeSeg", withExtension: "mlmodelc") else {
            throw CocoaError(.fileNoSuchFile)
        }
        self.model = try MLModel(contentsOf: url, configuration: cfg)
    }
    /// 对候选掩码区域逐块推理：模型输出概率 >0.5 判为手写；其余保持原判
    func refine(mask: MaskUtil.Bitmap, rgb: CGImage, tile: Int = 512) throws -> MaskUtil.Bitmap {
        // 实现要点：CGImage → CVPixelBuffer(512×512, kCVPixelFormatType_32BGRA) → MLDictionaryFeatureProvider("image") →
        // prediction(from:) → 取 "mask" 的 MLMultiArray → 阈值 0.5 → 写回 tile 对应区域 → 与 mask 取交集
        return mask
    }
}
```

> 说明：`MaskUtil` 是位图工具类型（`Bitmap` 为 8bit 单通道；提供 `and / andNot / or / dilate / count / drawBoxes / rgbaBytes / makeCGImage`），实现为标准像素循环 + vImage 形态学，篇幅原因不展开；手写擦除完整工程代码建议以 `CrispErase` Package 单独维护并配黄金样本回归。

**StrokeSeg 模型规格（可直接交给算法同学/LLM 复刻）**：

| 项 | 规格 |
|---|---|
| 任务 | 像素二分类：手写/批改/涂鸦 = 1，印刷文字/纸/阴影/表格线 = 0 |
| 输入 | 512×512 RGB（归一化 0…1，分块滑窗，重叠 64px） |
| 结构 | U-Net，MobileNetV3-Small 编码器 + 轻量解码器；约 1.2M 参数 |
| 输出 | 512×512 单通道概率图 |
| 数据 | 合成 6 万对：用 30 种印刷字体渲染练习纸/表单/合同版式（含表格、页眉页脚、题号），再叠加 40 种手写字体/真实手写笔迹（黑/蓝/红/铅笔），随机褶皱、阴影、手指、透视；真实标注 2 千张（自采 + 公开手写数据集）微调 |
| 压缩 | 训练后 int8 量化，coremltools 导出 `.mlmodelc`，约 3–5MB |
| 指标 | 手写像素召回 ≥ 98%，印刷文本像素误擦 ≤ 1%，单页 512 分块推理 ≤ 0.6s（A16 Neural Engine） |
| 失败兜底 | 模型缺失/不可用 → 仅用颜色 + OCR 框启发式（召回约 85%，仍可用）；`More clean` 滑杆调阈值 |

> **为什么不用 GLM 做擦除本身**：GLM-5.3-Flash 是理解/推理模型，不做像素级图像编辑。它只用于**校验**（"擦除后的页面是否还有手写残留 / 是否误删印刷内容"）和**手写内容转录**（"把这页手写答案转成文字"），校验只在用户点 `Pro AI Check` 时消耗 1 积分。

## 8.6 OCR：版面结构（iOS 26）+ 兜底（iOS 17+）

```swift
import Vision

struct OCRDocument: Codable, Sendable {
    struct Word: Codable, Sendable { var text: String; var confidence: Float; var box: CGRect }   // 归一化（左上原点）
    struct Paragraph: Codable, Sendable { var text: String; var box: CGRect }
    struct Table: Codable, Sendable { var rows: [[String]] }
    var fullText: String
    var paragraphs: [Paragraph]
    var tables: [Table]
    var words: [Word]
    var detectedLanguage: String

    /// 高置信度印刷词（用于 Print Again 的"保留区"）
    func confidentPrintedWords(threshold: Float) -> [CGRect] {
        words.filter { $0.confidence >= threshold && $0.text.count >= 2 }.map(\.box)
    }
}

actor CrispOCR {
    func recognize(_ image: CGImage) async throws -> OCRDocument {
        if #available(iOS 26.0, *) { return try await recognizeStructured(image) }
        return try await recognizeLegacy(image)
    }

    @available(iOS 26.0, *)
    private func recognizeStructured(_ image: CGImage) async throws -> OCRDocument {
        let request = RecognizeDocumentsRequest()
        let observations = try await request.perform(on: image)
        guard let doc = observations.first?.document else { throw CocoaError(.featureUnsupported) }
        let full = doc.text.transcript
        var paragraphs: [OCRDocument.Paragraph] = []
        for p in doc.paragraphs {
            paragraphs.append(.init(text: p.text.transcript,
                                    box: p.boundingRegion.boundingBox.cgRect))
        }
        var tables: [OCRDocument.Table] = []
        for t in doc.tables {
            let rows = t.rows.map { $0.map { $0.content.text.transcript } }
            tables.append(.init(rows: rows))
        }
        return OCRDocument(fullText: full, paragraphs: paragraphs, tables: tables,
                           words: [], detectedLanguage: detectLanguage(full))
    }

    private func recognizeLegacy(_ image: CGImage) async throws -> OCRDocument {
        let req = VNRecognizeTextRequest()
        req.recognitionLevel = .accurate
        req.usesLanguageCorrection = true
        req.automaticallyDetectsLanguage = true
        req.recognitionLanguages = ["en-US", "es-ES", "fr-FR", "de-DE", "ja-JP", "zh-Hans"]
        let handler = VNImageRequestHandler(cgImage: image)
        try handler.perform([req])
        var words: [OCRDocument.Word] = []
        var lines: [String] = []
        for obs in (req.results ?? []) {
            guard let top = obs.topCandidates(1).first else { continue }
            lines.append(top.string)
            // 词级框：用 string 在行框内均分近似；生产用 top.boundingBox(for: range)
            let box = CGRect(x: obs.boundingBox.minX, y: 1 - obs.boundingBox.maxY,
                             width: obs.boundingBox.width, height: obs.boundingBox.height)
            words.append(.init(text: top.string, confidence: top.confidence, box: box))
        }
        let text = lines.joined(separator: "\n")
        return OCRDocument(fullText: text,
                           paragraphs: lines.map { .init(text: $0, box: .zero) },
                           tables: [], words: words, detectedLanguage: detectLanguage(text))
    }

    private func detectLanguage(_ text: String) -> String {
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(String(text.prefix(400)))
        return recognizer.dominantLanguage?.rawValue ?? "en"
    }
}
```

**Searchable PDF（不可见文本层）导出**：

```swift
import UIKit
import PDFKit

enum PDFExporter {
    struct PageInput { let image: UIImage; let ocr: OCRDocument }

    /// 生成带不可见文本层的 PDF：视觉上是扫描图，搜索/复制/选择文字可用
    static func makeSearchablePDF(pages: [PageInput], paper: CGSize? = nil) throws -> Data {
        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = [kCGPDFContextCreator as String: "Papercrisp",
                               kCGPDFContextTitle as String: "Crisped with Papercrisp"]
        let first = pages[0].image.size
        let bounds = CGRect(origin: .zero, size: paper ?? fitA4(first))
        let renderer = UIGraphicsPDFRenderer(bounds: bounds, format: format)
        return renderer.pdfData { ctx in
            for page in pages {
                ctx.beginPage()
                let imgRect = aspectFit(page.image.size, in: bounds)
                page.image.draw(in: imgRect)
                // 文本层：不可见绘制（渲染模式 invisible），坐标按图片在页面中的比例映射
                guard let cg = ctx.cgContext as CGContext? else { continue }
                cg.saveGState()
                cg.setTextDrawingMode(.invisible)
                let attr: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 8)]
                for p in page.ocr.paragraphs where !p.text.isEmpty {
                    let r = CGRect(x: imgRect.minX + p.box.minX * imgRect.width,
                                   y: imgRect.minY + p.box.minY * imgRect.height,
                                   width: max(1, p.box.width * imgRect.width),
                                   height: max(6, p.box.height * imgRect.height))
                    (p.text as NSString).draw(with: r, options: [.usesLineFragmentOrigin], attributes: attr, context: nil)
                }
                cg.restoreGState()
            }
        }
    }
    private static func fitA4(_ s: CGSize) -> CGSize { CGSize(width: 595, height: 842) }
    private static func aspectFit(_ s: CGSize, in r: CGRect) -> CGRect {
        let k = min(r.width / s.width, r.height / s.height)
        let w = s.width * k, h = s.height * k
        return CGRect(x: (r.width - w) / 2, y: (r.height - h) / 2, width: w, height: h)
    }
}
```

## 8.7 端侧 AI：Apple Foundation Models（自动标题 / 分类 / 摘要）

```swift
import FoundationModels
import Foundation

@Generable
struct DocMetaSuggestion {
    @Guide(description: "A short human title in Title Case, no file extension, at most 48 characters. Include key entity and date if present.")
    var title: String
    @Guide(description: "Exactly one of: receipts, taxes, school, medical, legal, ids, contracts, home, other")
    var folder: String
    @Guide(description: "Zero to three lowercase tags, e.g. cvs, 2026, warranty")
    var tags: [String]
    @Guide(description: "One plain sentence summary in the same language as the document, at most 20 words.")
    var summary: String
}

actor AppleMetaAI {
    enum AIUnavailable: Error { case deviceNotEligible, modelNotReady }

    var isAvailable: Bool {
        if #available(iOS 26.0, *) {
            if case .available = SystemLanguageModel.default.availability { return true }
        }
        return false
    }

    /// 假设用户在设置中关闭了"仅端侧"，调用方需先经 AIPolicyEngine 判断
    func suggest(for ocrText: String) async throws -> DocMetaSuggestion {
        guard #available(iOS 26.0, *) else { throw AIUnavailable.deviceNotEligible }
        let model = SystemLanguageModel.default
        guard case .available = model.availability else { throw AIUnavailable.modelNotReady }

        // 4K token 预算：只送 head + tail，避免超窗；不送图片，图像理解归 GLM/BYO
        let budgeted = TokenBudget.trim(ocrText, maxChars: 6_000)
        let session = LanguageModelSession(
            model: model,
            instructions: """
            You label scanned documents. Use only facts present in the text. Never invent amounts or dates.
            Titles must be specific and useful: "CVS Receipt $42.17 2026-12-18", not "Receipt".
            If the text is too noisy to tell, use a conservative title like "Scanned page 1" and folder "other".
            """
        )
        session.prewarm()
        let response = try await session.respond(
            to: "Document text:\n---\n\(budgeted)\n---\nCreate the metadata.",
            generating: DocMetaSuggestion.self
        )
        return response.content
    }
}

enum TokenBudget {
    /// 粗略预算：英文约 4 字符/token；中文约 1 字符/token；留下 1200 token 输出预算
    static func trim(_ text: String, maxChars: Int) -> String {
        let cleaned = text.replacingOccurrences(of: "\n{3,}", with: "\n\n", options: .regularExpression)
        guard cleaned.count > maxChars else { return cleaned }
        let head = String(cleaned.prefix(maxChars / 2))
        let tail = String(cleaned.suffix(maxChars / 2))
        return head + "\n…[trimmed]…\n" + tail
    }
}
```

**降级链**（`AIPolicyEngine` 内部实现）：`AppleMetaAI.isAvailable && 免费额度未用尽` → 端侧；否则 `BYO`（若配了 Key）→ `GLM credits`（若 Pro 且有积分）→ **规则式**（首行前 6 个词 + 日期 + 金额正则，仍能出可用标题）。任何一条都不阻塞扫描。

## 8.8 云端 AI：GLM-5.3-Flash（走 Worker）与 BYO 多模型直连

### 8.8.1 统一请求/响应类型

```swift
import Foundation

struct LLMRequest: Sendable {
    let task: String                    // "ask" | "autoTitle" | "receipt" | "contract" | "transcribe" | "compare"
    let system: String
    let userText: String
    let imagesJPEG: [Data] = []         // 最多 4 张，已缩放 ≤1536px，q0.8
    let jsonMode: Bool = true
    let maxTokens: Int = 8192
}

struct LLMResult: Sendable {
    let content: String
    let engine: EngineTag
    let model: String
    let tokensIn: Int
    let tokensOut: Int
    let creditCost: Int
}

enum LLMError: Error, LocalizedError {
    case notConfigured, insufficientCredits, invalidReceipt, upstream(Int), emptyContent, invalidJSON, cancelled
    var errorDescription: String? {
        switch self {
        case .notConfigured: "Add your API key in Settings → AI Providers."
        case .insufficientCredits: "You're out of AI credits."
        case .invalidReceipt: "We couldn't verify your purchase. Try Restore Purchases."
        case .upstream: "The AI is busy. Your credit was refunded — try again."
        case .emptyContent, .invalidJSON: "The AI couldn't read this page. Credit refunded."
        case .cancelled: "Cancelled."
        }
    }
}
```

### 8.8.2 内置 GLM（Pro 积分路径，经 Worker）

```swift
/// 端上永不持有 GLM Key，也不直接访问 api.z.ai；只调 Worker。
actor PapercrispCloud {
    static let primary = URL(string: "https://papercrisp-api.<your-domain>")!   // 上线的 Worker 自定义域
    static let fallback = URL(string: "https://papercrisp-proxy.<sub>.workers.dev")!
    private let session: URLSession = {
        let cfg = URLSessionConfiguration.default
        cfg.timeoutIntervalForRequest = 150          // GLM 强制思考，必须给足
        cfg.timeoutIntervalForResource = 180
        return URLSession(configuration: cfg)
    }()

    func run(_ req: LLMRequest, auth: CloudAuth) async throws -> LLMResult {
        let requestId = UUID().uuidString
        let body: [String: Any] = [
            "deviceId": auth.deviceId,
            "appTransaction": auth.appTransactionJWS,   // StoreKit 2 AppTransaction.jwsRepresentation
            "appAttestKeyId": auth.attestKeyId,
            "requestId": requestId,
            "task": req.task,
            "cost": CreditCost.cost(for: req.task),
            "messages": [
                ["role": "system", "content": req.system],
                ["role": "user", "content": userContent(req)]
            ],
            "thinking": ["level": "low"],            // 铁律：必须显式传，不可 disabled
            "max_tokens": req.maxTokens,             // 视觉任务 ≥8192，reasoning 计入预算
            "temperature": 0.3,
            "response_format": ["type": "json_object"]
        ]
        var lastErr: Error = LLMError.upstream(0)
        for base in [Self.primary, Self.fallback] {
            for attempt in 0..<2 {
                do {
                    var urlReq = URLRequest(url: base.appending(path: "/v1/ai"))
                    urlReq.httpMethod = "POST"
                    urlReq.setValue("application/json", forHTTPHeaderField: "Content-Type")
                    urlReq.httpBody = try JSONSerialization.data(withJSONObject: body)
                    let (data, resp) = try await session.data(for: urlReq)
                    let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
                    switch code {
                    case 200:
                        let dto = try JSONDecoder().decode(AIResponseDTO.self, from: data)
                        return LLMResult(content: dto.content, engine: .glm, model: dto.model,
                                         tokensIn: dto.usage?.promptTokens ?? 0,
                                         tokensOut: dto.usage?.completionTokens ?? 0,
                                         creditCost: dto.creditCost)
                    case 401: throw LLMError.invalidReceipt
                    case 402: throw LLMError.insufficientCredits
                    case 409:                                    // 幂等命中，直接返回上次结果
                        let dto = try JSONDecoder().decode(AIResponseDTO.self, from: data)
                        return LLMResult(content: dto.content, engine: .glm, model: dto.model,
                                         tokensIn: 0, tokensOut: 0, creditCost: 0)
                    default: throw LLMError.upstream(code)
                    }
                } catch let e as LLMError {
                    if case .invalidReceipt = e { throw e }
                    if case .insufficientCredits = e { throw e }
                    lastErr = e
                } catch { lastErr = error }
                try? await Task.sleep(nanoseconds: UInt64(1 << attempt) * 800_000_000)
            }
        }
        throw lastErr
    }

    private func userContent(_ req: LLMRequest) -> [[String: Any]] {
        var parts: [[String: Any]] = [["type": "text", "text": req.userText]]
        for jpg in req.imagesJPEG {
            parts.append(["type": "image_url",
                          "image_url": ["url": "data:image/jpeg;base64," + jpg.base64EncodedString()]])
        }
        return parts
    }
}

struct AIResponseDTO: Decodable {
    struct Usage: Decodable { let promptTokens: Int?; let completionTokens: Int?
        enum CodingKeys: String, CodingKey { case promptTokens = "prompt_tokens", completionTokens = "completion_tokens" } }
    let content: String; let model: String; let creditCost: Int; let usage: Usage?
    let creditsRemaining: Int?
    enum CodingKeys: String, CodingKey { case content, model, creditCost = "credit_cost", usage, creditsRemaining = "credits_remaining" }
}

enum CreditCost {
    static func cost(for task: String) -> Int {
        switch task {
        case "ask", "autoTitle", "transcribe", "translate", "verifyErase": 1
        case "receipt": 1               // 每张收据 1 积分；批量 ≤25 张按张计
        case "contract", "compare": 2
        case "askMultiDoc": 2
        default: 1
        }
    }
}
```

### 8.8.3 BYO：多模型 + 自定义（付费后无限，可买断）

```swift
import Security

enum BYOProvider: String, Codable, CaseIterable, Identifiable, Sendable {
    case glm, openai, anthropic, gemini, deepseek, custom
    var id: String { rawValue }
    var displayName: String {
        switch self {
        case .glm: "Z.ai / BigModel (GLM)"
        case .openai: "OpenAI"
        case .anthropic: "Anthropic Claude"
        case .gemini: "Google Gemini"
        case .deepseek: "DeepSeek"
        case .custom: "Custom (OpenAI-compatible)"
        }
    }
}

struct BYOConfig: Codable, Sendable {
    var provider: BYOProvider
    var baseURL: String             // 可自定义；默认值见 ProviderDefaults
    var model: String               // 可自定义，例如 "glm-5.3-flash" / "gpt-4.1" / "claude-sonnet-4-5"
    var supportsVision: Bool
}

enum ProviderDefaults {
    static func config(for p: BYOProvider) -> BYOConfig {
        switch p {
        case .glm:       .init(provider: .glm, baseURL: "https://api.z.ai/api/paas/v4", model: "glm-5.3-flash", supportsVision: true)
        case .openai:    .init(provider: .openai, baseURL: "https://api.openai.com/v1", model: "gpt-4.1", supportsVision: true)
        case .anthropic: .init(provider: .anthropic, baseURL: "https://api.anthropic.com/v1", model: "claude-sonnet-4-5", supportsVision: true)
        case .gemini:    .init(provider: .gemini, baseURL: "https://generativelanguage.googleapis.com/v1beta", model: "gemini-2.5-flash", supportsVision: true)
        case .deepseek:  .init(provider: .deepseek, baseURL: "https://api.deepseek.com/v1", model: "deepseek-chat", supportsVision: false)
        case .custom:    .init(provider: .custom, baseURL: "", model: "", supportsVision: true)
        }
    }
}

/// Keychain 存储：一设备一 Key，不随 iCloud 同步（除非用户显式开启同步）
enum BYOKeyStore {
    private static let service = "app.papercrisp.byo"
    static func save(_ key: String, for provider: BYOProvider) throws {
        let data = Data(key.utf8)
        let q: [String: Any] = [kSecClass as String: kSecClassGenericPassword,
                                kSecAttrService as String: service,
                                kSecAttrAccount as String: provider.rawValue]
        SecItemDelete(q as CFDictionary)
        var add = q
        add[kSecValueData as String] = data
        add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        let status = SecItemAdd(add as CFDictionary, nil)
        guard status == errSecSuccess else { throw CocoaError(.fileWriteUnknown) }
    }
    static func load(for provider: BYOProvider) -> String? {
        let q: [String: Any] = [kSecClass as String: kSecClassGenericPassword,
                                kSecAttrService as String: service,
                                kSecAttrAccount as String: provider.rawValue,
                                kSecReturnData as String: true, kSecMatchLimit as String: kSecMatchLimitOne]
        var out: AnyObject?
        guard SecItemCopyMatching(q as CFDictionary, &out) == errSecSuccess, let d = out as? Data else { return nil }
        return String(data: d, encoding: .utf8)
    }
    static func delete(for provider: BYOProvider) {
        SecItemDelete([kSecClass as String: kSecClassGenericPassword,
                       kSecAttrService as String: service,
                       kSecAttrAccount as String: provider.rawValue] as CFDictionary)
    }
}

actor BYOClient {
    private let session = URLSession.shared

    func chat(_ req: LLMRequest, config: BYOConfig, apiKey: String) async throws -> LLMResult {
        switch config.provider {
        case .openai, .deepseek, .custom, .glm:
            return try await openAICompatible(req, config: config, key: apiKey)
        case .anthropic:
            return try await anthropic(req, config: config, key: apiKey)
        case .gemini:
            return try await gemini(req, config: config, key: apiKey)
        }
    }

    // OpenAI / DeepSeek / GLM / 任意 OpenAI 兼容端点
    private func openAICompatible(_ req: LLMRequest, config: BYOConfig, key: String) async throws -> LLMResult {
        var content: [[String: Any]] = [["type": "text", "text": req.userText]]
        for img in req.imagesJPEG {
            content.append(["type": "image_url", "image_url": ["url": "data:image/jpeg;base64,\(img.base64EncodedString())"]])
        }
        var body: [String: Any] = [
            "model": config.model,
            "messages": [["role": "system", "content": req.system], ["role": "user", "content": content]],
            "temperature": 0.3,
            "max_tokens": req.maxTokens,
            "stream": false
        ]
        if config.provider == .glm {
            body["thinking"] = ["level": "low"]          // GLM 强制思考，必须显式传
        }
        if req.jsonMode && config.provider != .glm { body["response_format"] = ["type": "json_object"] }
        var url = URL(string: config.baseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/")))!
        url.append(path: "chat/completions")
        var r = URLRequest(url: url); r.httpMethod = "POST"
        r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        r.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        r.timeoutInterval = 150
        r.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, resp) = try await session.data(for: r)
        guard (resp as? HTTPURLResponse)?.statusCode == 200 else {
            throw LLMError.upstream((resp as? HTTPURLResponse)?.statusCode ?? 0)
        }
        let dto = try JSONDecoder().decode(OpenAIChatDTO.self, from: data)
        guard let text = dto.choices.first?.message.content, !text.isEmpty else { throw LLMError.emptyContent }
        return LLMResult(content: text, engine: .byo, model: config.model,
                         tokensIn: dto.usage?.promptTokens ?? 0, tokensOut: dto.usage?.completionTokens ?? 0, creditCost: 0)
    }

    // Anthropic Messages API
    private func anthropic(_ req: LLMRequest, config: BYOConfig, key: String) async throws -> LLMResult {
        var parts: [[String: Any]] = []
        for img in req.imagesJPEG {
            parts.append(["type": "image", "source": ["type": "base64", "media_type": "image/jpeg", "data": img.base64EncodedString()]])
        }
        parts.append(["type": "text", "text": req.userText])
        let body: [String: Any] = [
            "model": config.model, "max_tokens": req.maxTokens, "system": req.system,
            "messages": [["role": "user", "content": parts]]
        ]
        var r = URLRequest(url: URL(string: config.baseURL + "/messages")!)
        r.httpMethod = "POST"
        r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        r.setValue(key, forHTTPHeaderField: "x-api-key")
        r.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        r.timeoutInterval = 150
        r.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, resp) = try await session.data(for: r)
        guard (resp as? HTTPURLResponse)?.statusCode == 200 else { throw LLMError.upstream((resp as? HTTPURLResponse)?.statusCode ?? 0) }
        let dto = try JSONDecoder().decode(AnthropicDTO.self, from: data)
        let text = dto.content.compactMap { $0.type == "text" ? $0.text : nil }.joined()
        guard !text.isEmpty else { throw LLMError.emptyContent }
        return LLMResult(content: text, engine: .byo, model: config.model,
                         tokensIn: dto.usage?.inputTokens ?? 0, tokensOut: dto.usage?.outputTokens ?? 0, creditCost: 0)
    }

    // Google Gemini generateContent
    private func gemini(_ req: LLMRequest, config: BYOConfig, key: String) async throws -> LLMResult {
        var parts: [[String: Any]] = [["text": req.userText]]
        for img in req.imagesJPEG {
            parts.append(["inline_data": ["mime_type": "image/jpeg", "data": img.base64EncodedString()]])
        }
        let body: [String: Any] = [
            "system_instruction": ["parts": [["text": req.system]]],
            "contents": [["role": "user", "parts": parts]],
            "generationConfig": ["temperature": 0.3, "maxOutputTokens": req.maxTokens,
                                 "responseMimeType": req.jsonMode ? "application/json" : "text/plain"]
        ]
        let url = URL(string: "\(config.baseURL)/models/\(config.model):generateContent?key=\(key)")!
        var r = URLRequest(url: url); r.httpMethod = "POST"
        r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        r.timeoutInterval = 150
        r.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, resp) = try await session.data(for: r)
        guard (resp as? HTTPURLResponse)?.statusCode == 200 else { throw LLMError.upstream((resp as? HTTPURLResponse)?.statusCode ?? 0) }
        let dto = try JSONDecoder().decode(GeminiDTO.self, from: data)
        let text = dto.candidates.first?.content.parts.compactMap(\.text).joined() ?? ""
        guard !text.isEmpty else { throw LLMError.emptyContent }
        return LLMResult(content: text, engine: .byo, model: config.model,
                         tokensIn: dto.usageMetadata?.promptTokenCount ?? 0,
                         tokensOut: dto.usageMetadata?.candidatesTokenCount ?? 0, creditCost: 0)
    }
}

struct OpenAIChatDTO: Decodable {
    struct Choice: Decodable { let message: Msg }
    struct Msg: Decodable { let content: String? }
    struct Usage: Decodable { let promptTokens: Int?; let completionTokens: Int?
        enum CodingKeys: String, CodingKey { case promptTokens = "prompt_tokens", completionTokens = "completion_tokens" } }
    let choices: [Choice]; let usage: Usage?
}
struct AnthropicDTO: Decodable {
    struct Block: Decodable { let type: String; let text: String? }
    struct Usage: Decodable { let inputTokens: Int?; let outputTokens: Int?
        enum CodingKeys: String, CodingKey { case inputTokens = "input_tokens", outputTokens = "output_tokens" } }
    let content: [Block]; let usage: Usage?
}
struct GeminiDTO: Decodable {
    struct Cand: Decodable { let content: Content }
    struct Content: Decodable { let parts: [Part] }
    struct Part: Decodable { let text: String? }
    struct Usage: Decodable { let promptTokenCount: Int?; let candidatesTokenCount: Int? }
    let candidates: [Cand]; let usageMetadata: Usage?
}
```

**BYO 规则（写进设置页文案）**：
- 支持 6 类：GLM（Z.ai / BigModel 均可改 Base URL）、OpenAI、Anthropic、Gemini、DeepSeek、自定义（OpenAI 兼容，可填任意 Base URL + 模型名）。**绝不写死单一模型**。
- 校验：保存 Key 后点 `Test connection`，发 1 条 "Reply OK" 的最小请求；失败保留原 Key 并提示原因（401/404/超时）。
- BYO 不消耗积分、可买断无限使用；Key 只存本机 Keychain；隐私仪表盘记录每次 BYO 外发的 provider 与时间。
- 路由：若用户勾选"Always use my key"，则所有 AI 任务（含自动标题）走 BYO；否则端侧 FM 优先，重度任务走 BYO。

## 8.9 商业化：StoreKit 2 + 积分包 + 端上鉴权对象

```swift
import StoreKit

enum ProductID {
    static let monthly  = "com.papercrisp.pro.monthly"     // $3.99 / 月
    static let yearly   = "com.papercrisp.pro.yearly"      // $19.99 / 年（主推）
    static let lifetime = "com.papercrisp.pro.lifetime"    // $49.99 一次性（不含云 AI 积分）
    static let pack100  = "com.papercrisp.credits.100"     // $4.99
    static let pack400  = "com.papercrisp.credits.400"     // $14.99
    static let pack1000 = "com.papercrisp.credits.1000"    // $29.99
    static let all = [monthly, yearly, lifetime, pack100, pack400, pack1000]
}

@MainActor @Observable
final class EntitlementStore {
    enum Tier: String { case free, proMonthly, proYearly, lifetime
        var isPro: Bool { self != .free }
        var includesCloudAI: Bool { self == .proMonthly || self == .proYearly }
    }
    var tier: Tier = .free
    var credits: Int = 0                 // 来自 Worker /v1/credits 的缓存镜像
    var products: [Product] = []

    func loadProducts() async throws {
        products = try await Product.products(for: ProductID.all)
            .sorted { $0.price < $1.price }
    }

    func purchase(_ product: Product) async throws {
        let result = try await product.purchase()
        switch result {
        case .success(let verification):
            let txn = try Self.verify(verification)
            await apply(txn)
            await txn.finish()
        case .userCancelled, .pending: break
        @unknown default: break
        }
    }

    func apply(_ txn: Transaction) async {
        switch txn.productID {
        case ProductID.monthly: tier = .proMonthly
        case ProductID.yearly:  tier = .proYearly
        case ProductID.lifetime: tier = .lifetime
        case ProductID.pack100, ProductID.pack400, ProductID.pack1000:
            break                      // 积分由 Worker 以 transactionID 幂等入账，端上只刷新余额
        default: break
        }
        await refreshCredits()
    }

    func refreshCredits() async {
        // GET /v1/credits?deviceId=&appTransaction=<JWS> → { plan, credits, monthlyGrant }
        // 见 §8.10 Worker；此处省略网络细节
    }

    func listenForTransactions() {
        Task.detached { [weak self] in
            for await update in Transaction.updates {
                guard let self else { return }
                if let txn = try? Self.verify(update) {
                    await self.apply(txn)
                    await txn.finish()
                }
            }
        }
    }

    /// 传给 Worker 的凭证：App 级 JWS（含 bundleId/version/originalAppVersion），加当前有效交易校验
    func cloudAuth() async -> CloudAuth? {
        do {
            let appTxn = try await AppTransaction.shared
            guard case .verified(let payload) = appTxn else { return nil }
            let attest = try await AppAttest.shared.keyId()
            return CloudAuth(deviceId: DeviceIdentity.stableUUID(),
                             appTransactionJWS: payload.jwsRepresentation,
                             attestKeyId: attest)
        } catch { return nil }
    }

    static func verify<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .verified(let v): return v
        case .unverified(_, let err): throw err
        }
    }
}

struct CloudAuth: Sendable { let deviceId: String; let appTransactionJWS: String; let attestKeyId: String? }

enum DeviceIdentity {
    /// 首装生成稳定 UUID，存 Keychain（AfterFirstUnlockThisDeviceOnly），卸载重装尽量保持（同设备 Keychain 不随卸载清，除非用户抹机）
    static func stableUUID() -> String {
        let acc = "device.uuid"
        let q: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: "app.papercrisp.device",
                                kSecAttrAccount as String: acc, kSecReturnData as String: true, kSecMatchLimit as String: kSecMatchLimitOne]
        var out: AnyObject?
        if SecItemCopyMatching(q as CFDictionary, &out) == errSecSuccess, let d = out as? Data, let s = String(data: d, encoding: .utf8) { return s }
        let id = UUID().uuidString
        let add: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: "app.papercrisp.device",
                                  kSecAttrAccount as String: acc, kSecValueData as String: Data(id.utf8),
                                  kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly]
        SecItemAdd(add as CFDictionary, nil)
        return id
    }
}
```

**App Store Connect 商品配置表：**

| Product ID | 类型 | 参考价（US） | 权益 |
|---|---|---|---|
| `com.papercrisp.pro.monthly` | 自动续期订阅（1 月） | $3.99 | 全部端侧 Pro + 每月 60 积分 + BYO |
| `com.papercrisp.pro.yearly` | 自动续期订阅（1 年） | $19.99（$1.67/月，Save 58%） | 同上，按月释放 60 积分（防套利） |
| `com.papercrisp.pro.lifetime` | 非消耗型 | $49.99 | 全部端侧 Pro + BYO 无限（**不含**云 AI 积分，页面必须明示） |
| `com.papercrisp.credits.100` | 消耗型 | $4.99 | +100 积分，永不过期 |
| `com.papercrisp.credits.400` | 消耗型 | $14.99 | +400 积分 |
| `com.papercrisp.credits.1000` | 消耗型 | $29.99 | +1000 积分 |
| `com.papercrisp.credits.20` | 消耗型 | — | **仅作为试用发放（非售卖）**：首次设备由 Worker 直接赠 20，不创建商品 |

> 订阅组：`Papercrisp Pro`（monthly / yearly 同级互斥）。Lifetime 不进订阅组（非消耗型独立）。积分包独立。家庭共享：订阅可开 Family Sharing，积分包不可（后台显式关闭）。

## 8.10 Cloudflare Worker：`papercrisp-proxy`（GLM 代理 + 积分账本 + IAP 验签）

> 部署规范（Secret 注入、D1、自定义域、日志、故障排查）遵循 `GLM-Cloudflare` 仓库 / CramJam 指南；以下是 **Papercrisp 专属契约** 的精简完整实现。

```toml
# wrangler.toml
name = "papercrisp-proxy"
main = "src/index.js"
compatibility_date = "2026-12-01"

[[d1_databases]]
binding = "DB"
database_name = "papercrisp-db"
database_id = "<创建后填入>"

[vars]
GLM_ENDPOINT = "https://api.z.ai/api/paas/v4/chat/completions"
GLM_MODEL    = "glm-5.3-flash"
ALLOWED_BUNDLE_ID = "com.<team>.papercrisp"
# 生产不要设置 DEV_MODE / DEV_KEY；测试期可临时开
```

```sql
-- schema.sql（完整版见 §7.7；此处补运行所需表）
CREATE TABLE IF NOT EXISTS transactions (
  apple_txn_id TEXT PRIMARY KEY,
  device_id TEXT NOT NULL,
  product_id TEXT NOT NULL,
  kind TEXT NOT NULL,              -- subscription | lifetime | pack
  credits_delta INTEGER NOT NULL DEFAULT 0,
  status TEXT NOT NULL DEFAULT 'active',   -- active | refunded | revoked
  raw_jws TEXT,
  created_at TEXT DEFAULT (datetime('now'))
);
```

```javascript
// src/index.js — Cloudflare Worker (ESM)
import { importX509, compactVerify, decodeProtectedHeader } from "jose";
import { createHash } from "node:crypto";

const APPLE_ROOT_G3_SHA256 = "<Apple Root CA - G3 证书 SHA-256 指纹，固定常量>";
const PACK_CREDITS = {
  "com.papercrisp.credits.100": 100,
  "com.papercrisp.credits.400": 400,
  "com.papercrisp.credits.1000": 1000,
};
const SUB_PRODUCTS = new Set(["com.papercrisp.pro.monthly", "com.papercrisp.pro.yearly"]);
const MONTHLY_GRANT = 60;

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (request.method === "OPTIONS") return new Response(null, { status: 204, headers: cors() });
    try {
      if (request.method === "POST" && url.pathname === "/v1/ai") return await handleAI(request, env);
      if (request.method === "POST" && url.pathname === "/v1/iap/verify") return await handleIAP(request, env);
      if (request.method === "POST" && url.pathname === "/v1/iap/notify") return await handleNotify(request, env);
      if (request.method === "GET" && url.pathname === "/v1/credits") return await handleCredits(url, env);
      return json({ error: "not_found" }, 404);
    } catch (e) {
      return json({ error: "internal", message: String(e?.message || e) }, 500);
    }
  },
};

// ---------- Apple JWS 校验（AppTransaction / Transaction / Server Notification） ----------
async function verifyAppleJWS(jws, env) {
  if (!jws) throw httpError(401, "invalid_receipt");
  const header = decodeProtectedHeader(jws);
  const leaf = header.x5c?.[0];
  if (!leaf) throw httpError(401, "invalid_receipt");
  const key = await importX509(certPem(leaf), "RS256");
  const { payload } = await compactVerify(jws, key);
  const body = JSON.parse(new TextDecoder().decode(payload));
  if (body.bundleId !== env.ALLOWED_BUNDLE_ID) throw httpError(401, "invalid_receipt");
  return { body, header };   // 生产：校验 x5c 链到 Apple Root CA - G3 指纹（见注释）
}
const certPem = (b64) => `-----BEGIN CERTIFICATE-----\n${b64.match(/.{1,64}/g).join("\n")}\n-----END CERTIFICATE-----\n`;
const httpError = (status, error) => Object.assign(new Error(error), { status, error });

// ---------- /v1/ai ----------
async function handleAI(request, env) {
  const body = await request.json();
  const { deviceId, requestId, appTransaction, task, messages, thinking, max_tokens, temperature, response_format } = body;
  if (!deviceId || !requestId || !messages) return json({ error: "bad_request" }, 400);
  const cost = Number.isInteger(body.cost) && body.cost > 0 && body.cost <= 5 ? body.cost : 1;

  // 1) 凭证与计划
  const { body: app } = await verifyAppleJWS(appTransaction, env);
  const plan = await resolvePlan(env, deviceId, app);     // 查 devices + transactions，返回 free/pro_monthly/pro_yearly/lifetime
  await env.DB.prepare(
    `INSERT INTO devices (device_id, plan) VALUES (?, ?)
     ON CONFLICT(device_id) DO UPDATE SET plan = excluded.plan, updated_at = datetime('now')`
  ).bind(deviceId, plan).run();

  // 2) 幂等：同 requestId 已成功直接回放
  const cached = await env.DB.prepare(
    `SELECT response FROM idempotency WHERE request_id = ? AND expires_at > datetime('now')`
  ).bind(requestId).first();
  if (cached) return json(JSON.parse(cached.response), 409);

  // 3) 权益判断：lifetime 不走内置云 AI（引导 BYO）；free 只能用试用积分
  if (plan === "lifetime") return json({ error: "use_byo", message: "Lifetime includes on-device AI and BYO, not cloud credits." }, 402);

  // 4) 预留积分（原子扣减）
  const reserve = await env.DB.prepare(
    `UPDATE devices SET credits = credits - ? WHERE device_id = ? AND credits >= ?`
  ).bind(cost, deviceId, cost).run();
  if (reserve.meta.changes === 0) return json({ error: "insufficient_credits" }, 402);
  await env.DB.prepare(`INSERT INTO ledger (device_id, delta, kind, request_id) VALUES (?, ?, 'reserve', ?)`)
    .bind(deviceId, -cost, requestId).run();

  // 5) 调 GLM-5.3-Flash（铁律：thinking 必须显式传；max_tokens 给足）
  let upstream;
  try {
    upstream = await fetch(env.GLM_ENDPOINT, {
      method: "POST",
      headers: { "Content-Type": "application/json", "Authorization": `Bearer ${env.GLM_API_KEY}` },
      body: JSON.stringify({
        model: body.model || env.GLM_MODEL,
        messages,
        thinking: thinking || { level: "low" },
        temperature: temperature ?? 0.3,
        max_tokens: Math.max(4096, max_tokens || 8192),
        response_format: response_format || { type: "json_object" },
        stream: false,
      }),
    });
  } catch (e) {
    await voidCredits(env, deviceId, cost, requestId);
    return json({ error: "upstream", refunded: true }, 502);
  }

  if (!upstream.ok) {
    await voidCredits(env, deviceId, cost, requestId);
    return json({ error: "upstream", status: upstream.status, refunded: true }, 502);
  }
  const data = await upstream.json();
  const choice = data.choices?.[0];
  const content = choice?.message?.content?.trim() || "";
  if (!content || choice?.finish_reason === "length") {
    await voidCredits(env, deviceId, cost, requestId);
    return json({ error: "empty_content", refunded: true }, 502);
  }
  // 仅接受可解析 JSON（客户端约定 json_object）
  try { JSON.parse(content); } catch {
    await voidCredits(env, deviceId, cost, requestId);
    return json({ error: "invalid_json", refunded: true }, 502);
  }

  // 6) 提交账本 + 幂等缓存
  await env.DB.batch([
    env.DB.prepare(`INSERT INTO ledger (device_id, delta, kind, request_id) VALUES (?, 0, 'commit', ?)`).bind(deviceId, requestId),
    env.DB.prepare(`INSERT OR REPLACE INTO idempotency (request_id, device_id, response, expires_at)
                    VALUES (?, ?, ?, datetime('now', '+1 day'))`).bind(requestId, deviceId, JSON.stringify({
      content, model: data.model || env.GLM_MODEL,
      usage: data.usage, credit_cost: cost,
      credits_remaining: (await getCredits(env, deviceId)),
    })),
  ]);
  return json({ content, model: data.model || env.GLM_MODEL, usage: data.usage, credit_cost: cost,
                credits_remaining: await getCredits(env, deviceId) }, 200);
}

async function voidCredits(env, deviceId, cost, requestId) {
  // 已存在 commit 则不退；否则退回并记 void
  const committed = await env.DB.prepare(`SELECT 1 AS x FROM ledger WHERE request_id = ? AND kind = 'commit'`).bind(requestId).first();
  if (committed) return;
  const voided = await env.DB.prepare(`SELECT 1 AS x FROM ledger WHERE request_id = ? AND kind = 'void'`).bind(requestId).first();
  if (voided) return;
  await env.DB.batch([
    env.DB.prepare(`UPDATE devices SET credits = credits + ? WHERE device_id = ?`).bind(cost, deviceId),
    env.DB.prepare(`INSERT INTO ledger (device_id, delta, kind, request_id) VALUES (?, ?, 'void', ?)`).bind(deviceId, cost, requestId),
  ]);
}

// ---------- /v1/iap/verify（客户端购买后上报；幂等以 transactionID 为键） ----------
async function handleIAP(request, env) {
  const { deviceId, signedTransaction } = await request.json();
  const { body: txn } = await verifyAppleJWS(signedTransaction, env);
  const productId = txn.productId;
  const txnId = txn.transactionId;
  const existing = await env.DB.prepare(`SELECT * FROM transactions WHERE apple_txn_id = ?`).bind(txnId).first();
  if (existing) return json({ ok: true, duplicate: true, plan: await resolvePlan(env, deviceId, null), credits: await getCredits(env, deviceId) });

  if (PACK_CREDITS[productId]) {
    await env.DB.batch([
      env.DB.prepare(`INSERT INTO transactions (apple_txn_id, device_id, product_id, kind, credits_delta, raw_jws) VALUES (?, ?, ?, 'pack', ?, ?)`)
        .bind(txnId, deviceId, productId, PACK_CREDITS[productId], JSON.stringify(redact(txn))),
      env.DB.prepare(`UPDATE devices SET credits = credits + ? WHERE device_id = ?`).bind(PACK_CREDITS[productId], deviceId),
      env.DB.prepare(`INSERT INTO ledger (device_id, delta, kind, apple_txn_id) VALUES (?, ?, 'pack', ?)`).bind(deviceId, PACK_CREDITS[productId], txnId),
    ]);
  } else if (SUB_PRODUCTS.has(productId)) {
    await env.DB.batch([
      env.DB.prepare(`INSERT INTO transactions (apple_txn_id, device_id, product_id, kind, raw_jws) VALUES (?, ?, ?, 'subscription', ?)`)
        .bind(txnId, deviceId, productId, JSON.stringify(redact(txn))),
      env.DB.prepare(`UPDATE devices SET plan = ?, monthly_grant = ?, grant_anchor = ? WHERE device_id = ?`)
        .bind(productId === "com.papercrisp.pro.yearly" ? "pro_yearly" : "pro_monthly", MONTHLY_GRANT, new Date().toISOString(), deviceId),
    ]);
  } else if (productId === "com.papercrisp.pro.lifetime") {
    await env.DB.batch([
      env.DB.prepare(`INSERT INTO transactions (apple_txn_id, device_id, product_id, kind, raw_jws) VALUES (?, ?, ?, 'lifetime', ?)`)
        .bind(txnId, deviceId, productId, JSON.stringify(redact(txn))),
      env.DB.prepare(`UPDATE devices SET plan = 'lifetime' WHERE device_id = ?`).bind(deviceId),
    ]);
  }
  return json({ ok: true, plan: await resolvePlan(env, deviceId, null), credits: await getCredits(env, deviceId) });
}

// 首次设备赠送 20 积分（幂等：trial_granted 标记）
async function ensureTrial(env, deviceId) {
  const row = await env.DB.prepare(`SELECT trial_granted FROM devices WHERE device_id = ?`).bind(deviceId).first();
  if (row && row.trial_granted === 0) {
    await env.DB.batch([
      env.DB.prepare(`UPDATE devices SET trial_granted = 1, credits = credits + 20 WHERE device_id = ? AND trial_granted = 0`).bind(deviceId),
      env.DB.prepare(`INSERT INTO ledger (device_id, delta, kind) VALUES (?, 20, 'trial')`).bind(deviceId),
    ]);
  }
}

// Server Notification V2（App Store Server Notifications）验签后处理续订/退款/撤单
async function handleNotify(request, env) {
  const { signedPayload } = await request.json();
  const { body } = await verifyAppleJWS(signedPayload, env);      // 生产需校验 notificationType 与 data.signedTransactionInfo
  const type = body.notificationType;
  const txn = body.data?.signedTransactionInfo ? (await verifyAppleJWS(body.data.signedTransactionInfo, env)).body : null;
  if (!txn) return json({ ok: true });
  const txnId = txn.transactionId;
  if (type === "DID_RENEW" || type === "SUBSCRIBED") {
    // 订阅续期：按月发放 60 积分（按 grant_anchor 去重）
    const device = await env.DB.prepare(`SELECT device_id, grant_anchor FROM devices WHERE plan IN ('pro_monthly','pro_yearly') AND device_id = (SELECT device_id FROM transactions WHERE apple_txn_id = ? OR product_id = ? LIMIT 1)`).bind(txnId, txn.productId).first();
    if (device) await grantMonthlyIfDue(env, device.device_id);
  }
  if (type === "REFUND" || type === "REVOKE" || type === "EXPIRED") {
    await env.DB.prepare(`UPDATE transactions SET status = ? WHERE apple_txn_id = ?`).bind(type === "EXPIRED" ? "expired" : "refunded", txnId).run();
    // 积分包退款：收回未使用积分（下限 0）；已消耗不追缴
    await env.DB.prepare(`UPDATE devices SET credits = MAX(0, credits - ?) WHERE device_id = (SELECT device_id FROM transactions WHERE apple_txn_id = ?)`)
      .bind(PACK_CREDITS[txn.productId] || 0, txnId).run();
  }
  return json({ ok: true });
}

async function grantMonthlyIfDue(env, deviceId) {
  const row = await env.DB.prepare(`SELECT plan, monthly_grant, grant_anchor, credits FROM devices WHERE device_id = ?`).bind(deviceId).first();
  if (!row || !["pro_monthly", "pro_yearly"].includes(row.plan)) return;
  const last = row.grant_anchor ? new Date(row.grant_anchor) : new Date(0);
  const days = (Date.now() - last.getTime()) / 86400000;
  if (days < 28) return;                          // 周期内不重复发
  await env.DB.batch([
    env.DB.prepare(`UPDATE devices SET credits = credits + ?, grant_anchor = ? WHERE device_id = ?`).bind(MONTHLY_GRANT, new Date().toISOString(), deviceId),
    env.DB.prepare(`INSERT INTO ledger (device_id, delta, kind) VALUES (?, ?, 'grant')`).bind(deviceId, MONTHLY_GRANT),
  ]);
}

async function handleCredits(url, env) {
  const deviceId = url.searchParams.get("deviceId");
  const appTransaction = url.searchParams.get("appTransaction");
  if (!deviceId || !appTransaction) return json({ error: "bad_request" }, 400);
  await verifyAppleJWS(appTransaction, env);
  await ensureTrialIfNew(env, deviceId);
  await grantMonthlyIfDue(env, deviceId);
  const row = await env.DB.prepare(`SELECT plan, credits FROM devices WHERE device_id = ?`).bind(deviceId).first();
  return json({ plan: row?.plan || "free", credits: row?.credits || 0, monthly_grant: MONTHLY_GRANT });
}

async function ensureTrialIfNew(env, deviceId) {
  await env.DB.prepare(`INSERT OR IGNORE INTO devices (device_id) VALUES (?)`).bind(deviceId).run();
  await ensureTrial(env, deviceId);
}
async function getCredits(env, deviceId) {
  const r = await env.DB.prepare(`SELECT credits FROM devices WHERE device_id = ?`).bind(deviceId).first();
  return r?.credits ?? 0;
}
async function resolvePlan(env, deviceId, appBody) {
  const r = await env.DB.prepare(`SELECT plan FROM devices WHERE device_id = ?`).bind(deviceId).first();
  if (r?.plan && r.plan !== "free") return r.plan;
  // 也可反查最近有效订阅交易（生产建议接 App Store Server API 的 Get All Subscription Statuses）
  return r?.plan || "free";
}
const redact = (txn) => ({ transactionId: txn.transactionId, productId: txn.productId, purchaseDate: txn.purchaseDate, expiresDate: txn.expiresDate });
const cors = () => ({ "Access-Control-Allow-Origin": "*", "Access-Control-Allow-Methods": "GET, POST, OPTIONS", "Access-Control-Allow-Headers": "Content-Type" });
const json = (o, status = 200) => new Response(JSON.stringify(o), { status, headers: { "Content-Type": "application/json", "Cache-Control": "no-store", ...cors() } });
```

**上线前必须补的三件事**（CramJam 指南同款要求）：① `verifyAppleJWS` 补齐 x5c 证书链到 **Apple Root CA - G3** 的指纹校验；② 配 App Store Server Notifications V2 指向 `/v1/iap/notify`；③ 打开 App Attest 断言校验（防脚本刷试用积分），并把 `DEV_MODE/DEV_KEY` 从生产环境删除。

## 8.11 导出：DOCX / XLSX / CSV（ZIPFoundation 最小 OOXML）

```swift
import Foundation
import ZIPFoundation

enum OfficeExporter {
    /// 最小可用 DOCX：段落 + 表格（由 RecognizeDocumentsRequest / GLM 结构化结果生成）
    static func makeDOCX(title: String, paragraphs: [String], tables: [[[String]]]) throws -> Data {
        let tmp = FileManager.default.temporaryDirectory.appending(path: "docx-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tmp, withIntermediateDirectories: true)
        try "[Content_Types].xml".write(to: tmp, atomically: true, encoding: .utf8,
            content: contentTypesXML)
        try "_rels/.rels".write(to: tmp, atomically: true, encoding: .utf8, content: relsXML)
        try "word/document.xml".write(to: tmp, atomically: true, encoding: .utf8, content: documentXML(title: title, paragraphs: paragraphs, tables: tables))
        let out = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).docx")
        try? FileManager.default.removeItem(at: out)
        try FileManager.default.zipItem(at: tmp, to: out)
        return try Data(contentsOf: out)
    }

    static func makeCSV(rows: [[String]]) -> Data {
        let text = rows.map { $0.map { "\"\($0.replacingOccurrences(of: "\"", with: "\"\""))\"" }.joined(separator: ",") }.joined(separator: "\r\n")
        return Data(text.utf8)
    }

    private static let contentTypesXML = """
    <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
    <Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
      <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
      <Default Extension="xml" ContentType="application/xml"/>
      <Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>
    </Types>
    """
    private static let relsXML = """
    <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
    <Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
      <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>
    </Relationships>
    """
    private static func documentXML(title: String, paragraphs: [String], tables: [[[String]]]) -> String {
        func esc(_ s: String) -> String { s.replacingOccurrences(of: "&", with: "&amp;").replacingOccurrences(of: "<", with: "&lt;").replacingOccurrences(of: ">", with: "&gt;") }
        func p(_ s: String) -> String { "<w:p><w:r><w:t xml:space=\"preserve\">\(esc(s))</w:t></w:r></w:p>" }
        func tbl(_ rows: [[String]]) -> String {
            let trs = rows.map { row in "<w:tr>" + row.map { "<w:tc><w:p><w:r><w:t xml:space=\"preserve\">\(esc($0))</w:t></w:r></w:p></w:tc>" }.joined() + "</w:tr>" }.joined()
            return "<w:tbl>\(trs)</w:tbl>"
        }
        let body = p(title) + paragraphs.map(p).joined() + tables.map(tbl).joined()
        return """
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"><w:body>\(body)</w:body></w:document>
        """
    }
}
```
> XLSX 同理（最小包：`[Content_Types].xml` + `_rels/.rels` + `xl/workbook.xml` + `xl/worksheets/sheet1.xml`（inlineStr 单元格））；或直接导出 CSV 给 Excel/Numbers 打开（更稳，推荐默认 CSV，XLSX 为 Pro 选项）。

## 8.12 系统集成（Spotlight / App Intents / 分享扩展 / 小组件 / Live Activity）

```swift
import CoreSpotlight
import UniformTypeIdentifiers

enum SpotlightIndexer {
    static func index(doc: Document, text: String) {
        let item = CSSearchableItem(
            uniqueIdentifier: "doc-\(doc.id.uuidString)",
            domainIdentifier: "app.papercrisp.documents",
            attributeSet: {
                let a = CSSearchableItemAttributeSet(contentType: .pdf)
                a.title = doc.title
                a.contentDescription = String(text.prefix(1000))
                a.keywords = doc.tags + [doc.folder.displayName, "scan", "papercrisp"]
                return a
            }()
        )
        CSSearchableIndex.default().indexSearchableItems([item])
    }
}

import AppIntents

struct ScanWithPapercrispIntent: AppIntent {
    static var title: LocalizedStringResource = "Scan with Papercrisp"
    static var openAppWhenRun: Bool = true
    func perform() async throws -> some IntentResult {
        await AppRouter.shared.openScanner(autoShutter: true)
        return .result()
    }
}

struct AskPapercrispIntent: AppIntent {
    static var title: LocalizedStringResource = "Ask my scans"
    @Parameter(title: "Question") var question: String
    static var parameterSummary: some ParameterSummary { Summary("Ask \(\.$question)") }
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let answer = try await AskService.shared.answer(question: question)
        return .result(dialog: "\(answer.text)")
    }
}
```

- **分享扩展**：接收图片/PDF → 写入 Inbox 文档 → 后台跑管线 → 通知 "Crisped ✓"；不打开主 App 也能完成。
- **小组件**：小号 `Scan` 一键深链；中号 `Recent 3 scans`；锁屏 `Scan` 圆形按钮。
- **Live Activity（ActivityKit）**：批量扫描/批量擦除/批量收据时显示 "Crisping 7 / 25" 进度与暂停按钮。
- **Files 集成**：`UIFileSharingEnabled = YES` + `LSSupportsOpeningDocumentsInPlace = YES`，用户可在系统"文件"里直接看到 `Papercrisp` 文件夹（导出 PDF 收藏夹）。

# 九、AI 与价格策略（极端重要）

## 9.1 双 AI 引擎分工（Apple 端侧优先，GLM-5.3-Flash 负责碾压级重活）

| 任务 | 引擎 | 为什么 | 成本 | 免费用户 | 付费用户 |
|---|---|---|---|---|---|
| 抠边/透视/展平/增强/摩尔纹 | Apple Vision + Core Image + 自研 | 端侧、快、准、隐私 | 0 | 无限 | 无限 |
| 印刷体 OCR（26 语言） | Vision `RecognizeDocumentsRequest` / `RecognizeTextRequest` | 系统级准确率，离线，保留段落表格 | 0 | 无限 | 无限 |
| 版面结构（段落/表格/列表/条码） | Vision `RecognizeDocumentsRequest`（iOS 26） | 无需 LLM 就能还原表格 | 0 | 无限 | 无限 |
| Print Again 手写擦除 | 自研 CV + Core ML StrokeSeg | 必须像素级编辑，LLM 不做这个 | 0 | 3 页/月 | 无限 |
| 自动标题 / 自动文件夹 / 一句话摘要 | **Apple FM（iOS 26+）** → 降级规则 → BYO/GLM | 4K token 足够处理一页文本；0 成本；离线 | 0 | 20 次/月 | 无限 |
| 语义搜索（本地） | `NLEmbedding` + 向量余弦 + 关键词 FTS | 纯端侧，永不外发 | 0 | 无限 | 无限 |
| 翻译（常规） | Apple Translation（iOS 26+） | 端侧、20+ 语言 | 0 | 10 页/月 | 无限 |
| 收据字段抽取（常规） | Vision 结构 + 正则/规则 | 端侧、无网可用、快 | 0 | 1 张/天 | 无限 |
| **手写转录**（潦草笔记/医生字/老师批注） | **GLM-5.3-Flash**（视觉） | Apple FM 不接收图片；Vision 手写弱；GLM 原生多模态 | 1 积分/页 | 20 试用积分 | 60 积分/月 或 BYO |
| **复杂表格还原**（合并单元格/跨页/手写混排） | **GLM-5.3-Flash**（视觉 + 推理） | 1M 上下文 + 强制思考，还原成 JSON 表格最稳 | 1 积分/页 | 试用积分 | 积分/BYO |
| **文档问答 Ask**（单页/多页/整册） | FM（短）→ **GLM**（长/多页） | 跨 20 页问答超出 4K 窗口 | 1–2 积分 | 试用积分 | 积分/BYO |
| **合同审查 / 文档对比** | **GLM-5.3-Flash**（thinking high） | 需要推理与长上下文 | 2 积分 | 试用积分 | 积分/BYO |
| **收据批量核对**（10–25 张） | **GLM-5.3-Flash**（可关闭） | 多图一致性校验、异常提示 | 1 积分/张 | 试用积分 | 积分/BYO |
| **擦除结果校验** `Pro AI Check` | **GLM-5.3-Flash**（视觉） | 检查残留手写 / 误擦印刷体 | 1 积分 | 试用积分 | 积分/BYO |
| **任意 BYO 模型任务** | 用户自己的 OpenAI / Claude / Gemini / DeepSeek / GLM / 自定义 | 付费后可无限、可买断，0 边际成本 | 0（用户付给 Provider） | ❌ 需 Pro/Lifetime | 无限 |

**结论**：**Apple AI 负责"快、私、免费"的 90%，GLM-5.3-Flash 负责"只有大模型才能干"的 10% 并形成对 CamScanner / Scanner Pro / Genius Scan 的体验代差**（手写理解、整册问答、合同推理、复杂表格）。单纯 Apple AI 无法碾压对手——必须组合。因此：**GLM 积分不可买断无限**。

## 9.2 为什么 GLM-5.3-Flash 是对的选择（2026-12 核查）

| 维度 | GLM-5.3-Flash 实况 | 对我们的意义 |
|---|---|---|
| 架构 | 320B MoE / 18B 激活，原生多模态 | 视觉理解 + 推理一个模型搞定，不需要 OCR→文本→LLM 拼管线 |
| 上下文 | 1,000,000 token | 可一次喂整本 50 页文档做问答/对比 |
| 思考 | 强制思考，档位 `low/high/max`（不可关闭，关闭报 1210） | 简单任务 `low` 控成本；合同审查 `high` 提质量；`max_tokens` 必须 ≥4096，视觉 ≥8192 |
| 视觉 | 支持图片输入（data URL base64） | 手写/表格/收据/表单直接看图 |
| 价格 | 约 $0.07–0.15/M 输入、$0.24–0.50/M 输出（渠道不同） | 单次任务成本 ≈ $0.001–0.007，支撑 60 积分/月成本 <$0.25 |
| 端点 | 国内 `open.bigmodel.cn`（人民币）/ 国际 `api.z.ai`（美元，面向美国优化）；同一 Key 两端通用 | **面向美国用 `api.z.ai`**；BYO 允许用户自选改 Base URL 为 BigModel |
| 模型 ID | `glm-5.3-flash` | Worker 默认值，BYO 可自定义 |
| 返回解析 | 只读 `choices[0].message.content`；忽略 `reasoning_content`；`finish_reason=="length"` 视为失败并退积分 | 防"空回答"差评 |

## 9.3 定价策略（站内订阅 B 混合版：免费 + 月/年订阅 + 非 GLM 买断 + 积分包 + BYO）

> 先回应题目要求的 a/b/c/d 四类策略如何落到本产品：
> - **a 完全免费（引流）**：本产品的"扫描 + OCR + 增强 + 导出"永久免费（对标个人用户），用来做口碑与 ASO 排名；但 **GLM 云 AI 与批量/无限擦手写不可免费无限**（有真实 API 成本）。
> - **b 下载前付费**：❌ 不用。扫描类目靠规模，付费下载会直接输给免费竞品。
> - **c 站内订阅 A（一次性买断全部功能）**：❌ **不能买断 GLM 无限**（消耗品）。因此把"可买断的"与"不可买断的"拆开：**Lifetime $49.99 买断全部端侧能力 + BYO 无限，不含云积分**——这正好符合"BYO 模式的 AI 功能付款后无限次且支持一次性买断"。
> - **d 站内订阅 B（免费 + 7 天/月付/年付 + 一次买断）**：✅ **采用本体**：免费层 + 月付 $3.99 + 年付 $19.99（主推）+ Lifetime $49.99（端侧+BYO）+ 积分包（云 AI 消耗品）。**不提供自动免费试用**（避免"试用后静默扣款"类差评），改为首次赠 20 积分让用户**先爽再决定**。

### 9.3.1 最终价格表

| 档位 | 价格（US） | 折算 | 包含 | 不包含 | 对标 |
|---|---|---|---|---|---|
| **Free** | $0 | — | 无限扫描/矫正/Crisp Engine 基础、无限 OCR、无限 PDF 导出（无水印无广告）、3 页/月 Print Again、20 次/月 AI 自动标题、本地搜索、1 张/天收据抽取、**20 个一次性试用积分** | 批量收据、无限擦手写、GLM 云 AI（超出试用）、BYO、批量翻译 | 比 CamScanner/Scanner Pro 免费层大方得多 |
| **Pro Monthly** | **$3.99 / 月** | $3.99/月 | 全部端侧 Pro：Print Again 无限、AI 自动标题无限、自动归档、批量收据、翻译、签名、ID Kit、文档对比（端侧部分）、**每月 60 积分**、**BYO 无限** | 无 | CamScanner $9.99/月；Scanner Pro Plus $7.99/月起 |
| **Pro Yearly（主推）** | **$19.99 / 年** | **$1.67 / 月** | 同上，60 积分/月（按月释放，共 720/年）、BYO 无限 | 无 | CamScanner $59.99/年；Scanner Pro ≈$95.88/年；Genius Scan Ultra $39.99/年；iScanner ≈$39.99/年；Adobe ≈$239.88/年 |
| **Lifetime** | **$49.99 一次性** | ≈2.5 年回本 | 全部端侧 Pro 永久 + BYO 无限永久 + 未来端侧新功能永久 | **不含云 AI 积分**（页面上用一行小字明示；可随时买积分包） | 类目几乎无人提供买断；对"订阅疲劳"人群杀手级 |
| **积分包 100** | $4.99 | $0.050/积分 | +100 积分，永不过期 | — | 应急用 |
| **积分包 400** | $14.99 | $0.037/积分 | +400 积分 | — | 常用 |
| **积分包 1000** | $29.99 | $0.030/积分 | +1000 积分 | — | 小团队/重度 |

**积分消耗表（写进 App 与官网，永不变更暗改）**：

| 动作 | 积分 | 说明 |
|---|---|---|
| Ask 单页/短问 | 1 | 端侧 FM 能答的不走 GLM，不扣积分 |
| Ask 多页/整册 | 2 | ≤50 页，1M 上下文 |
| 手写转录（每页） | 1 | 输出结构化文本 |
| 复杂表格还原（每页） | 1 | 输出 JSON → XLSX |
| 收据批量核对（每张） | 1 | 端侧先抽，GLM 仅校验/补漏 |
| 合同审查 | 2 | thinking high |
| 文档对比 | 2 | 两份 ≤30 页 |
| 擦除校验 `Pro AI Check` | 1 | 仅用户主动点 |
| 自动标题（GLM 兜底） | 1 | 端侧 FM 可用时永不扣 |

### 9.3.2 为什么这个价格能"碾压"而不是"凑合"

| 竞品价格 | 折合年 | Papercrisp 年付 $19.99 对比 | 结论 |
|---|---|---|---|
| CamScanner $59.99/年（$9.99/周） | $59.99（周付 $519） | **1/3 价格** | 便宜 67% |
| Scanner Pro Plus $7.99/月 | $95.88 | **1/4.8 价格** | 便宜 79% |
| Adobe Scan + Acrobat $19.99/月 | $239.88 | **1/12 价格** | 便宜 92% |
| iScanner Pro ≈$39.99/年 | $39.99 | **1/2 价格** | 便宜 50% |
| Genius Scan Ultra $39.99/年 | $39.99 | **1/2 价格** | 便宜 50% + 免费层多 OCR/自动命名 |
| Apple 备忘录扫描 | $0 | 免费对免费：我们免费层同样无水印，且多 OCR/自动命名/擦手写/批量 | 免费层就能赢系统扫描 |

> 定价心理学：$19.99/年 锚定在"$1.67/月，不到一杯咖啡"，同时在付费墙上并排展示 "$1.67/月 vs $7.99/月 的其它扫描 App"——让用户**看到差价**而不是看到价格。Lifetime $49.99 锚定在 "2.5 年回本"，转化订阅疲劳人群。

## 9.4 单位经济学（保守测算）

| 项目 | 数值 | 来源 |
|---|---|---|
| GLM 单次输入 | ≈1.5k–2.5k token（1 图 ≤1536px + 提示词 800） | 估算 |
| GLM 单次输出 | ≈0.5k–2k token（reasoning 计入） | 估算 |
| 单次综合成本（按 $0.30/M 混合单价保守取） | ≈$0.001–0.004（合同审查 thinking high ≈$0.006–0.010） | 估算 |
| Pro 年付月均收入 | $1.67 | — |
| 月均 60 积分全用完成本 | ≈$0.06–0.24（含 6 次合同审查时 ≈$0.30） | 估算 |
| 年付毛利（扣 Apple 15% Small Business） | 收入 $16.99/年，成本 ≈$0.7–3.6/年 → **毛利率 79%–96%** | 估算 |
| 积分包 100 售价 $4.99 | 成本 ≈$0.10–0.40 → 毛利率 92%–98% | — |
| 买断 $49.99 | 0 边际成本（仍扣 Apple 15%），后续 BYO 0 成本；仅端侧运维 | 最健康现金流 |
| 盈亏平衡（固定成本假设：$99 开发者 + Worker $5/月 + 域名/设计 ≈ $300/月） | 约 18 个年付订阅/月 | — |

**风险对冲**：GLM 涨价 2 倍 → 毛利率仍 >70%；若涨 5 倍 → 降每月积分到 40 或提价到 $24.99（新用户生效，老用户 12 个月价格锁定以保口碑）。

## 9.5 付费墙版式与文案（直接可抄）

```
┌──────────────────────────────────────────┐
│                  ✕                       │
│   Print Again is a Pro feature           │
│   You've erased 3 of 3 free pages        │
│   this month. Keep going with Pro.        │
├──────────────────────────────────────────┤
│  ┌────────────────────────────────────┐  │
│  │ ★ BEST VALUE         SAVE 58%      │  │
│  │ Pro Yearly                         │  │
│  │ $19.99 / year   ($1.67 / month)    │  │
│  │ ✓ Unlimited erase + all Pro tools  │  │
│  │ ✓ 60 AI credits every month        │  │
│  │ ✓ Bring your own API key (unlimited)│ │
│  │              [ Start Yearly ]      │  │
│  └────────────────────────────────────┘  │
│  ┌────────────┐  ┌────────────────────┐  │
│  │ Yearly     │  │ Lifetime $49.99    │  │
│  └────────────┘  └────────────────────┘  │
│  Monthly $3.99 / month                    │
│  ─────────────────────────────────────   │
│  Need more credits? 100 for $4.99  ›      │
│  Already paid? Restore Purchases          │
│                                           │
│  No ads. No watermark. Cancel anytime in  │
│  Settings. Billed through your Apple ID.  │
│  Lifetime includes on-device AI and BYO;  │
│  cloud AI credits sold separately.        │
│                                           │
│              Not now                      │
└──────────────────────────────────────────┘
```

**文案规则**：首行永远说"你刚刚用的是什么功能"（情境相关），不卖焦虑；`Not now` 明确可见；价格旁边永远带"取消方式 + 计费方"；不出现倒计时、不出现"仅剩 X 席"。

## 9.6 合规与反暗黑模式清单（必须逐条过审）

| 项 | 做法 |
|---|---|
| Apple 3.1.2 订阅披露 | 标题、时长、价格、自动续订、取消路径全部在购买页可见 |
| 恢复购买 | 付费墙与设置页均有 `Restore Purchases` |
| 管理订阅 | 设置 → Subscription → `Manage Subscription` 深链系统页；文案教用户 2 步取消 |
| 积分与买断边界 | Lifetime 卡片明示"不含云 AI 积分"；积分包为消耗品、标明数量与永不过期 |
| 退款 | 明示"退款由 Apple 处理"，App 内不承诺退款（可提供支持邮箱协助指引） |
| 无默认试用 | 不设自动扣款试用；首赠 20 积分由 Worker 发放，不绑卡 |
| 账号 | 无账号体系；设备 UUID 仅用于积分账本 |
| 隐私 | 隐私政策逐条对应 §7.9；ATT 不弹（不追踪）；App Privacy 如实申报 |
| AI 内容 | Ask 回答带页码引用；医疗/法律/税务类回答加一行 "Not professional advice." |
| 儿童 | 4+ 分级；无社交/UGC 公开展示 |

## 9.7 价格与促销节奏（12 个月）

| 时间 | 动作 | 目的 |
|---|---|---|
| 上线首月 | 年付 $14.99 早鸟价（Launch 价，标注截止日期，真实结束） | 冲首批评论与榜单 |
| 1–4 月（美国报税季） | 首页横幅 "Tax season: Receipts → spreadsheet in one tap"；不发折扣，发积分包促销（400 积分 $11.99） | 抓住 1099 人群 |
| 7–8 月（Back to School） | 教师/家长 Print Again 话题；年付 $19.99 不动价，送 100 积分 | 病毒传播 + 提升客单 |
| 11 月（黑五） | Lifetime $39.99（限时 5 天） | 转化订阅疲劳用户 |
| 全年 | 无假倒计时、无"仅此一次"（除真实节点） | 品牌信任 |

---

# 十、UI 设计规范（美国市场主流趋势 2026）

## 10.1 设计语言：**Crisp Design Language**

- **关键词**：Calm · Paper-white · One accent · Camera-first · Liquid Glass（iOS 26 原生材质）· 大字 · 留白。
- **参考气质**：Apple 备忘录扫描的"直接" + Things 的"克制" + Linear 的"精确" + 美式工具类 App（Scanner Pro）的"可信"。
- **反模式**：不使用渐变紫/蓝"AI 味"、不使用玻璃拟态堆叠、不使用游戏化彩带、不使用高饱和红黄促销条。

## 10.2 设计 Token

| Token | 值 | 用途 |
|---|---|---|
| `ink` | `#0E1116` | 主文字/图标；深色模式背景 |
| `inkSecondary` | `#5B6470` | 次级文字 |
| `paper` | `#FAF9F6` | 暖纸白背景（浅色模式） |
| `surface` | `#FFFFFF` | 卡片 |
| `cobalt` | `#2563EB` | 唯一主强调色：快门环、主按钮、选中态 |
| `cobaltPressed` | `#1D4ED8` | 按压态 |
| `signal` | `#F59E0B` | 提醒/积分不足/待处理（极少用） |
| `success` | `#16A34A` | `Filed ✓` / 成功轻提示 |
| `danger` | `#DC2626` | 删除/错误 |
| `hairline` | `rgba(14,17,22,0.08)` | 分割线 |
| 圆角 | `card 20 / button 14 / chip 999` | — |
| 间距 | 4pt 网格；页面边距 20pt | — |
| 字体 | SF Pro Display（标题 28–34 Bold）/ SF Pro Text（正文 17 Regular）/ SF Mono（金额、日期、文件名，tabular） | Dynamic Type 全支持 |
| 触感 | 快门 `.light`；完成 `.success`；警告 `.warning` | — |
| 动效 | 标准 0.28s `.snappy`；前后对比擦除 0.35s；结果卡 0.35s spring(damping 0.86) | Reduce Motion 时降级为淡入 |
| 图标 | SF Symbols 6（`doc.viewfinder`、`text.viewfinder`、`eraser`、`sparkles`、`tray.and.arrow.down`） | 统一 1.5pt 线宽 |

## 10.3 关键页面线框（iOS 26 Liquid Glass 版）

**① 相机首页（打开即扫）**

```
┌──────────────────────────────────────────┐
│  ⚙︎                              ⚡︎  💡︎  │  ← 玻璃圆形按钮，右上
│                                          │
│        [ 实时取景，纸张四角高亮 ]          │
│         四角变绿 = 已锁定                 │
│                                          │
│            ◯  稳定度环 0.4s              │
│                                          │
├──────────────────────────────────────────┤
│  [ Receipts ] [ Docs ] [ ID ]  ← 模式   │  ← 玻璃胶囊分段
│  ┌────┐            ◉               ┌───┐ │
│  │库缩│         快门(自动)          │相册│ │
│  └────┘                            └───┘ │
│  Auto shutter ● ON    连续模式 ● ON       │
└──────────────────────────────────────────┘
```
- 左下角：最近一张扫描的缩略图（点开进结果卡）。
- 底部控制条：`Auto shutter` 与 `连续模式` 默认开，一眼可见可关。
- 首次进入只在取景器上方显示一行提示 `Point at any page. We never upload.` 3 秒后淡出。

**② 结果卡**（见 §6.3 ASCII 线框）——大图 + 可拖前后对比 + AI 标题（打字机 0.2s）+ 文件夹 chips + 3 主按钮 + 横滑增强动作。

**③ 文档库**

```
┌──────────────────────────────────────────┐
│  Library                    🔍   Ask ✨   │
│  [All] [Receipts] [School] [Taxes] [+]   │  ← 横向文件夹 chips
├──────────────────────────────────────────┤
│  ┌────┐  2026-12-18 CVS Receipt $42.17   │
│  │缩略│  Receipts · Dec 18 · 1 page  ›   │
│  └────┘                                  │
│  ┌────┐  2026 Lease — Apartment 12B      │
│  │缩略│  Contracts · Dec 15 · 8 pages ›  │
│  └────┘                                  │
│  ...                                     │
├──────────────────────────────────────────┤
│   [ Scan ]      [ Library ]     [ Ask ]  │  ← 3 Tab；Scan 为中央凸起
└──────────────────────────────────────────┘
```
- 左滑卡片：Share / Delete；长按：Merge / Move / Add tag。
- 搜索框输入即搜标题 + OCR 全文 + 语义；`Ask ✨` 切到自然语言问答。

**④ Ask（对话式文档检索）**

- 空态显示 3 个建议问句（基于最近文档）："How much did I spend at CVS this month?" "What's my deductible?" "Summarize this lease's pet policy."
- 回答卡片：结论 + 引用 `[Lease p.3]`（点引用跳到对应页高亮）+ 引擎标记（`On-device` / `GLM-5.3-Flash` / `Your key`）。

**⑤ 设置（信任中心）**

```
Settings
├── Subscription            Pro Yearly · renews Jan 18, 2027  ›
├── AI Credits              47 left · Buy packs  ›
├── AI Providers (BYO)      GLM · OpenAI · Claude · Gemini · DeepSeek · Custom ›
├── Privacy Dashboard       0 uploads in last 30 days  ›
├── Sync                    iCloud · On  ›
├── Defaults                Auto-shutter ON · Continuous ON · Auto-title ON
├── Appearance              System / Light / Dark
├── Import / Export         Export all as ZIP
└── About                   Version · Licenses · Privacy Policy · Terms
```

## 10.4 视觉资产交付清单

| 资产 | 规格 | 要点 |
|---|---|---|
| App 图标 | 1024×1024，无透明、无圆角（系统裁切） | 纸白底 + 钴蓝扫描线 + 右上角"脆边"纸角；小尺寸 40px 仍可辨识 |
| 启动图 | 纯色 `paper` + 居中图标（无文字） | 启动 ≤1.2s |
| 6 张截图（1290×2796） | 见下 | 第一张决定 60% 转化 |
| 预览视频（30s，竖屏） | 见 §11.3 | 前 3 秒必须有"魔法" |

**截图顺序与文案（必须用这个顺序）**：

1. `Snap it. Crisp it. Done.` — 相机取景 + 自动快门（展示"零点击"）
2. `Erase handwriting. Print it blank again.` — 前后对比（最强差异化，放第 2 张）
3. `It names and files every page for you.` — 结果卡自动标题 + 文件夹
4. `Receipts → spreadsheet, in one tap.` — 收据表格导出
5. `Ask anything about your documents.` — 问答 + 引用
6. `No watermark. No ads. No account. $1.67/mo.` — 价格透明 + 隐私徽章（放最后做临门一脚）

## 10.5 可访问性与本地化

- VoiceOver：快门按钮 `"Scan page. Auto shutter is on."`；结果卡标题 `"Title, 2026-12-18 CVS Receipt"`；前后对比滑块可键盘调节。
- Dynamic Type 到 AX5 不截断：标题两行降级；按钮文本可换行。
- 对比度 ≥ 4.5:1；点击区 ≥ 44×44pt；支持左手模式（快门可移到左下）。
- Reduce Motion：关闭前后对比擦除动画与打字机，改淡入。
- 本地化：首发 `en-US`；第二语言 `es-US`（美国西语人群，2027 Q1）；随后 `de-DE / fr-FR / ja-JP / zh-Hans`。
- 日期/金额：`DateFormatter` 跟随 Locale；金额用 SF Mono tabular 对齐。

---

# 十一、增长与 ASO 执行清单

## 11.1 关键词地图（US，按意图分层）

| 层 | 词 | 落位 |
|---|---|---|
| 类目头部 | scanner app, document scanner, pdf scanner, scan to pdf, cam scanner, receipt scanner, ocr scanner | 标题 + 副标题（scanner/PDF）+ Keywords |
| 场景长尾 | receipt to excel, scan receipt to spreadsheet, erase handwriting, blank worksheet, remove handwriting from worksheet, scan textbook, sign pdf, scan documents to word, translate scanned document | Keywords + 描述 + 截图文案 |
| 替代词 | scanner alternative, no watermark scanner, free scanner no ads, private scanner, offline scanner | 描述 + 官网 SEO（不写竞品名进 Keywords） |
| 品牌防守 | papercrisp, crisp it | 标题 |

> 上架后每 2 周看 App Store Connect 搜索来源词，把"高曝光低转化"词从 Keywords 换掉（Keywords 是 100 字符空间，动态滚动）。

## 11.2 Search Ads（Apple Ads）投放

| 活动 | 词 | 出价策略 | 预算 |
|---|---|---|---|
| 品牌防守 | papercrisp | 低价（$0.30 CPT） | $5/天 |
| 类目进攻 | scanner app, pdf scanner, document scanner | $1.2–2.0 CPT，按 install CPA 优化 | $20/天起 |
| 痛点拦截 | erase handwriting worksheet, receipt to excel, remove handwriting | $0.8 CPT（低竞争高意图） | $10/天 |
| 竞品/退役承接 | microsoft lens, lens alternative（不投竞品商标词） | $0.9 CPT | $10/天 |

## 11.3 TikTok / Reels 病毒脚本（30 秒，竖屏）

| 秒 | 画面 | 字幕 |
|---|---|---|
| 0–3 | 一张写满字的练习纸刚被拍下，手指一划，手写瞬间消失 | `Watch the handwriting disappear.` |
| 3–8 | 对比滑动：左原图、右空白 | `Print it blank again. No photocopier.` |
| 8–14 | 收据像扑克牌一样连拍，10 张自动变表格 | `10 receipts → 1 spreadsheet.` |
| 14–20 | 结果卡自动打出标题并归档 | `It names and files it for you.` |
| 20–26 | 设置页价格与隐私面板 | `$1.67/mo. No watermark. No ads. No account.` |
| 26–30 | Logo + `Papercrisp` | `Snap it. Crisp it. Done.` |

**GEO/AEO（AI 搜索优化）**：官网做 3 篇可被 ChatGPT/Perplexity 引用的对比长文（`Papercrisp vs CamScanner`、`How to erase handwriting from a worksheet`、`Receipt to Excel without typing`），结构化 FAQ Schema，写清价格与隐私。

## 11.4 评论与口碑

- 触发时机：第 3 次成功导出 PDF **之后**，或首次 Print Again 成功之后；绝不在失败/付费墙后弹。
- 预选文案：`We'd love a quick rating — it helps other paper people find us.`
- 差评响应 24h 内：退款指引 + 修复时间点；把高频差评词（"crash"、"missing OCR"）转为测试用例。
- 教师/家长 KOL 种子：开学季寄 50 个 Lifetime 兑换码给 K-12 教师博主（兑换码走 App Store Offer Codes）。

## 11.5 App Store Featured 提报

- 主题：Back to School（Print Again）、Privacy（端侧 AI）、Apple Intelligence（Foundation Models 集成）、Small Business。
- 提报材料：30s 预览、隐私说明图、`Take a look inside` 文案：`The scanner that erases handwriting, names your documents and never uploads a page unless you ask.`

---

# 十二、风险与对策

| 风险 | 概率 | 影响 | 对策 |
|---|---|---|---|
| 品牌名 Papercrisp 被抢注/近似商标驳回 | 低 | 高 | 立即预占 App Store Connect 名称 + 域名；USPTO 检索；备选 Crispen / Paperloom / Papertide 一字替换 |
| Apple 审核：令牌/积分/AI 功能被质疑 3.1.2 / 4.7 | 中 | 高 | 订阅披露齐全；积分包明确消耗品；AI 输出加"非专业建议"；审核备注提供沙盒演示账号（无需登录）与积分测试路径 |
| 隐私声明与实现不一致被拒 | 中 | 高 | `PrivacyInfo.xcprivacy` 与真实数据流逐项核对；无账号、无 ATT、无第三方 SDK |
| App Review 质疑"供参考的额度页"说明不清 | 中 | 中 | Lifetime 卡片中文字明示"不含云积分"；Blog 与 FAQ 解释 |
| GLM 涨价 / 限流 / 宕机 | 中 | 中 | 多端点（api.z.ai 主 + BigModel 备）；BYO 兜底；扣费先冻结失败退；监控 5xx 告警 |
| 免费用户刷试用积分 | 中 | 中 | App Attest + 每设备一次性 + D1 唯一索引 + 速率限制（每分钟 6 次） |
| Apple 端侧 FM 在旧设备不可用 | 高 | 低 | 降级规则 + GLM/BYO；文案不承诺"全设备离线 AI" |
| Print Again 擦不干净被差评 | 中 | 高 | 黄金样本回归；`More clean` 滑杆；Pro AI Check；示例图只展示真实效果不夸大 |
| Apple Notes 免费竞争 | 高 | 中 | 免费层比它快、比它会整理；截图 1、3 强调"0 点击 + 自动命名" |
| CamScanner 品牌惯性 | 高 | 中 | 价格锚定对比 + "无周付陷阱" 内容营销 + 隐私人群 |
| 体积过大 | 中 | 中 | 不打包 OpenCV；CoreML 模型 ≤5MB；按需下载资源（On-Demand Resources） |
| 电池/发热 | 中 | 中 | 采集不预览重计算；推理用 Neural Engine；后台任务感知 `ProcessInfo.thermalState` |

---

# 十三、施工清单（交给任意 LLM / 开发者的执行顺序）

> 严格按 M0 → M7 执行；每个阶段先写测试再写实现；每阶段结束提交一份"验收报告"（满足 §5.1 Exit Criteria）。

## Phase M0 — 骨架
1. `git clone https://github.com/pencilresearch/OpenScanner` 作为参考；新建 Xcode 工程 `Papercrisp`（SwiftUI，iOS 17.0+，Swift 6）。
2. 接入 `ZIPFoundation`（SwiftPM）；写入 `THIRD_PARTY_NOTICES.md`（MIT 声明）。
3. 建 4 个本地 Package：`CrispEngine`、`CrispAI`、`CrispErase`、`CrispPay`；`CrispKit` 放模型与存储。
4. 配置 `PrivacyInfo.xcprivacy`：无追踪；UserDefaults 需要理由（CA92.1）；文件时间戳 API 理由。
5. 写入 Bundle 显示名 `Papercrisp`；图标按 §10.4 生成；`UIFileSharingEnabled` 等 Info.plist 键。

## Phase M1 — 采集与库
6. 实现 §8.1 模型 + §8.2 FileVault + `ModelContainer`（CloudKit private）。
7. 实现 `SystemDocumentScanner`（§8.3）跑通"拍摄 → 写入 → 结果卡"。
8. 实现 `CrispCaptureController`（自动快门 + 稳定度 + 连续模式）。
9. `CrispPipeline` 状态机（先只做 `captured → rectified → cleaned → ready`，OCR 先 stub）。
10. 验收：单页 ≤3s；20 页连续；飞行模式；双设备 iCloud 同步。

## Phase M2 — 导出闭环
11. `PDFExporter` 多页 PDF + 页序/删页/合并 + 压缩档位（1500px/2000px/原图）。
12. iPad 分栏 + `ShareLink` + `Files` 导出；UIActivity 支持 AirDrop/邮件。
13. 验收：20 页 <3s；邮件档 ≤2MB 可读。

## Phase M3 — Crisp Engine
14. `CrispEngine.rectify` 接 Vision 文档分割（`VNDetectDocumentSegmentationRequest` 或 `DocumentObservation` 四点）。
15. `decide()` 真实现（vImage 直方图 + 拉普拉斯方差 + 摩尔纹检测 + 卷曲检测）。
16. 自适应阈值 Metal kernel（局部均值）；`MoireSuppressor`；`ArtifactMasker`（手指/阴影）。
17. 黄金样本 200 张（自采 + 真实拍摄）跑回归；输出每张前后对比图到 `Tests/Reports`。
18. 验收：自动预设正确率 ≥90%；≤800ms/页（A16）。

## Phase M4 — OCR 与整理
19. `CrispOCR`（§8.6）：iOS 26 结构版 + iOS 17 兜底；`OCRDocument` 写 `p4_text_*.json`。
20. `PDFExporter.makeSearchablePDF`（文本层）。
21. `AppleMetaAI`（§8.7）+ 规则降级；自动标题/自动文件夹写入 `Document`（尊重 `userRenamed`）。
22. FTS 索引 + `NLEmbedding` 向量 + Spotlight（§8.12）；搜索框（标题/全文/语义三路融合 RRF）。
23. 验收：OCR 词准确率 ≥98%；自动标题 90% 无需改；搜索 ≤300ms/5000 页。

## Phase M5 — Print Again
24. `HandwritingEraser`（§8.5）端侧管线；`MaskUtil` 工具；接 Color 掩码 + OCR 印刷框。
25. 训练/集成 `StrokeSeg`（规格见 §8.5）；`More clean` 滑杆；前后对比 UI。
26. 批量擦除 + Live Activity；导出 `blank.pdf`。
27. 验收：手写去除 ≥98%，印刷误擦 ≤1%；≤1.5s/页；打印干净。

## Phase M6 — 商业化 + 云 AI
28. Worker 部署（§8.10）：D1 schema、Secret `GLM_API_KEY`、自定义域、`/v1/ai`、`/v1/iap/verify`、`/v1/iap/notify`、`/v1/credits`。
29. StoreKit 2（§8.9）：6 个商品 + 沙盒测试；`AppTransaction` 传给 Worker；积分余额刷新。
30. `PapercrispCloud`（§8.8.2）+ `CreditCost`；任务：`ask`、`transcribe`、`contract`、`receipt`、`verifyErase`。
31. 收据批量：`RecognizeDocumentsRequest` 抽字段 + 表格预览 + CSV/XLSX 导出。
32. 付费墙（§9.5）+ 透明定价 + 积分包。
33. 验收：沙盒购买→到账→消耗→失败退款全链路；402/401/5xx 全有 UI。

## Phase M7 — BYO + 打磨 + 提审
34. BYO（§8.8.3）：6 类 Provider + 自定义 Base URL/模型 + Keychain + Test connection；设置页入口。
35. Apple Translation（iOS 26+）；签名；ID Kit；文档对比；View/Edit 页。
36. 可访问性逐页过；本地化 `Localizable.xcstrings`；深色模式；Reduce Motion。
37. TestFlight 50 人内测（重点：教师 10 人、自由职业 10 人、隐私敏感 10 人）。
38. App Store 素材：6 截图 + 30s 预览 + 文案（§0.3 / §10.4 / §11.3）。
39. 提审；准备 App Review 备注：无账号、无需登录、沙盒积分测试路径、Lifetime 不含云积分说明。

## Phase M8 — 上线后 30 天
40. 每日看：崩溃率、扫描→入库时间、Print Again 成功率、付费墙转化、402 比例、退款率、差评关键词。
41. 周更：关键词轮换、评论回复、A/B 截图 1 与付费墙价格卡（用 StoreKit Product Page 优化工具或远程配置，不搞暗黑）。
42. 第 30 天复盘：若年付转化 <2%，检查首启 3 秒体验与截图 2 的擦手写演示；若退款 >4%，检查 402/失败文案与积分规则是否清晰。

---

# 十四、需要你提供的东西（GLM-5.3-Flash API）

> **本文档的代码与架构已按"GLM-5.3-Flash 走 Cloudflare Worker 代理"完整设计完毕。**
> **现状说明（2026-12-25 确认）**：前端已有 GLM Key 与配置方法，不需要重新申请或另行索要；**BYO Api 部分直接按「iOS 生成 skill」的相应标准配置即可**（多模型：GLM / OpenAI / Anthropic Claude / Gemini / DeepSeek / 自定义模型，绝不写死单一模型；Key 存 Keychain）。若后续要启用"内置 GLM 积分通道"（Pro 每月 60 积分），只需把现有前端配置中的 GLM Key 写入 Worker Secret `GLM_API_KEY`（值不落盘、不进代码库），其余照 §8.10 执行。

需要的材料（按你的实际情况选择，二选一）：

| 选项 | 你需要提供 | 我会做什么 |
|---|---|---|
| A（复用现有前端配置，推荐） | 无需新 Key：直接复用你前端已有的 GLM Key 与配置方法；若启用内置积分通道，提供 Cloudflare 账号（Account ID / 可部署 Worker 的 API Token）＋ 一个托管在 Cloudflare 的域名（如 `papercrisp-api.yourdomain.com`） | 按「iOS 生成 skill」标准配置 BYO（GLM/OpenAI/Claude/Gemini/DeepSeek/自定义 + 自定义 Base URL/模型）；把现有 Key 注入 Worker Secret `GLM_API_KEY`，部署 `papercrisp-proxy`，跑通 `/v1/ai` 与积分扣减 |
| B（先开发后注入） | 先不提供任何材料；确认项目立项 | 先把 App 侧 + Worker 侧代码写完并用 `wrangler dev` + 本地假 GLM 响应联调；你后续把现有前端 Key 注入即可真机验证 |

**配置说明（已按要求，不在本文档重复部署细节）**：
- GLM 配置遵循私有仓库 `https://github.com/asunnyboy861/GLM-Cloudflare`（gh 已认证可访问；本工作区 `GLM-Cloudflare-api/` 为其副本）里的 Worker + Secret + D1 配置规范；
- 本项目 Worker 名 `papercrisp-proxy`、D1 `papercrisp-db`、Secret 名 `GLM_API_KEY`，模型 `glm-5.3-flash`，端点 `https://api.z.ai/api/paas/v4/chat/completions`（美国用户走美元计价国际端）；
- **BYO Api 配置：严格按「iOS 生成 skill」的相应标准执行**（前端已有现成模块与 Key 配置方法，可直接配套使用，不需要过多研究）；同时兼容 "glm api config skill" 标准：
  - 多模型 Provider 列表：GLM（Z.ai / BigModel 可切 Base URL）、OpenAI、Anthropic Claude、Google Gemini、DeepSeek、自定义模型（OpenAI 兼容 Base URL + 任意模型名）；
  - Key 存 Keychain（`kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`），设置页提供 `Test connection`；BYO 不扣积分、付费后无限、可随买断永久使用；
  - 内置 GLM 积分通道（Pro 60/月、试用 20、积分包）与 BYO 并存：用户可在设置里选择 `Always use my key` 让全部 AI 任务走 BYO；
- 智谱文档：`https://docs.bigmodel.cn`（API 说明、SDK、错误码）；国际版 `https://docs.z.ai`；同一 Key 双端点通用。

> ⚠️ 再次强调：**GLM API 是消耗品，永远不能做成"买断后无限调用"**；本文档中已把 GLM 积分限定在 Pro 订阅每月 60 / 积分包 / 试用 20，Lifetime 明确不含云积分，BYO 由用户自付且可买断无限。

---

# 附录 A：竞品 / 项目 / 数据 索引（2026-12-25 核查）

| 类别 | 名称 | 链接 / 证据 |
|---|---|---|
| 复刻对象 | 汉王扫描王（Hanvon Scanner） | App Store CN id6445907276；功能：一键扫描/去折痕/去手指/曲面矫正/拍图识字/PDF↔Word·Excel/试卷去手写/屏幕去摩尔纹/证件管理；价格：CN 月 ¥15、年 ¥118；US 月 $0.99、年 $9.99；投诉：黑猫投诉 2026-03 退款纠纷（¥89）、2026-12 自动续费投诉 |
| 竞品 | CamScanner | App Store US 4.84★ / 2,023,722 评分；$9.99/周、$9.99/月、$59.99/年；免费 PDF 水印；强制账号；云默认 |
| 竞品 | Scanner Pro（Readdle） | App Store US 4.7★ / 30k+；Plus 低至 $7.99/月；免费导出带水印；端侧 OCR；iOS 26 端侧翻译 |
| 竞品 | Adobe Scan | App Store US 4.87★ / 1,619,324 评分；免费 + Acrobat 订阅（约 $19.99/月） |
| 竞品 | iScanner | App Store US 4.76★ / 1,417,661 评分；免费有广告、每日限分享 5 个；Pro ≈$39.99/年 |
| 竞品 | Genius Scan | App Store US 4.90★ / 1,387,602 评分；Ultra $39.99/年（OCR 付费） |
| 竞品 | Microsoft Lens | 2026 年退役，存量用户迁移窗口 |
| 系统自带 | Apple 备忘录 / 文件扫描 | 免费、抠边准；无自动命名/结构化/擦手写/批量收据 |
| 基座 | pencilresearch/OpenScanner | 1,123★ · MIT · SwiftUI/Core Data/CloudKit · 2024-09 更新 · App Store 在架 |
| 备选采集 | adorsys/YesWeScan | 113★ · Apache-2.0 · 2025-12 更新 |
| 工具 | weichsel/ZIPFoundation | 2,769★ · MIT · DOCX/XLSX 打包 |
| 工具 | RevenueCat/purchases-ios | 3,110★ · MIT · 可选权益同步 |
| 可选 | opencv/opencv | 92,161★ · Apache-2.0 · v2 展平兜底 |
| 研究 | docling-project/docling | 72,410★ · MIT · 版面/表格参考 |
| 研究 | PaddlePaddle/PaddleOCR | 94,940★ · Apache-2.0 · 手写/训练数据参考 |
| 端侧 AI | Apple Foundation Models | 端侧 4,096 token/会话；`@Generable` 结构化输出；iOS 26+；免费 |
| 端侧 OCR | Vision `RecognizeDocumentsRequest` | iOS 26 起；段落/表格/列表/条码；26 语言 |
| 云端 AI | GLM-5.3-Flash | 320B MoE / 18B 激活；1M 上下文；多模态（图+文）；强制思考（low/high/max）；`api.z.ai` / `open.bigmodel.cn`；约 $0.07–0.15/M 输入 |
| 代理基线 | GLM-Cloudflare（私有） | `https://github.com/asunnyboy861/GLM-Cloudflare`；同工作区 `GLM-Cloudflare-api/` |

# 附录 B：LLM 复刻执行指令（可直接粘贴给任意编码 Agent）

```
你是资深 iOS 工程师。请严格按《TR-20261225-扫描王Papercrisp复刻升级-操作指南.MD》实现 App "Papercrisp"。
硬性规则：
1) 先读 §四（架构）、§五（实现流程）、§六（用户流程）、§七（数据流）、§八（代码与编写规则）、§九（定价）、§十（UI）。
2) 按 §十三 的 M0→M7 顺序执行；每阶段完成即自检 Exit Criteria 并汇报，不得跳阶段。
3) 所有 UI 文案用英文；禁止出现任何竞品名称；App 名必须为 Papercrisp，标题 "Papercrisp AI PDF Scanner"，副标题 "Snap it. Crisp it. Done."，禁止冒号。
4) 扫描/OCR/PDF 导出永久免费无水印无广告；GLM 云 AI 只能扣积分（Pro 60/月、试用 20、积分包），Lifetime 不含云积分；BYO 支持 GLM/OpenAI/Anthropic/Gemini/DeepSeek/自定义，绝不写死单一模型。
5) GLM 调用规则：端点 https://api.z.ai/api/paas/v4/chat/completions；model "glm-5.3-flash"；thinking 必须显式 {"level":"low"}（视觉任务 max_tokens ≥8192）；只解析 choices[0].message.content；忽略 reasoning_content；finish_reason=="length" 视为失败并退积分；Key 只存 Worker Secret。
6) 不得虚构 Apple API：Foundation Models 仅在 #available(iOS 26.0, *) 使用并提供降级；OCR 用 RecognizeDocumentsRequest（iOS 26）与 VNRecognizeTextRequest（兜底）。
7) 先交付可运行的 MVP（M0–M2），再交付 AI 与 Print Again；每阶段附单元测试与验收报告。
```

# 附录 C：文档自检清单（交付前逐项确认）

- [x] 命名在最上方；无冒号；非"主词：副词"；App Store 搜索零冲突（2026-12-25）
- [x] 竞品深度分析含汉王扫描王 + 美国 6 大对手 + Apple 内置 + Microsoft Lens 退役
- [x] 痛点分级 + 用户原话 + 痛点→功能→定价映射
- [x] GitHub 二次开发研究（星标/协议/更新时间/改造点）
- [x] 实现流程图（Mermaid）
- [x] 用户使用流程图（Mermaid + ASCII 线框 + ≤2 点击表 + 爽感机制 + 异常兜底）
- [x] 软件数据流图（Mermaid 时序 + 状态机 + 10 道完整性保险 + 积分账本 + 隐私数据流）
- [x] 核心代码示例（采集/矫正/增强/展平/手写擦除/OCR/文本层PDF/Foundation Models/GLM/BYO/StoreKit/Worker/DOCX/Spotlight）
- [x] 编写规则（R1–R12）
- [x] AI 组合策略与价格策略（含 a/b/c/d 映射、积分表、单位经济学、合规、反暗黑）
- [x] UI 规范（Token / 线框 / 截图顺序 / 可访问性）
- [x] 增长 ASO / 风险 / 施工清单
- [x] 末尾已写明 GLM-5.3-Flash 配置说明：前端已有 Key 与配置方法，BYO Api 按「iOS 生成 skill」标准配置，内置积分通道按 GLM-Cloudflare 规范注入 Worker Secret

---

*文档版本 v1.0 ｜ 生成日期 2026-12-25 ｜ 所有竞品价格、评分、星标、API 行为均于当日实时核查；上架前请再次核对价格与商标状态。*


