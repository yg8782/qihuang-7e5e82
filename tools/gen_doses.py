#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""把方剂组成拆成「药名 / 原量 / 折算克数 / 药性分类」，供界面画剂量图。

换算两套，界面可切：
  汉制（考证）：1斤=250g，1两=15.625g，1两=24铢，1铢=0.65g，1分=3.9g
  今制（教材习惯）：1两=3g，1斤=48g，1铢=0.125g，1分=0.75g
枚、个、升、合不硬折——枚按单枚估重表，升合只给容量。
"""
import json, os, re

HERE = os.path.dirname(os.path.abspath(__file__))
RES = os.path.join(HERE, '..', 'Resources')

CN = {'一': 1, '二': 2, '三': 3, '四': 4, '五': 5, '六': 6, '七': 7, '八': 8, '九': 9, '十': 10,
      '半': 0.5, '百': 100, '两': 2}

# 单枚 / 单个估重（克）。没列到的按枚计，不折克。
PIECE_G = {
    '大枣': 3.5, '杏仁': 0.4, '桃仁': 0.4, '栀子': 1.0, '枳实': 10.0, '附子': 15.0,
    '半夏': 1.5, '水蛭': 0.3, '虻虫': 0.1, '蛴螬': 1.0, '乌梅': 3.0, '瓜蒌实': 30.0,
    '栝楼实': 30.0, '石膏': 40.0, '鸡子黄': 15.0, '葱白': 10.0, '薤白': 3.0,
    '猪胆': 10.0, '蜘蛛': 0.2, '蜣螂': 0.3, '鼠妇': 0.1, '蜂窠': 1.0, '蟅虫': 0.3,
    '土鳖虫': 0.3, '干姜': 3.0, '生姜': 3.0, '大黄': 3.0,
}

# 单位 → (汉制克, 今制克)；None 表示按容量不给克
UNIT = {
    '斤': (250.0, 48.0),
    '两': (15.625, 3.0),
    '铢': (0.65, 0.125),
    '分': (3.9, 0.75),
    '升': (None, None),
    '合': (None, None),
    '斗': (None, None),
    '枚': (None, None),
    '个': (None, None),
    '片': (None, None),
    '尺': (None, None),
    '茎': (None, None),
    '把': (None, None),
    '方寸匕': (2.7, 2.7),
    '钱匕': (1.8, 1.8),
    '字': (None, None),
    '方寸匕': (2.7, 2.7),
    '钱': (1.8, 1.8),
    '半钱': (0.9, 0.9),
    '小豆大': (None, None),
    '大豆大': (None, None),
    '兔屎大': (None, None),
}

# 药性分类（粗分，够配色用）
CAT = {
    '解表': ['麻黄', '桂枝', '葛根', '生姜', '葱白', '香豉', '豆豉', '细辛', '防风', '羌活', '独活',
             '白芷', '荆芥', '薄荷', '柴胡', '升麻', '前胡', '浮萍', '藁本', '蔓荆子'],
    '清热': ['石膏', '知母', '黄芩', '黄连', '黄柏', '栀子', '连翘', '竹叶', '芦根', '天花粉',
             '栝楼根', '瓜蒌根', '犀角', '生地黄', '牡丹皮', '白头翁', '秦皮', '败酱', '射干',
             '苦参', '白薇', '龙胆', '大青叶', '猪苓', '泽泻', '滑石', '木通', '通草', '灯心'],
    '温里': ['干姜', '附子', '川乌', '乌头', '吴茱萸', '蜀椒', '花椒', '肉桂', '桂心', '丁香',
             '荜茇', '胡椒', '炮姜', '草乌'],
    '补益': ['甘草', '人参', '党参', '黄芪', '白术', '苍术', '当归', '芍药', '白芍', '赤芍',
             '熟地黄', '地黄', '麦门冬', '天冬', '玉竹', '黄精', '山药', '大枣', '饴糖',
             '阿胶', '酸枣仁', '远志', '茯神', '山茱萸', '枸杞子', '阿胶', '鸡子黄', '龙骨', '牡蛎'],
    '利水': ['茯苓', '猪苓', '泽泻', '白术', '防己', '黄芪', '葶苈子', '桑白皮', '大腹皮',
             '赤小豆', '椒目', '商陆', '甘遂', '芫花', '大戟', '车前子', '瞿麦', '萹蓄', '石韦'],
    '攻下': ['大黄', '芒硝', '麻子仁', '甘遂', '大戟', '芫花', '巴豆', '水蛭',
             '虻虫', '蛴螬', '蟅虫', '硝石', '皂荚'],
    '理气': ['橘皮', '陈皮', '枳壳', '枳实', '木香', '香附', '旋覆花', '代赭石', '紫苏', '半夏',
             '厚朴', '杏仁', '桔梗', '薤白', '栝楼', '瓜蒌', '竹茹', '贝母', '苏子'],
    '活血': ['桃仁', '红花', '川芎', '丹参', '赤芍', '牡丹皮', '当归', '牛膝', '蒲黄', '茜草',
             '泽兰', '乳香', '没药', '三棱', '莪术', '穿山甲', '鳖甲', '䗪虫'],
    '收涩': ['五味子', '牡蛎', '龙骨', '赤石脂', '禹余粮', '山茱萸', '芡实', '莲子', '乌梅',
             '诃子', '罂粟壳', '白术', '小麦'],
    '安神': ['酸枣仁', '茯苓', '远志', '龙骨', '牡蛎', '朱砂', '柏子仁', '小麦', '大枣', '甘草'],
    '祛湿': ['薏苡仁', '木瓜', '秦艽', '威灵仙', '海桐皮', '萆薢', '独活', '防己', '苍术'],
}


def cn2num(s):
    s = s.strip()
    if not s:
        return None
    if re.fullmatch(r'\d+(\.\d+)?', s):
        return float(s)
    # 三、十二、二十、半、十二枚之类
    total, section, last = 0, 0, 0
    for ch in s:
        if ch == '半':
            return total + section + (last if last else 1) / 2 if total or section else 0.5
        if ch == '十':
            section = (last if last else 1) * 10
            last = 0
        elif ch == '百':
            total += (last if last else 1) * 100
            last = 0
        elif ch in CN:
            last = CN[ch]
        else:
            return None
    return float(total + section + last)


DOSEM = re.compile(
    r'([\u4e00-\u9fa5]{1,8}?)\s*(\d+(?:\.\d+)?|[一二三四五六七八九十百半]+)\s*'
    r'(方寸匕|钱匕|两|斤|铢|分|升|合|斗|枚|个|片|尺|茎|把|字)(?:\s*(\d+(?:\.\d+)?|[一二三四五六七八九十百半]+)\s*(铢|分))?'
)


def clean_herb(n):
    n = n.strip()
    for p in ('生', '炙', '炒', '炮', '煨', '煅', '姜制', '酒制', '醋制'):
        if n.startswith(p) and len(n) > 2:
            n = n[len(p):]
    return n


def cat_of(herb):
    h = clean_herb(herb)
    for c, names in CAT.items():
        if h in names:
            return c
    for c, names in CAT.items():
        for n in names:
            if len(n) >= 2 and (n in h or h in n) and abs(len(n) - len(h)) <= 1:
                return c
    return '其它'


FRACM = re.compile(
    r'^([\u4e00-\u9fa5]{1,6}?)(\d+)\s*/\s*(\d+)\s*'
    r'(方寸匕|钱匕|半钱|钱|兔屎大|小豆大|大豆大|两|斤|枚|个|升|合)(.*)$'
)


def parse_comp(comp):
    out = []
    parts = re.split(r'[、，,；;]', comp)
    for p in parts:
        p = p.strip()
        if len(p) < 2:
            continue
        # 去掉所有括号内容（里面有大量「去黄芩」「加至四两」这类加减法说明）
        t = re.sub(r'[（(][^）)]*[）)]?', '', p)
        t = re.sub(r'[）)]', '', t).strip()
        if len(t) < 2:
            continue

        # 分数计量：1/3 方寸匕、1/5 兔屎大
        fm = FRACM.match(t)
        if fm:
            herb = fm.group(1).strip()
            a, b = float(fm.group(2)), float(fm.group(3)) or 1.0
            unit = fm.group(4)
            v = a / b if b else 0.0
            u = UNIT.get(unit, (None, None))
            han = jin = None
            if u[0] is not None:
                han = round(v * u[0], 2)
                jin = round(v * u[1], 2)
            out.append({'h': herb, 'raw': (fm.group(2) + '/' + fm.group(3) + unit),
                        'v': v, 'u': unit, 'han': han, 'jin': jin, 'note': '',
                        'cat': cat_of(herb)})
            continue

        # 有「/」说明的（加减法），取最后一段
        if '/' in t:
            t = t.split('/')[-1]
        ms = list(DOSEM.finditer(t))
        if not ms:
            continue
        m = ms[-1]          # 取最后一段：加减法写在前面，正量在后面
        herb = m.group(1) or ''
        # 药名剥掉「去 / 加 / 减 / 若 / 并」这类前缀
        for pfx in ('去', '加', '减', '若', '并', '内'):
            i = herb.rfind(pfx)
            if i >= 0 and len(herb) > i + 1:
                herb = herb[i + 1:]
        herb = herb.strip()
        if not herb or len(herb) > 6:
            continue

        num, unit = m.group(2), m.group(3) or ''
        v = cn2num(num)
        if v is None:
            continue
        extra = 0.0
        if m.group(4) and m.group(5):
            e2 = cn2num(m.group(4))
            if e2:
                extra = e2 * (UNIT.get(m.group(5), (0, 0))[0] or 0)

        han = jin = None
        if unit in ('枚', '个', '片', '茎', '把', '尺'):
            g = PIECE_G.get(clean_herb(herb))
            if g:
                han = jin = round(v * g, 1)
        elif unit in UNIT:
            u = UNIT[unit]
            if u[0] is not None:
                han = round(v * u[0] + extra, 1)
                jin = round(v * u[1] + extra / 5.0, 1)
        if extra and han:
            pass

        note = ''
        n2 = re.findall(r'[（(]([^）)]*)[）)]', p)
        if n2:
            note = n2[-1]

        out.append({
            'h': herb,
            'raw': (num + unit) + (('又' + m.group(4) + m.group(5)) if (m.group(4) and m.group(5)) else ''),
            'v': v,
            'u': unit,
            'han': han,
            'jin': jin,
            'note': note[:16],
            'cat': cat_of(herb),
        })
    return out


def main():
    fangs = json.load(open(os.path.join(RES, 'fang.json'), encoding='utf-8'))
    herbs = json.load(open(os.path.join(RES, 'herbs.json'), encoding='utf-8'))
    eff = {}
    for c in herbs:
        for it in c['items']:
            eff[it['n']] = c['cat']

    out = []
    bad = 0
    for f in fangs:
        items = parse_comp(f['comp'])
        if not items:
            bad += 1
        # 补功效
        for it in items:
            it['eff'] = eff.get(clean_herb(it['h']), '')
        out.append({
            'n': f['name'], 'src': f['src'], 'comp': f['comp'],
            'usage': f['usage'], 'items': items,
        })

    with open(os.path.join(RES, 'fang_dose.json'), 'w', encoding='utf-8') as fp:
        json.dump(out, fp, ensure_ascii=False, separators=(',', ':'))

    tot = sum(len(x['items']) for x in out)
    ok = sum(1 for x in out if x['items'])
    print(f"方剂 {len(out)} 首 · 解析出组成 {ok} 首 · 药味 {tot} 条 · 没解析出 {bad} 首")
    for x in out[:3]:
        print(' ', x['n'], [(i['h'], i['raw'], i['han'], i['cat']) for i in x['items']])


if __name__ == '__main__':
    main()
