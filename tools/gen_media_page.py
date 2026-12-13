#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""扫本地视频目录，生成一个能直接下载的离线包页面（暗黑金，手机/平板友好）。

用法：python3 tools/gen_media_page.py <视频根目录> <输出 html> [站点根路径]
目录结构约定：<根>/<系列名>/NN.mp4
"""
import json, os, subprocess, sys, html

SERIES_META = {
    "zhenjiu": ("倪海厦 · 人纪 · 针灸大成", "人纪五部之一。720P，H.264，带原声。"),
    "neijing": ("倪海厦 · 人纪 · 黄帝内经", "人纪五部之二。720P。"),
    "shanghan": ("倪海厦 · 人纪 · 伤寒论", "人纪五部之三。720P。"),
    "jingui": ("倪海厦 · 人纪 · 金匮要略", "人纪五部之四。720P。"),
    "bencao": ("倪海厦 · 人纪 · 神农本草经", "人纪五部之五。720P。"),
    "tianji": ("倪海厦 · 天纪", "术数部分，非医学。720P。"),
    "huxishu-shanghan": ("胡希恕 · 伤寒论讲座", "经方大家，音频字幕版录像。"),
    "huxishu-jingui": ("胡希恕 · 金匮要略讲座", "经方大家。"),
}


def dur(path):
    try:
        out = subprocess.run(
            ["ffprobe", "-v", "error", "-show_entries", "format=duration",
             "-of", "default=nw=1:nk=1", path],
            capture_output=True, text=True, timeout=20).stdout.strip()
        return float(out)
    except Exception:
        return 0.0


def human(n):
    for u in ["B", "KB", "MB", "GB"]:
        if n < 1024:
            return f"{n:.0f} {u}"
        n /= 1024
    return f"{n:.1f} TB"


def main():
    root = sys.argv[1]
    out_path = sys.argv[2]
    base = sys.argv[3] if len(sys.argv) > 3 else ""

    groups = []
    for d in sorted(os.listdir(root)):
        p = os.path.join(root, d)
        if not os.path.isdir(p):
            continue
        files = sorted([f for f in os.listdir(p) if f.lower().endswith((".mp4", ".mkv", ".m4v"))])
        if not files:
            continue
        items = []
        for f in files:
            fp = os.path.join(p, f)
            sz = os.path.getsize(fp)
            items.append({
                "name": f,
                "no": os.path.splitext(f)[0],
                "size": human(sz),
                "dur": int(dur(fp) // 60),
                "url": f"{base}/{d}/{f}",
            })
        title, desc = SERIES_META.get(d, (d, ""))
        groups.append({"dir": d, "title": title, "desc": desc, "items": items})

    total = sum(len(g["items"]) for g in groups)
    data = json.dumps(groups, ensure_ascii=False)

    page = """<!DOCTYPE html>
<html lang="zh-CN"><head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
<title>岐黄 · 离线视频</title>
<style>
  :root{--bg:#0B0B0D;--card:#18181C;--card2:#212127;--gold:#CDA55A;--text:#EDE8DB;--sub:#99958A;--dim:#66635C;--line:rgba(255,255,255,.07)}
  *{box-sizing:border-box;-webkit-tap-highlight-color:transparent}
  body{margin:0;background:var(--bg);color:var(--text);font:15px/1.6 -apple-system,"PingFang SC","Noto Sans CJK SC",sans-serif;padding:20px 16px 60px}
  h1{font-size:24px;margin:0 0 6px}
  .lead{color:var(--sub);font-size:13px;margin:0 0 18px}
  .how{background:var(--card);border:1px solid var(--line);border-radius:14px;padding:14px;margin-bottom:22px}
  .how b{color:var(--gold)}
  .how ol{margin:8px 0 0;padding-left:20px;color:var(--sub);font-size:13px}
  .how li{margin:4px 0}
  .g{margin-bottom:26px}
  .gh{display:flex;align-items:baseline;gap:10px;margin-bottom:4px}
  .gh h2{font-size:17px;margin:0}
  .gh span{color:var(--dim);font-size:12px}
  .gd{color:var(--sub);font-size:12px;margin:0 0 12px}
  .row{display:flex;align-items:center;gap:12px;background:var(--card);border-radius:12px;padding:12px 14px;margin-bottom:8px}
  .no{color:var(--gold);font-weight:600;min-width:34px;font-variant-numeric:tabular-nums}
  .meta{flex:1;min-width:0}
  .meta .n{font-size:14px;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
  .meta .s{color:var(--dim);font-size:11px}
  a.dl{flex:0 0 auto;color:var(--bg);background:var(--gold);text-decoration:none;font-size:13px;font-weight:600;padding:8px 14px;border-radius:20px}
  .all{display:inline-block;margin-top:6px;background:var(--card2);color:var(--gold);border:1px solid rgba(205,165,90,.4);border-radius:20px;padding:7px 16px;font-size:13px;cursor:pointer}
  .tip{color:var(--dim);font-size:11px;margin-top:14px;line-height:1.7}
</style></head><body>
<h1>岐黄 · 离线视频</h1>
<p class="lead">共 <b id="tn">0</b> 个文件。下到 iPad 后导进岐黄，没网也能看。</p>

<div class="how">
  <b>三步导进客户端</b>
  <ol>
    <li>iPad 上用 Safari 打开本页，点「下载」，存到「文件 → 下载」</li>
    <li>打开岐黄 → 我的 → 离线视频 → 导入文件夹，选刚下好的文件夹</li>
    <li>导完文件就在 App 里，飞行模式下照样播</li>
  </ol>
</div>

<div id="list"></div>
<div class="tip">视频只用于你自己学习，别外传。整集 720P，一集约 300–500MB。</div>

<script>
const G = __DATA__;
const list = document.getElementById('list');
let total = 0;
G.forEach(g => {
  total += g.items.length;
  const sec = document.createElement('div');
  sec.className = 'g';
  let rows = g.items.map(it => `
    <div class="row">
      <div class="no">${it.no}</div>
      <div class="meta"><div class="n">${it.no}</div><div class="s">${it.size} · ${it.dur} 分钟</div></div>
      <a class="dl" href="${it.url}" download>下载</a>
    </div>`).join('');
  sec.innerHTML = `
    <div class="gh"><h2>${g.title}</h2><span>${g.items.length} 集</span></div>
    <p class="gd">${g.desc}</p>
    ${rows}
    <div class="all" onclick="allOf('${g.dir}')">全部下载（${g.items.length} 集）</div>`;
  list.appendChild(sec);
});
document.getElementById('tn').textContent = total;

function allOf(dir){
  const g = G.find(x => x.dir === dir);
  if(!g) return;
  if(!confirm('会依次打开 ' + g.items.length + ' 个下载，Safari 可能会问是否允许。继续？')) return;
  let i = 0;
  const step = () => {
    if(i >= g.items.length) return;
    const a = document.createElement('a');
    a.href = g.items[i].url; a.download = g.items[i].name;
    document.body.appendChild(a); a.click(); a.remove();
    i++;
    setTimeout(step, 1200);
  };
  step();
}
</script>
</body></html>"""

    page = page.replace("__DATA__", data)
    with open(out_path, "w", encoding="utf-8") as f:
        f.write(page)
    print(f"生成 {out_path} · {len(groups)} 个系列 · {total} 个文件")


if __name__ == "__main__":
    main()
