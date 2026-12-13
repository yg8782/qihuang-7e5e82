#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Swift 源码静态自检（本机没有 iOS SDK，这是最低防线）。
1. tree-sitter 语法解析，报 ERROR / missing 节点
2. 检查 Sources 下每个 .swift 都写进了 project.yml（xcodegen 逐文件列，漏了就云端报错）
3. 检查 Resources 里的 json 都能解析
"""
import sys, os, json, glob
from tree_sitter import Language, Parser
import tree_sitter_swift

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
parser = Parser(Language(tree_sitter_swift.language()))


def errors_in(node, out):
    if node.type == "ERROR" or node.is_missing:
        out.append(node)
    for c in node.children:
        errors_in(c, out)


def check_syntax():
    files = sorted(glob.glob(os.path.join(ROOT, "Sources", "**", "*.swift"), recursive=True))
    bad = 0
    for f in files:
        src = open(f, "rb").read()
        tree = parser.parse(src)
        errs = []
        errors_in(tree.root_node, errs)
        if errs:
            bad += 1
            print("✗", os.path.relpath(f, ROOT))
            for e in errs[:6]:
                line = src[:e.start_byte].count(b"\n") + 1
                snippet = src[e.start_byte:min(e.end_byte, e.start_byte + 90)].decode("utf-8", "replace")
                print("    行 %d: %s | %s" % (line, e.type, snippet.replace("\n", " ")))
    print("语法检查: %d 个文件, %d 个有问题" % (len(files), bad))
    return bad == 0


def check_project_yml():
    proj = os.path.join(ROOT, "project.yml")
    listed = set()
    for line in open(proj, encoding="utf-8"):
        s = line.strip()
        if s.startswith("- path:") and s.endswith(".swift"):
            listed.add(os.path.normpath(s.split("path:", 1)[1].strip()))
    files = sorted(glob.glob(os.path.join(ROOT, "Sources", "**", "*.swift"), recursive=True))
    missing = []
    for f in files:
        rel = os.path.normpath(os.path.relpath(f, ROOT))
        if rel not in listed:
            missing.append(rel)
    if missing:
        print("✗ 没写进 project.yml:", missing)
        return False
    print("project.yml: %d 个 swift 全部登记" % len(files))
    return True


def check_json():
    files = sorted(glob.glob(os.path.join(ROOT, "Resources", "**", "*.json"), recursive=True))
    ok = True
    for f in files:
        try:
            d = json.load(open(f, encoding="utf-8"))
            n = len(d) if isinstance(d, list) else "-"
            print("  %-22s %8d B  条目 %s" % (os.path.basename(f), os.path.getsize(f), n))
        except Exception as e:
            ok = False
            print("✗ JSON 坏了:", f, e)
    return ok


if __name__ == "__main__":
    a = check_syntax()
    b = check_project_yml()
    print("---- 资源 ----")
    c = check_json()
    sys.exit(0 if (a and b and c) else 1)
