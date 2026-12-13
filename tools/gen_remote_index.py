#!/usr/bin/env python3
"""扫各个视频站的真实文件，生成合并后的 index.json

视频分散在多个站（每个站 20G 上限），客户端拉多份片单合并。
用法：python3 tools/gen_remote_index.py [--push]
"""
import json, subprocess, sys, os, datetime, re

HOST = "root@104.238.222.79"
SSH = "ssh -o StrictHostKeyChecking=no"

# (id, 名称, 讲者, 远端目录, 站点根地址, 画质)
SERIES = [
    ("njh-zj", "倪海厦《人纪》针灸大成", "倪海厦",
     "/var/www/qhmedia/zhenjiu/", "https://qhmedia.web.zaka.live/zhenjiu/", "720P"),
    ("hxs-sh", "胡希恕《伤寒论》讲座", "胡希恕",
     "/var/www/magnet-vault/qhv/huxishu/shanghan/", "https://magnet-vault.web.zaka.live/qhv/huxishu/shanghan/", "720P"),
    ("hxs-jg", "胡希恕《金匮要略》讲座", "胡希恕",
     "/var/www/magnet-vault/qhv/huxishu/jingui/", "https://magnet-vault.web.zaka.live/qhv/huxishu/jingui/", "720P"),
]


def list_remote(path):
    try:
        out = subprocess.run(["rsync", "--list-only", "-e", SSH, HOST + ":" + path],
                             capture_output=True, text=True, timeout=90).stdout
    except Exception as e:
        print("list fail", path, e)
        return []
    names = []
    for line in out.splitlines():
        if "known_hosts" in line or not line.strip():
            continue
        name = line.split()[-1] if line.split() else ""
        if not name.lower().endswith(".mp4"):
            continue
        base = name[:-4]
        # 只要纯集号（01/02/…），中文重名旧文件不算
        if not re.fullmatch(r"\d{1,3}", base):
            continue
        names.append(base)
    return sorted(set(names), key=lambda x: int(x))


def main():
    series = []
    for sid, name, author, rdir, base, quality in SERIES:
        eps = list_remote(rdir)
        if not eps:
            print(f"skip {name}（站上没有文件）")
            continue
        series.append({
            "id": sid, "name": name, "author": author,
            "base": base, "ext": "mp4", "quality": quality,
            "episodes": [{"n": n, "t": None} for n in eps],
        })
        print(f"{name}: {len(eps)} 集 ({eps[0]}~{eps[-1]})")

    idx = {"updated": datetime.date.today().isoformat(), "series": series}
    txt = json.dumps(idx, ensure_ascii=False, indent=1)

    here = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    res = os.path.join(here, "Resources", "media_index.json")
    open(res, "w", encoding="utf-8").write(txt)
    open("/tmp/index.json", "w", encoding="utf-8").write(txt)
    print("写入", res, "系列", len(series), "总集数", sum(len(s["episodes"]) for s in series))

    if "--push" in sys.argv:
        for target in ["/var/www/magnet-vault/qhv/index.json",
                       "/var/www/qhmedia/index.json"]:
            r = subprocess.run(["rsync", "-a", "-e", SSH, "/tmp/index.json",
                                HOST + ":" + target], capture_output=True, text=True)
            ok = r.returncode == 0
            print(("PUSH_OK  " if ok else "PUSH_FAIL ") + target,
                  (r.stderr or "").strip().splitlines()[-1:] or "")


main()
