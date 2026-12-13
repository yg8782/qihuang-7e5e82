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
