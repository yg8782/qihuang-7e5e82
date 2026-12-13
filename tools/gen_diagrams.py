#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""把伤寒论 / 金匮要略条文解析成图解数据。

每条产出：六经归属（八纲二维定位）、症状词、方剂、治法、标记。
不改变原文，只做标注，供界面上画图。
"""
import json, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
RES = os.path.join(HERE, '..', 'Resources')

# ---------- 症状词表（长词优先匹配） ----------
SIGNS = [
    "头项强痛", "骨节疼痛", "身疼痛", "四肢烦疼", "筋惕肉瞤", "循衣摸床",
    "往来寒热", "手足厥冷", "手足温", "少腹急结", "少腹满", "心下悸", "心下痞",
    "心下满", "胸胁苦满", "胸满", "胁痛", "胁满", "腹满", "腹痛", "腹胀",
    "大便硬", "大便溏", "便脓血", "小便不利", "小便数", "小便白", "但欲寐",
    "但欲眠睡", "目眩", "目赤", "鼻鸣", "咽干", "咽痛", "声哑", "干呕",
    "呕吐", "呕逆", "下利", "泄泻", "便秘", "谵语", "郑声", "潮热",
    "烦躁", "躁烦", "发狂", "直视", "振寒", "蜷卧", "面色赤", "面垢",
    "身黄", "发黄", "黄疸", "衄血", "吐血", "便血", "水肿", "自汗",
    "盗汗", "汗出", "无汗", "恶寒", "恶风", "发热", "头痛", "身重",
    "身疼", "腰痛", "项背强", "口渴", "口苦", "口渴喜饮", "不寐", "嗜卧",
    "咳", "喘", "短气", "厥", "痉", "脉浮", "脉沉", "脉迟", "脉数",
    "脉缓", "脉紧", "脉细", "脉微", "脉滑", "脉促", "脉结代", "脉洪大",
    "脉弦", "脉弱", "脉实", "脉虚", "心烦", "心悸", "发热恶寒",
]
SIGNS.sort(key=len, reverse=True)

# ---------- 标签 ----------
MARKS = {
    "提纲": ["之为病"],
    "主之": ["主之"],
    "宜": ["宜"],
    "可与": ["可与"],
    "禁忌": ["不可", "禁", "勿"],
    "死证": ["死", "不治"],
    "误治": ["坏病", "反", "误"],
}

# ---------- 六经：章名 → (六经, 病位, 病性) ----------
LIUJING = {
    "太阳病": ("太阳", "表", "阳"),
    "阳明病": ("阳明", "里", "阳"),
    "少阳病": ("少阳", "半表半里", "阳"),
    "太阴病": ("太阴", "里", "阴"),
    "少阴病": ("少阴", "表", "阴"),
    "厥阴病": ("厥阴", "半表半里", "阴"),
    "霍乱病": ("霍乱", "里", "阴"),
    "阴阳易差后劳复病": ("差后", "里", "阴"),
    "辨霍乱病脉证并治": ("霍乱", "里", "阴"),
    "辨阴阳易差后劳复病脉证并治": ("差后", "里", "阴"),
}

# ---------- 常用方：治法 ----------
TREAT = {
    "桂枝汤": "解肌发表，调和营卫",
    "麻黄汤": "发汗解表，宣肺平喘",
    "葛根汤": "发汗解表，升津舒筋",
    "大青龙汤": "发汗解表，清热除烦",
    "小青龙汤": "解表散寒，温肺化饮",
    "桂枝加葛根汤": "解肌祛风，升津舒经",
    "桂枝加厚朴杏子汤": "解肌发表，降气平喘",
    "桂枝加附子汤": "扶阳固表",
    "桂枝去芍药汤": "解肌祛风，宣阳",
    "桂枝新加汤": "益气和营，调和营卫",
    "五苓散": "化气行水，兼以解表",
    "茯苓甘草汤": "温中化饮",
    "桃核承气汤": "泻热逐瘀",
    "抵当汤": "破血逐瘀",
    "栀子豉汤": "清宣郁热",
    "白虎加人参汤": "清热益气生津",
    "白虎汤": "清热生津",
    "小柴胡汤": "和解少阳",
    "大柴胡汤": "和解少阳，通下里实",
    "柴胡桂枝汤": "和解少阳，兼以解表",
    "柴胡加龙骨牡蛎汤": "和解少阳，重镇安神",
    "四逆散": "疏肝理气，透邪解郁",
    "半夏泻心汤": "寒热平调，消痞散结",
    "生姜泻心汤": "和胃消痞，散水止利",
    "甘草泻心汤": "补中和胃，消痞止利",
    "黄连汤": "清上温下，和胃降逆",
    "旋覆代赭汤": "降逆化痰，益气和胃",
    "白虎加桂枝汤": "清热通络",
    "大承气汤": "峻下热结",
    "小承气汤": "轻下热结",
    "调胃承气汤": "缓下热结",
    "麻子仁丸": "润肠泄热，行气通便",
    "蜜煎导": "润肠通便",
    "茵陈蒿汤": "清热利湿退黄",
    "栀子柏皮汤": "清利湿热",
    "麻黄连轺赤小豆汤": "解表散邪，清热除湿",
    "猪苓汤": "滋阴清热利水",
    "吴茱萸汤": "温中补虚，降逆止呕",
    "四逆汤": "回阳救逆",
    "通脉四逆汤": "破阴回阳，通达内外",
    "四逆加人参汤": "回阳救逆，益气生津",
    "白通汤": "破阴回阳，宣通上下",
    "真武汤": "温阳利水",
    "附子汤": "温经助阳，祛寒化湿",
    "桃花汤": "温中涩肠止利",
    "黄连阿胶汤": "滋阴降火，除烦安神",
    "猪肤汤": "滋阴润燥，清虚热",
    "桔梗汤": "宣肺利咽",
    "苦酒汤": "清热涤痰，敛疮消肿",
    "乌梅丸": "温脏安蛔",
    "当归四逆汤": "温经散寒，养血通脉",
    "麻黄升麻汤": "发越郁阳，清上温下",
    "干姜芩连人参汤": "温中散寒，清热止利",
    "白头翁汤": "清热解毒，凉血止利",
    "理中丸": "温中祛寒，补气健脾",
    "桂枝人参汤": "温中解表",
    "厚朴生姜半夏甘草人参汤": "温运脾阳，宽中除满",
    "小建中汤": "温中补虚，和里缓急",
    "大建中汤": "温中补虚，降逆止痛",
    "甘草干姜汤": "温中复阳",
    "芍药甘草汤": "酸甘化阴，缓急止痛",
    "茯苓四逆汤": "回阳益阴",
    "桂枝甘草汤": "补益心阳",
    "苓桂术甘汤": "温阳化饮，健脾利水",
    "苓桂甘枣汤": "温通心阳，化气行水",
    "炙甘草汤": "滋阴养血，益气温阳，复脉定悸",
    "大陷胸汤": "泻热逐水",
    "小陷胸汤": "清热化痰，宽胸散结",
    "三物白散": "温寒逐水，涤痰破结",
    "文蛤散": "清热利湿",
    "瓜蒂散": "涌吐痰实",
    "桂枝芍药知母汤": "通阳行痹，祛风除湿",
    "乌头汤": "温经散寒，除湿止痛",
    "黄芪桂枝五物汤": "益气温经，和血通痹",
    "桂枝加龙骨牡蛎汤": "调和阴阳，潜镇固摄",
    "酸枣仁汤": "养血安神，清热除烦",
    "薯蓣丸": "补虚祛邪",
    "大黄䗪虫丸": "破血逐瘀，缓中补虚",
    "葶苈大枣泻肺汤": "泻肺行水，下气平喘",
    "麦门冬汤": "滋养肺胃，降逆下气",
    "栝蒌薤白白酒汤": "通阳散结，豁痰下气",
    "栝蒌薤白半夏汤": "通阳散结，祛痰宽胸",
    "苓甘五味姜辛汤": "温肺化饮",
    "厚朴七物汤": "行气通便，解表",
    "大建中汤2": "",
    "大黄附子汤": "温里散寒，通便止痛",
    "麻子仁丸2": "",
    "当归生姜羊肉汤": "温中补血，祛寒止痛",
    "枳术汤": "行气散结，健脾化饮",
    "越婢加术汤": "发越水气，兼清郁热",
    "防己黄芪汤": "益气祛风，健脾利水",
    "越婢汤": "发越水气，兼清郁热",
    "肾气丸": "温补肾阳",
    "栝蒌瞿麦丸": "温阳利水，润燥生津",
    "蒲灰散": "化瘀利窍泄热",
    "茵陈五苓散": "利湿退黄",
    "滑石白鱼散": "清热利湿，化瘀止血",
    "百合地黄汤": "润养心肺，凉血清热",
    "甘草泻心汤2": "",
    "升麻鳖甲汤": "清热解毒，活血散瘀",
    "鳖甲煎丸": "行气化瘀，软坚消癥",
    "白虎加人参汤2": "",
    "射干麻黄汤": "宣肺祛痰，下气止咳",
    "皂荚丸": "宣壅导滞，利窍涤痰",
    "泽漆汤": "逐水通阳，止咳平喘",
    "越婢加半夏汤": "宣肺泄热，降逆平喘",
    "小青龙加石膏汤": "解表化饮，清热除烦",
    "奔豚汤": "养血平肝，和胃降逆",
    "桂枝加桂汤": "温通心阳，平冲降逆",
    "茯苓桂枝甘草大枣汤": "温通心阳，化气行水",
    "枳实薤白桂枝汤": "通阳散结，祛痰下气",
    "桂枝生姜枳实汤": "通阳散结，降逆消痞",
    "橘枳姜汤": "温胃理气，宣痹散结",
    "薏苡附子散": "温阳通痹，祛湿止痛",
    "乌头赤石脂丸": "温阳散寒，峻逐阴邪",
    "附子粳米汤": "温中散寒，化饮降逆",
    "大建中汤3": "",
    "大黄中汤": "",
    "赤丸": "散寒止痛，化饮降逆",
    "厚朴三物汤": "行气除满，通便",
    "大承气汤2": "",
    "当归芍药散": "养血调肝，健脾利湿",
    "枳实芍药散": "行气和血，缓急止痛",
    "下瘀血汤": "破血下瘀",
    "竹叶汤": "温阳益气，疏风解表",
    "竹皮大丸": "清热降逆，安中益气",
    "白头翁加甘草阿胶汤": "清热止利，养血滋阴",
    "半夏厚朴汤": "行气散结，降逆化痰",
    "甘麦大枣汤": "养心安神，和中缓急",
    "温经汤": "温经散寒，养血祛瘀",
    "土瓜根散": "活血化瘀，通阳散结",
    "大黄甘遂汤": "破血逐水",
    "矾石丸": "清热燥湿，止带",
    "红蓝花酒": "活血化瘀，行气止痛",
    "肾气丸2": "",
    "蛇床子散": "温肾燥湿，杀虫止痒",
    "膏发煎": "润燥通便",
    "小儿疳虫蚀齿方": "",
}


def load(name):
    with open(os.path.join(RES, name), encoding='utf-8') as f:
        return json.load(f)


def find_fang(text, fang_names):
    """在条文里找方名，取最长匹配；返回 (方名, 是否主之)"""
    best = None
    for n in fang_names:
        if len(n) < 2:
            continue
        if n in text:
            if best is None or len(n) > len(best):
                best = n
    if best is None:
        return None, False
    # 「XX汤主之」算主之
    idx = text.find(best)
    tail = text[idx + len(best): idx + len(best) + 6]
    return best, tail.startswith("主之")


def find_signs(text):
    hits, used = [], []
    for w in SIGNS:
        i = text.find(w)
        while i >= 0:
            if not any(i < u[1] and i + len(w) > u[0] for u in used):
                hits.append((i, w))
                used.append((i, i + len(w)))
                break
            i = text.find(w, i + 1)
    hits.sort()
    out = []
    for _, w in hits:
        # 「脉浮」这类合在一起，别把「脉」和「浮」拆开重复
        if w in out:
            continue
        out.append(w)
    return out


def find_marks(text):
    m = []
    for k, ws in MARKS.items():
        if any(w in text for w in ws):
            m.append(k)
    return m


def jingui_wei(pian):
    """金匮按篇给一个病位粗判，仅作示意图用"""
    if any(k in pian for k in ("痉湿暍", "百合", "狐惑", "阴阳毒", "疟", "中风历节", "血痹", "虚劳")):
        return "外形"
    if any(k in pian for k in ("肺痿", "肺痈", "咳嗽", "上气", "奔豚", "胸痹", "心痛")):
        return "上焦"
    if any(k in pian for k in ("腹满", "寒疝", "宿食", "五脏风寒", "积聚", "惊悸", "吐衄", "下血", "瘀血")):
        return "中焦"
    if any(k in pian for k in ("痰饮", "消渴", "淋", "水气", "黄疸")):
        return "中下焦"
    if any(k in pian for k in ("呕吐", "哕", "下利", "妇人", "妊娠", "产后", "杂疗")):
        return "下焦"
    return "全书"


def main():
    fang = load('fang.json')
    fang_names = sorted({f['name'] for f in fang}, key=len, reverse=True)

    sh = load('shanghan.json')
    out_sh = []
    stat = {"sign": 0, "fang": 0}
    for it in sh:
        chap = it['chap']
        lj, wei, xing = LIUJING.get(chap, (chap, "—", "—"))
        signs = find_signs(it['text'])
        fname, zhuzhi = find_fang(it['text'], fang_names)
        if signs:
            stat["sign"] += 1
        if fname:
            stat["fang"] += 1
        out_sh.append({
            "no": str(it['no']), "chap": chap, "text": it['text'],
            "sx": lj, "wei": wei, "xing": xing,
            "signs": signs, "fang": fname or "",
            "treat": TREAT.get(fname, "") if fname else "",
            "zhuzhi": zhuzhi, "marks": find_marks(it['text']),
        })

    jg = load('jingui.json')
    out_jg = []
    for it in jg:
        pian = it['chap']
        signs = find_signs(it['text'])
        fname, zhuzhi = find_fang(it['text'], fang_names)
        out_jg.append({
            "no": str(it['no']), "chap": pian, "text": it['text'],
            "sx": "", "wei": jingui_wei(pian), "xing": "",
            "signs": signs, "fang": fname or "",
            "treat": TREAT.get(fname, "") if fname else "",
            "zhuzhi": zhuzhi, "marks": find_marks(it['text']),
        })

    # 六经总览
    overview = []
    order = ["太阳", "阳明", "少阳", "太阴", "少阴", "厥阴"]
    for sx in order:
        items = [x for x in out_sh if x['sx'] == sx]
        fangs = []
        for x in items:
            if x['fang'] and x['fang'] not in fangs:
                fangs.append(x['fang'])
        gang = [x for x in items if "提纲" in x['marks']]
        overview.append({
            "sx": sx,
            "wei": next((x['wei'] for x in items), ""),
            "xing": next((x['xing'] for x in items), ""),
            "count": len(items),
            "gang": [{"no": str(x['no']), "text": x['text']} for x in gang],
            "fangs": fangs[:12],
        })

    with open(os.path.join(RES, 'diagram_sh.json'), 'w', encoding='utf-8') as f:
        json.dump(out_sh, f, ensure_ascii=False, separators=(',', ':'))
    with open(os.path.join(RES, 'diagram_jg.json'), 'w', encoding='utf-8') as f:
        json.dump(out_jg, f, ensure_ascii=False, separators=(',', ':'))
    with open(os.path.join(RES, 'diagram_overview.json'), 'w', encoding='utf-8') as f:
        json.dump(overview, f, ensure_ascii=False, separators=(',', ':'))

    print(f"伤寒 {len(out_sh)} 条 · 有症状 {stat['sign']} · 有方 {stat['fang']}")
    print(f"金匮 {len(out_jg)} 条 · 有症状 {sum(1 for x in out_jg if x['signs'])} · 有方 {sum(1 for x in out_jg if x['fang'])}")
    for o in overview:
        print(f"  {o['sx']} {o['wei']}·{o['xing']} {o['count']} 条 · 方 {len(o['fangs'])}")


if __name__ == '__main__':
    main()
