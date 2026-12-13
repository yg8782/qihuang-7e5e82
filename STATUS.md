# 岐黄 · 中医学习台 · 进度档

## 当前版本
- **1.0.0 (1)** · 2026-12-13 · iOS 16.0+ · arm64 不签名 ipa · TrollStore 直装
- 产物：`output/岐黄_1.0.0.ipa`（894 KB）

## 工程
- 源码：工作区 `tcm/`（`Sources/` Swift、`Resources/` 内置 JSON、`tools/` 生成与自检脚本）
- 出包：推到临时公开仓 `yg8782/nvp-517362` 的 `qihuang/` 子目录，
  workflow `.github/workflows/qihuang.yml`（手动 dispatch）
- ⚠️ runner 必须 `macos-15`：`macos-14` 在这个账号上会被秒取消（run 3 秒 completed/cancelled、steps=0、无日志）
- ⚠️ workflow 必须 `defaults.run.working-directory: qihuang`：否则 xcodegen 读到仓库根目录夜匣的 project.yml


## 1.2.0 (3) · 条文图解 + 方剂剂量图 -- 2026-12-13

用户要求：「中医各科以图画形式展示，如伤寒论、金匮这种古籍，这样看起来方便理解」
→ 做成两类图，都是程序化绘制，不是外链图片。

### 一、条文图解（Sources/View/DiagramView.swift）
- 数据：`tools/gen_diagrams.py` 从 shanghan.json / jingui.json 逐条解析，产出
  `diagram_sh.json`(398) / `diagram_jg.json`(435) / `diagram_overview.json`(6 经)。
- 每条标注：六经归属（八纲二维：表/半表半里/里 × 阳/阴）、症状词、方名、治法、标记
  （提纲 / 主之 / 宜 / 禁忌 / 死证）。
- 症状词表 100 个（长词优先匹配），方名用 fang.json 的 275 首做最长匹配。
- 界面：`LiuJingGrid` 九宫格（太阳·少阳·阳明 / 少阴·厥阴·太阴）作定位图，
  条文详情用三段流程「症 → 证 → 治」；`FlowLayout` 自写（Layout 协议）做胶囊换行。
- 解析质量：伤寒 398 条中 318 条有症状词、219 条带方；金匮 435 条中 279 / 239。
  六经分布：太阳 178 · 阳明 84 · 少阳 10 · 太阴 8 · 少阴 45 · 厥阴 56。

### 二、方剂剂量图（Sources/View/FangDoseView.swift）
- 数据：`tools/gen_doses.py` 解析 fang.json 的 comp，产出 `fang_dose.json`。
  275 首里 264 首解析出组成，共 1238 条药味。
- 处理过的坑：原文里夹杂加减法（「黄芩腹中痛者/心下悸小便不利者去黄芩)三两」）
  → 先剥括号、再取「/」后最后一段、取剂量正则的最后一处匹配；
  分数计量（1/3 方寸匕、1/5 兔屎大）单独走 FRACM；「一两六铢」「半斤」累加。
- 折算两套可切：汉制（柯雪帆考证 1 两=15.625g、1 斤=250g、1 铢=0.65g、1 分=3.9g）、
  今制（教材习惯 1 两≈3g）。枚/个按单枚估重表（大枣 3.5g、杏仁 0.4g、附子 15g…），
  升/合是容量不硬折克。
- 界面：每味药一条横条，长度按克数占比，颜色按药性 11 类（解表/清热/温里/补益/利水/
  攻下/理气/活血/收涩/安神/祛湿）。点一味展开该药功效与原注。
- 入口：首页「条文图解」卡 → 图解页三个入口（伤寒 / 金匮 / 方剂剂量图）；
  条文详情的方名可点进剂量图。

### 三、视频（本轮并行）
- 倪海厦《人纪·针灸大成》全套 43 集，720P（1280x704，H.264+AAC）从 YouTube 下载中，
  已下 21 集 / 8.1G。
- 分发：`https://qhmedia.web.zaka.live/zhenjiu/NN.mp4`（部署机 /var/www/qhmedia 静态站）。
- 原因：一套 300+ 集 ≈ 90G，ipa 上限 480M，物理装不进包；改为「下载 → 导入视频库」，
  导入后文件在 App 沙盒内，离线可播，与内置等效。

- 版本：1.2.0 / 3
- 语法自检：18 个文件 · 0 问题

## 内容数据（全部内置离线）
| 文件 | 内容 | 条数 |
|---|---|---|
| shanghan.json | 伤寒论宋本（赵开美翻刻）398 条，8 章 | 398 |
| jingui.json | 金匮要略 22 篇 | 435 |
| fang.json | 方剂（伤寒+金匮），组成与煎服法 | 275 |
| bencao.json | 神农本草经/名医别录原文 | 172 |
| herbs.json | 现代中药学功效分类 | 26 类 / 220 味 |
| fangge.json | 方歌 | 42 |
| courses.json | 名家讲座课程目录（胡希恕 4 · 倪海厦 6 · 教材课 16） | 26 |
| plan.json | 五阶段学习路线 | 5 |
| quiz.json | 自编练习题（8 科） | 274 |

来源：`shangHan_data.json` / `jinKui_data.json` / `shangHan_fang.json` / `jinKui_fang.json` / `yao.json`
（github hh-in-zhuzhou/ShangHanLun，赵开美翻刻本整理），清洗脚本 `tools/prep_data.py`：
剥 `$a{}` 校勘注、`$f{}`/`$u{}`/`$w{}` 标记，句中句号转逗号。

## 界面
五页：首页（进度/入口/路线/推荐课）、讲座（分类+搜索+课程详情+章节跳 B站）、
背诵（六类目录 → 列表 → 卡片，可遮原文、标记已会）、刷题（选科目/题量/解析/错题本）、
我的（进度、本地文件、清空记录）。

主题：暗黑金 `Theme`（bg #0B0B0D、gold #CDA55A）。
图标 `tools/gen_icon.py` 程序化生成（Noto Serif CJK「岐黄」二字 + 金环）。

## 自检
- 本机：`tools/check.py`（tree-sitter 语法 + project.yml 登记 + JSON 完整性），0 问题
- 云端：iPhone 构建 → ipa；iPad Pro 11-inch (M4) 模拟器 install+launch+25s，
  读 `Documents/boot.log`，本轮结果全部符合：
  `shanghan=398 jingui=435 fang=275 herbcat=26 herb=220 fangge=42 courses=26 plan=5 quiz=274 bencao=172 shanghan_chap=8 jingui_chap=22 data_loaded=1 ui_ready=1`
- 截图 `output/qi-首页自检截图.png`：主色 #0B0B0E / #18181C，正常渲染

## 已知限制（下一版可做）
1. 本地视频用 AVPlayer，只吃 mp4/mov/m4v/mp3；mkv/avi/rmvb/flv 播不了（会明确提示）。
   要全格式 → 接 MPVKit 内核（夜匣同款），需改播放器层。
2. 课程是"目录 + 平台搜索入口"，**没有内置视频文件**（版权 + 体积）。要内置得用户自己提供文件。
3. 题库 274 题为按大纲自编，非历年真题。

## 下一版候选
- MPVKit 播放内核（mkv/avi 直接播 + 4K 硬解）
- 背诵的间隔重复（现在只有"已会"标记）
- 条文朗读（AVSpeechSynthesizer / 语音包）
- 题库继续扩充 + 按错题自动组卷
