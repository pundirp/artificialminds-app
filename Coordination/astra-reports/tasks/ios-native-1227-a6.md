# Native QA 1227-a6 — isolated follow-up walk

Status: RUNNING. Owner authorised using whichever of the three Mac runners is available. No change to product code, main, or any existing runner job.

- App under test: `d7e202b357313a8b37a3b161c9a9805bd2ed1f89` (frozen).
- Walk automation: `e591e290f4f3f1fafbb2d3753758a4301cc48584`; fixture `ab86eee16c22bc9bf7bda709c423618e6df7e4e4`.
- Isolated task branch: `astra/ios-native-1227-a6`, workflow commit `86e888d2cb1416e4ece2816d6d9529cd678d8b62`.
- [Native walkthrough](https://github.com/pundirp/artificialminds-app/actions/runs/52156616615): Pro Max job accepted a runner; Duo queued behind the first job. Each uses a disposable simulator, distinct loopback fixture port and its own workspace.
- Plan: 31 Pro Max steps and 37 Duo steps, including folded and unfolded transitions, reader search, rotation and app interruption/resume, then Mirror Search with native typing.
- This is a scripted native UI walk with screenshot evidence, **not** a live browser-manual session. No screen or defect is verified until the evidence is inspected. No new findings or independent retest conclusions yet.
- Browser remote at 127.0.0.1:18763 was unreachable from the internal cloud browser. No desktop or personal browser was touched.
- Existing iPad window repair is Fable's ownership, not duplicated. No merge, release, signing for distribution or upload to Apple.
