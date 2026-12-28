"""Small helpers for the step files."""
ROOT={"do":"root","name":"root","shot":False,"settle":0.8}
def T(name,**k): return dict({"do":"tap","name":name},**k)
def B(label,name,**k): return dict({"do":"tap","name":name,"label":label,"type":"button"},**k)
def W(name,**k): return dict({"do":"walk","name":name},**k)
def tab(label,name=None,**k): return dict({"do":"tap","name":name or label.lower(),"label":label,"type":"button","settle":1.5},**k)
def grp(g,steps): return [dict(s,group=g) for s in steps]
