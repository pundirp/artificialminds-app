import copy, json, os, shutil, sys
src, out = sys.argv[1:]
base = json.load(open(src + "/icon.json"))
FIXED, SHELL, PUPILS, GLASS = range(4)
def spec(*off):
    def f(d):
        for g in off: d["groups"][g]["specular"] = False
    return f
def flat(d):
    for g in d["groups"]:
        g["specular"] = False
        for l in g["layers"]: l["glass"] = False
V = {"a": lambda d: None, "b-shell-off": spec(SHELL), "c-pupils-off": spec(PUPILS), "d-glass-off": spec(GLASS),
     "e-shell-only": spec(PUPILS, GLASS), "f-glass-only": spec(PUPILS, SHELL), "z-flat": flat}
for n, f in V.items():
    d = copy.deepcopy(base); f(d)
    shutil.copytree(src, f"{out}/{n}.icon"); json.dump(d, open(f"{out}/{n}.icon/icon.json", "w"), indent=2)
