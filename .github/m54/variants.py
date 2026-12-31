import copy, json, os, shutil, sys
src, out = sys.argv[1:]
base = json.load(open(src + "/icon.json"))
# a: Astra's file as it came. b: the same with each list turned round, since Apple's first is the front one.
GLASS, PUPILS, SHELL, FIXED = range(4)
def turn(d):
    d["groups"].reverse()
    for g in d["groups"]: g["layers"].reverse()
def spec(*off):
    def f(d):
        turn(d)
        for g in off: d["groups"][g]["specular"] = False
    return f
def scale(s, *off):
    def f(d):
        spec(*off)(d)
        for g in d["groups"]: g["position"] = {"scale": s, "translation-in-points": [0, 0]}
    return f
def flat(d):
    turn(d)
    for g in d["groups"]:
        g["specular"] = False
        for l in g["layers"]: l["glass"] = False
V = {"a-came": lambda d: None, "b-turned": turn, "c-shell-off": spec(SHELL), "d-pupils-off": spec(PUPILS), "e-glass-off": spec(GLASS),
     "f-shell-only": spec(PUPILS, GLASS), "g-glass-only": spec(PUPILS, SHELL), "h-scaled": scale(1.06), "i-scaled-shell-off": scale(1.06, SHELL), "j-scaled-pupils-off": scale(1.06, PUPILS), "z-flat": flat}
if __name__ == "__main__":
    for n, f in V.items():
        d = copy.deepcopy(base); f(d)
        shutil.copytree(src, f"{out}/{n}.icon"); json.dump(d, open(f"{out}/{n}.icon/icon.json", "w"), indent=2)
