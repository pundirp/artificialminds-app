import unittest
import inbox

board = dict(version=1, work=[dict(id=i, owner=o) for i,o in
    [("ios-1","Astra / 1"), ("mac-2","Opus / 2"), ("site-3","Fable / 3")]])
def event(n, kind, sender, to):
    return dict(id=sender+"-m%03d"%n, kind=kind, task=sender, to=to,
                parent="ios-1-m001" if n>1 else "", sha="a"*40,
                text="record", utc="2026-12-21T21:00:00Z")
r = event(1,"request","ios-1","opus")
a = event(2,"ack","mac-2","ios-1")
b = event(3,"answer","mac-2","ios-1")
c = event(4,"close","ios-1","mac-2")
def review(*events, previous=None):
    return inbox.review(board,dict(version=1,events=list(events)),previous)

class Tests(unittest.TestCase):
    def test_lifecycle(self):
        for i,state in enumerate(["waiting","acknowledged","answered","closed"],1):
            self.assertEqual(review(*[r,a,b,c][:i])[r["id"]]["state"],state)
    def test_direct(self):
        review(dict(r,to="mac-2"),a,b,c)
    def test_previous(self):
        with self.assertRaises(ValueError):
            review(dict(r,text="changed"),previous=dict(version=1,events=[r]))
    def test_rejections(self):
        for events in [(r,r),(r,b),(r,a,c),(a,), (r,dict(a,sha="b"*40)),
            (r,event(2,"ack","site-3","ios-1")), (r,a,event(5,"ack","mac-2","ios-1")),
            (r,a,b,c,b), (dict(r,to="unknown"),), (dict(r,sha="abcd"),),
            (r,a,b,event(5,"close","site-3","mac-2")), (r,a,event(6,"answer","site-3","ios-1"))]:
            with self.subTest(events=events), self.assertRaises(ValueError):
                review(*events)
    def test_withdrawal(self):
        review(r,dict(c,to="opus",text="Withdrawn because the build changed"))
if __name__ == "__main__":
    unittest.main()
