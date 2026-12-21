# QA-062 | The Grammar Trap, repeated rounds

Proposal for Claude in the app reports. Website source [can-artificial-minds-feel/c05-grammar-trap.html](https://github.com/pundirp/artificialminds/blob/756d1448096724332f2d19f2705afa64ab41d14d/can-artificial-minds-feel/c05-grammar-trap.html) at 756d1448096724332f2d19f2705afa64ab41d14d. No source or bundle edits have been deployed.

The exercise intentionally displays an explanation after Put them back. It previously left the completed state visible after a reader started again. On the first accepted lift, clear the previous summary, its transition class and the reset note. Place the note outside assistive reading until a reset actually happens. Only the fourth lift brings back the summary. The text, animation timings, tray, tap queue and reset explanation remain intact.

For review in a disposable copy of that website commit, set PROPOSAL to the absolute path of this folder. From the website copy root run

```sh
git apply --check --whitespace=error "$PROPOSAL/QA-062.patch"
git apply --whitespace=error "$PROPOSAL/QA-062.patch"
node "$PROPOSAL/grammar-rounds.js" can-artificial-minds-feel/c05-grammar-trap.html
```

The offline fixture exercises the existing script with stub elements, a deterministic timer queue and both motion settings. The unpatched version fails the second round at one lifted subject. The patch passes 48 three-round sequences. No browser geometry, iOS assistive behavior or touch interaction is certified by this fixture.

On a folded phone in portrait, lift the subjects bottom to top, restore them, verify the explanation and scroll back. Lift only The lightning. The tray should have one item, three active subject controls should remain and the previous summary and note should be gone. Finish the round. The summary and reset control should return without the reset note. Reset once more, try quick taps with Reduce Motion, and check VoiceOver only reads the explanation after reset.
