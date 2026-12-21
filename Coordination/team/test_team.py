"""Run with python3 test_team.py from beside team.py. No network."""
import os, subprocess, tempfile, unittest, json
from pathlib import Path
from unittest.mock import patch
import team as t

def call(*a):
    return subprocess.run(['git',*a],capture_output=True,check=True).stdout.decode().strip()

class Tests(unittest.TestCase):
    def setUp(self):
        self.old=Path.cwd()
        self.tmp=tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.addCleanup(os.chdir,self.old)
        os.chdir(self.tmp.name)
        self.env=patch.dict(os.environ,dict(GIT_CONFIG_NOSYSTEM='1',GIT_CONFIG_GLOBAL=os.devnull,GIT_ALLOW_PROTOCOL='file',GIT_AUTHOR_NAME="Tester",GIT_AUTHOR_EMAIL="test@example.invalid",GIT_COMMITTER_NAME="Tester",GIT_COMMITTER_EMAIL="test@example.invalid"))
        self.env.start()
        self.addCleanup(self.env.stop)
        call('init','-q','--bare','-b','main','repo')
        self.repo=str(Path('repo').resolve())
        call('clone','-q',self.repo,'a')
        os.chdir('a')
        Path('readme').write_text('one\n')
        call('add','readme')
        call('commit','-qm','init')
        call('push','origin','main')
        call('switch','-c',t.HUB)
        Path(t.BOARD).parent.mkdir(parents=True)
        Path(t.BOARD).write_text('{"version":1,"work":[]}')
        call('add',t.BOARD)
        call('commit','-qm','board')
        call('push','origin',t.HUB)
        call('switch','main')
        call('clone','-q',self.repo,'../b')
        self.real=t.git
        def wrapped(*args,**kw):
            if args[:2]==('remote','get-url'):
                return "https://github.com/pundirp/artificialminds-app.git"
            return self.real(*args,**kw)
        mock=patch.object(t,'git',wrapped)
        mock.start()
        self.addCleanup(mock.stop)

    def run_cli(self,*args):
        with patch('sys.argv',['team.py',*args,'--owner','session-a']):
            t.main()

    def task(self):
        self.run_cli('claim','ios-one','--scope','app/App','--why','fix button')
        call('switch','-c','astra/ios-one')
        Path('App').mkdir()
        Path('App/a').write_text('test\n')
        call('add','App/a')

    def commit(self):
        self.run_cli('commit','ios-one','--summary','Enlarge button','--why','Target too small','--test','Measured 44 points')

    def test_lifecycle(self):
        self.task()
        self.commit()
        self.run_cli('publish','ios-one','--note','Review tap areas')
        self.assertEqual(t.read()[1]['work'][0]['published'],call('rev-parse','HEAD'))
        self.assertEqual(call('show','origin/main:readme'),'one')
        self.run_cli('finish','ios-one','--state','closed','--note','Review complete')
        self.run_cli('claim','ios-two','--scope','app/App/a','--why','follow up')

    def test_race(self):
        p,b=t.read()
        self.task()
        os.chdir('../b')
        w=t.read()[1]['work'][0].copy()
        w.update(id='ios-two',branch='astra/ios-two')
        b['work'].append(w)
        with self.assertRaisesRegex(SystemExit,'Board changed'):
            t.change(p,b,w,'Concurrent')
        with self.assertRaisesRegex(SystemExit,'Overlap'):
            self.run_cli('claim','ios-two','--scope','app/app/a','--why','same')
        self.assertEqual(len(t.read()[1]['work']),1)

    def test_scope(self):
        self.task()
        call('mv','readme','App/moved')
        with self.assertRaisesRegex(SystemExit,'Outside claim'):
            self.commit()

    def test_stale(self):
        self.task()
        os.chdir('../b')
        Path('readme').write_text('two\n')
        call('commit','-qam','advance')
        call('push','origin','main')
        os.chdir('../a')
        with self.assertRaisesRegex(SystemExit,'Base advanced'):
            self.commit()
        call('rebase','--autostash','origin/main')
        call('add','App/a')
        self.commit()

    def test_owner_and_reason(self):
        self.task()
        with self.assertRaisesRegex(SystemExit,'Wrong owner'):
            with patch('sys.argv',['team.py','finish','ios-one','--owner','other','--state','closed','--note','x']):
                t.main()
        with self.assertRaisesRegex(SystemExit,'Invalid text'):
            self.run_cli('commit','ios-one','--summary','Edit','--test','Not run')

    def test_sync(self):
        self.task()
        self.commit()
        os.chdir('../b')
        Path('readme').write_text('two\n')
        call('commit','-qam','advance')
        call('push','origin','main')
        os.chdir('../a')
        self.run_cli('sync','ios-one')
        self.assertEqual(call('rev-parse','HEAD^'),call('rev-parse','origin/main'))
        self.assertEqual(Path('App/a').read_text(),'test\n')

    def test_foreign_tip(self):
        self.task()
        self.commit()
        os.chdir('../b')
        call('push','origin','main:refs/heads/astra/ios-one')
        os.chdir('../a')
        with self.assertRaisesRegex(SystemExit,'Unrecorded'):
            self.run_cli('publish','ios-one','--note','test')
        self.assertEqual(t.remote('astra/ios-one'),call('rev-parse','origin/main'))

    def test_protected(self):
        with self.assertRaisesRegex(SystemExit,'Reserved'):
            self.run_cli('claim','candidate','--scope','app/App','--why','x')
        with self.assertRaisesRegex(SystemExit,'Invalid'):
            self.run_cli('claim','foo','--scope','app/App','--why','bad\ntext')

if __name__=='__main__':
    unittest.main()
