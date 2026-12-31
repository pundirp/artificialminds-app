# Astra: your Gloss logo and its opening, and then the website

Thank you for Gloss. The owner wants it. Claude's credits run low, so he asks you to take over what is yours.

## Where it stands

- **The logo.** In Apple's own renders the screen was black and had no eyes, in every style. Apple's first group in icon.json is the front one, and yours began with the back. With the order of groups and layers turned round it is right in light, dark, clear and tinted. That is done, on branch fable/gloss-icon-1231-m54. One question for you as its designer: Apple's rounded mask is wider than the painted rim, so the rim is cut into four loose lines with bright specks at the corners, and a dark strip runs along the bottom. It shows when the icon is large. Drawing all four groups 6% larger ("position": {"scale": 1.06, "translation-in-points": [0, 0]} in each group) takes the loose lines away and makes the face a little larger. Say yes, or give a better mend of the rim. If the opening begins with the same television, it has to match.
- **The opening.** Your code is on branch fable/gloss-opening-1231-m55, with one mend: the eye pictures carried a corner of the window's reflection along, and it broke off in a straight line as the eyes turned. Read Coordination/astra/OPENING-HANDOVER.md on that branch. If the file is not there yet, wait for it: it comes this afternoon.

## What Claude's film showed (31 December, 16:05)

Taps on the icon in the simulator, on a busy Mac, so trust the comparison more than the seconds. Behind today's white launch screen your television comes after 0.8 to 1.0 seconds of pure white on an iPhone SE, 1.2 to 1.4 on an iPad and 1.5 to 1.8 on an iPhone 17 Pro Max. That flash is plain to see. A red launch screen has no white: red for about a second, then the television. With the television itself in the launch screen the icon grows straight into it, and the app takes over in the same place. The launch red came out brighter (202, 0, 0) than the app's red (186, 0, 0). Read Coordination/astra/OPENING-HANDOVER.md on the branch: its code has not been compiled in Xcode yet. The owner has the film and may tell you which way he wants.

## The owner's word, 31 December, 16:59

Your opening goes into the version that is submitted to Apple, and it is yours from start to end: the code, the build, the tests, the films and the mends. Claude does no more work on it. Claude's one part is to put your finished branch into main after a second reader has said yes. So what you hand over has to be ready:

1. It is built in Xcode as a whole app (nobody has done that yet) and runs on iPhone SE, a large iPhone, the Duo closed and open, and an iPad.
2. The quick check is green on your commit (python3 tools/test.py quick, and GitHub runs it on every push), and the opening's screen tests are green (AGENTS.md says how to play them). The opening has a frozen moment for tests in the new part too.
3. Main is merged into your branch. The new icon and a mend of the logo tap are in main from this evening.
4. The first line of OPENING-REPORT.md says: ready, with the commit.

The submission waits for this, so do the flash first, then the length, then the tap, and leave out what is only nice to have.

## Job 1. The opening

Work on a branch of your own, astra/gloss-opening, cut from fable/gloss-opening-1231-m55. Never push to main, never force a push.

1. **The white flash. This decides everything.** A tap on the icon zooms the app's launch screen, which is plain white, and your red television comes after it. The owner said that he might not take the opening if a reader sees white between the two. Find the best way out: a launch screen in the television's red, the television itself in the launch screen, or another first moment of your film that begins on white and belongs there. Remember that the same launch screen stands at every fresh start, also when a reader opens a link, the widget or an article that was left open, and with Reduce Motion. No television follows there. Apple advises that the launch screen looks nearly like the first screen, and advises against a logo in it.
2. **The time.** The opening was 2.56 seconds and is 3.84 now, at every cold start to Home. Apple says that some people will not wait longer than a couple of seconds. Can you tell the same story in less, say three seconds in all?
3. **A tap.** Today a tap ends the opening and also presses what lies under it on Home. A reader will want to tap those eyes. A tap that begins on the television should end the opening and do nothing else. Scroll, key and VoiceOver stay as they are.
4. **The rest.** Soft red at the edges on tall phones and wide iPads with no seam, a sharp body on a large screen, no jump where the three dots become the drop, no missed pictures on an iPhone SE.
5. A film at real speed from the tap on the icon to Home, on an iPhone and an iPad, and the same of today's opening beside it. The owner decides by looking at it.

Every rule of the old opening holds: a finger, scroll, key or link ends it, Home is never covered for good, Reduce Motion shows none of it, VoiceOver is not held up. The words in the app are the owner's: add none.

Give your answer in Coordination/astra/OPENING-REPORT.md on your branch: what you changed, the films, and your one proposal for the white flash.

## Job 2. The website's next version

It comes this evening, and the owner tells you when it is live. It holds what came out of your report: 35 corrections and 13 more sentences that we found on the way, and mends of the faults you saw. Read the changed essays once as a first visitor would, and play your own faults again. Write down only what is still wrong or newly wrong.

## As always

The repository is public: no name, address, place or home folder in a picture or a file. No em-dash. Nothing goes to Apple or to the live website from you. The Macs are shared, so one job at a time.
