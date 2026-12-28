"""The newer build: the eleven steps, the two faults of WALK-9, an essay read to its end, a book of the Canon. python3 walk11d.py plain OUTDIR"""
import json,sys,os; sys.path.insert(0,__file__.rpartition('/')[0] or '.')
import walk11c; from walk11c import *
W=walk11
P={"plain":[
 {"pro":shop()+W.P["steps"][0]["pro"],"ipad":allcards(loose(shop()))+W.P["steps"][0]["ipad"],"se":W.P["cure"][0]["se"],"mini":W.P["cure"][0]["mini"]},
 {"pro":W.P["steps"][1]["pro"]+W.P["steps"][2]["pro"],"ipad":W.P["steps"][1]["ipad"]+W.P["steps"][2]["ipad"],"se":W.P["ends"][0]["se"],"mini":W.P["ends"][0]["mini"]},
 {"pro":W.P["steps"][3]["pro"],"ipad":W.P["steps"][3]["ipad"]}]}
CN=[LAUNCH("cn-first",settle=4),ROOT]
P["plain2"]=[{"pro":CN+shop()+W.P["steps"][3]["pro"],"ipad":allcards(loose(CN+shop()))+W.P["steps"][3]["ipad"]}]
if __name__=="__main__":
    R=P[sys.argv[1]]; out=sys.argv[2]; os.makedirs(out,exist_ok=True)
    for f in os.listdir(out): os.remove(out+"/"+f)
    for i,d in enumerate(R+([] if "live" in sys.argv else [{"end":[]}]),1): json.dump(d,open(f"{out}/{i}.json","w"),indent=0)
    print([{k:len(v) for k,v in r.items()} for r in R])
