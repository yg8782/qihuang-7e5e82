#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""把古籍原始数据（含校注标记）清洗成 app 用的 JSON。"""
import json, re, sys, os

SRC = "/tmp"
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "Resources")


def strip_marks(s: str) -> str:
    out, i, n = [], 0, len(s)
    while i < n:
        if s[i] == '$' and i + 2 < n and s[i + 1].isalpha() and s[i + 2] == '{':
            tag = s[i + 1]
            depth, j = 0, i + 2
            while j < n:
                if s[j] == '{':
                    depth += 1
                elif s[j] == '}':
                    depth -= 1
                    if depth == 0:
                        break
                j += 1
            inner = s[i + 3:j]
            if tag != 'a':          # $a 是校勘注，整段丢掉
                out.append(strip_marks(inner))
            i = j + 1
        else:
            out.append(s[i])
            i += 1
    return ''.join(out)


def tidy(t: str) -> str:
    t = strip_marks(t)
    t = t.replace('\r', '').replace('\u3000', '').strip()
    t = re.sub(r'\s+', '', t)
    # 古本用「。」断读，读起来像电报。句中句号换成逗号，句末保留。
    body = t.rstrip('。！？')
    body = body.replace('。', '，')
    t = body + ('。' if t.endswith('。') else '')
    t = t.replace('，。', '。').replace('，，', '，')
    return t


def norm_name(s: str) -> str:
    return re.sub(r'[（(].*?[)）]', '', s).strip()


def main():
    os.makedirs(OUT, exist_ok=True)

    # ---------- 伤寒论 398 条 ----------
    d = json.load(open(f"{SRC}/shangHan_data.json"))
    keep = {8, 9, 10, 11, 12, 13, 14, 15, 16, 17}
    zs = []
    for sec in d:
        if sec['section'] not in keep:
            continue
        chap = strip_marks(sec['header']).replace('\r', '').strip()
        chap = re.sub(r'^辨|脉证并治.*$', '', chap).strip() or chap
        for it in sec['data']:
            no = it['ID']
            if not isinstance(no, int) or no > 1000:
                continue
            txt = tidy(it['text'])
            txt = re.sub(r'^\d+、', '', txt)
            if txt:
                zs.append({"no": no, "chap": chap, "text": txt})
    zs.sort(key=lambda x: x['no'])
    assert len(zs) == 398, f"伤寒条数不对: {len(zs)}"
    # 章名统一
    names = {}
    for r in zs:
        c = r['chap']
        if '太阳病脉证并治（上' in c:
            names[c] = '辨太阳病脉证并治·上'
        elif '太阳病脉证并治（中' in c:
            names[c] = '辨太阳病脉证并治·中'
        elif '太阳病脉证并治（下' in c:
            names[c] = '辨太阳病脉证并治·下'
    for r in zs:
        r['chap'] = names.get(r['chap'], r['chap'])
        r['chap'] = re.sub(r'第[一二三四五六七八九十]+$', '', r['chap']).strip()
    json.dump(zs, open(f"{OUT}/shanghan.json", "w"), ensure_ascii=False, separators=(',', ':'))
    print("伤寒论", len(zs), "条 · 章节:", sorted({r['chap'] for r in zs}))

    # ---------- 金匮要略 ----------
    d = json.load(open(f"{SRC}/jinKui_data.json"))
    jg = []
    for sec in d:
        head = strip_marks(sec.get('header') or '').replace('\r', '').strip()
        m = re.match(r'金匮要略\s*(\d+)\s*(.*)', head)
        if not m:
            continue
        idx, title = int(m.group(1)), m.group(2).strip()
        for k, it in enumerate(sec['data'], 1):
            txt = tidy(it['text'])
            txt = re.sub(r'^\d+、', '', txt)
            if txt:
                jg.append({"no": f"{idx}-{k}", "chap": f"第{idx}篇 {title}", "text": txt})
    json.dump(jg, open(f"{OUT}/jingui.json", "w"), ensure_ascii=False, separators=(',', ':'))
    print("金匮要略", len(jg), "条 ·", len({r['chap'] for r in jg}), "篇")

    # ---------- 方剂 ----------
    fangs, seen = [], set()
    for fn, src in (("shangHan_fang.json", "伤寒论"), ("jinKui_fang.json", "金匮要略")):
        try:
            arr = json.load(open(f"{SRC}/{fn}"))
        except Exception as e:
            print("跳过", fn, e)
            continue
        for f in arr:
            name = norm_name(strip_marks(f.get('name') or ''))
            if not name or name in seen:
                continue
            seen.add(name)
            parts = []
            for y in f.get('standardYaoList') or []:
                nm = strip_marks(y.get('showName') or '')
                amt = strip_marks(y.get('amount') or '')
                ex = strip_marks(y.get('extraProcess') or '')
                s = nm + amt + ('（' + ex + '）' if ex else '')
                if s.strip():
                    parts.append(s)
            txt = tidy(f.get('text') or '')
            # 用法：去掉方名开头和药味行
            usage = re.sub(r'^\d+、', '', txt)
            m2 = re.search(r'上[一二三四五六七八九十两]+味', usage)
            if m2:
                usage = usage[m2.start():]
            fangs.append({"name": name, "src": src, "comp": "、".join(parts), "usage": usage[:900]})
    json.dump(fangs, open(f"{OUT}/fang.json", "w"), ensure_ascii=False, separators=(',', ':'))
    print("方剂", len(fangs))

    # ---------- 药 ----------
    yao = json.load(open(f"{SRC}/yao.json"))
    ys = []
    for y in yao:
        nm = norm_name(strip_marks(y.get('name') or ''))
        if not nm:
            continue
        txt = strip_marks(y.get('text') or '').replace('\r', '')
        txt = re.sub(r'\n{2,}', '\n', txt).strip()
        txt = re.sub(r'^\d+、', '', txt)
        ys.append({"name": nm, "text": txt})
    json.dump(ys, open(f"{OUT}/bencao.json", "w"), ensure_ascii=False, separators=(',', ':'))
    print("药", len(ys))


if __name__ == '__main__':
    main()
