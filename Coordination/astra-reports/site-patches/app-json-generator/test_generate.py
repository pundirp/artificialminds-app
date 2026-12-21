"""Use a disposable copy of the published folder and the three reference files."""
import json, os, sys, tempfile, unittest
from pathlib import Path
from unittest.mock import patch
import generate as g

class GeneratorTest(unittest.TestCase):
    def test_vectors(self):
        for name,size,sha in [
            ("5c087ff09ff143034622.html",89725,"f0590992b2396ab0fe48402596d3e956eb5d152877997a4a3e71afb38c8dc284"),
            ("04364ab029b6deda400b.css",6252,"c9668aa826911e9370a004c162285d5cb0c6f94d610215fdc85ecf97af252b92"),
            ("21733584940a6af6c76e.html",235874,"112e5cdb2878f6f56b7df3d6ade9d58045182d1779ce06d330fe64ca07631123")]:
            self.assertEqual(g.digest((examples/name).read_bytes()),dict(bytes=size,hash=sha))
        self.assertEqual(g.digest(b"")["hash"],"e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855")

    def test_current(self):
        index = g.build(folder,check_only=True)
        self.assertEqual(len(index["pieces"]),17)
        self.assertEqual(len(index["pictures"]),99)
        self.assertEqual(len(index["moved"]),4)
        self.assertEqual(next(p for p in index["pieces"] if p["id"]=="2b")["partOf"],"2a")
        self.assertIn("Opus%205.5",index["pictures"][0]["file"])
        self.assertFalse(any("/stats/" in f["url"] for f in index["files"]))

    def refused(self,pattern,edit):
        target = folder/"app.json"
        before = target.read_bytes()
        idx = json.loads(before)
        edit(idx)
        with patch.object(g,"assemble",return_value=idx):
            with self.assertRaisesRegex(g.Stop,pattern):
                g.build(folder)
        self.assertEqual(target.read_bytes(),before)

    def test_missing(self):
        self.refused("missing",lambda i:i["pieces"][0].update(url=g.SITE+"missing.html"))

    def test_stale(self):
        self.refused("stale",lambda i:i["files"][0].update(hash="0"*64))

    def test_removals(self):
        self.refused("half",lambda i:i.update(pieces=i["pieces"][:8]))

    def test_held(self):
        self.refused("half",lambda i:[p.update(status="held") for p in i["pieces"][:9]])

    def test_duplicate(self):
        self.refused("duplicate",lambda i:i["pieces"].append(i["pieces"][0]))

    def test_half_allowed(self):
        old = json.loads((folder/"app.json").read_bytes())
        old["pieces"] = old["pieces"][:16]
        idx = dict(old,pieces=old["pieces"][:8])
        g.validate(g.Folder(folder),idx,old)

    def test_path(self):
        with self.assertRaises(g.Stop):
            g.address("/%2e%2e/private")
        with self.assertRaises(g.Stop):
            g.address("https://elsewhere.invalid/data.js")

if __name__ == "__main__":
    folder,examples = map(Path,sys.argv[1:3])
    unittest.main(argv=sys.argv[:1])
