# WALK-23: a last look at build 69

**Yes or no: not said yet. I am at part 1 of 6, and so far nothing holds the build back.**

I walk main at `984a6a04`, the commit that build 69 was made from, in the Simulator with iOS 27.3. No real iPhone or iPad is here. The website in the test is a copy of `4eb11f3` beside the Simulator, so the live site is not asked. I repair nothing.

## Part 1. The opening

**No flash, and the name lands without a jump.** I started the app from rest 140 times and filmed each start. Every start ended on Home.

### Faults, worst first

| | What | Where | Steps | How often | Picture | |
|---|---|---|---|---|---|---|
| 1 | A tap while the three dots bounce on white can open an essay that the reader cannot see. The opening ends, Home shows for a tenth of a second, and the essay comes up over it. While the television is in sight the same tap only ends the opening. | iPhone 17 Pro Max, in the middle of the screen, where "Continue reading" stands on Home | Start the app. Tap the middle 3.3 s after the tap on the icon | 1 of 1 on iPhone 17 Pro Max. 0 of 2 on iPhone SE, where nothing to open stands in the middle | [From the dots to the essay](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-23/opening-tap-white.jpg) | Can wait |
| 2 | A turn while the television is in sight shows a torn picture for 0.3 to 0.9 s. The television is pulled long on iPad mini, half of the screen is black on iPhone SE, and a white corner stands beside the red on both. Then the opening plays on as it should. | iPad mini, iPhone SE | Start the app. Turn the device 0.7 to 1.9 s after the tap on the icon | iPad mini 3 of 3, iPhone SE 2 of 3. After 2.6 s or later 0 of 6 | [Six pictures of it](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-23/opening-turn.jpg) | Can wait |
| 3 | The way back to an essay shows four screens in two seconds: the television, the name alone in the middle, Home, and then the essay from below. The television fades through the name, so the name stands on the eyes for a moment. | iPhone 17 Pro Max | End the app in an essay. Start it again | 12 of 12 | [Back to an essay](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-23/back-to-essay.jpg) | Can wait. The essay and its place are right |
| 4 | The television stands double for 0.05 to 0.15 s. The system's launch picture fades out while the app's own television already moves. | iPhone SE, iPhone 17 Pro Max, iPad mini upright | Start the app | 5 of about 110 starts that I could measure | [Double](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-23/opening-double.jpg) | Can wait |
| 5 | The red gets a little darker when the app takes over from the launch picture, from 185 to 169 of 255, within a tenth of a second. | Every device | Start the app | Every start | The same picture | Can wait. It may be the Simulator's colors |

### What I tried

| What I did | How often | What I saw |
|---|---|---|
| Ended the app, tapped its icon and filmed until Home was still | 20 each on iPhone SE, iPhone 17 Pro Max, iPad mini upright and iPad mini on its side | Home, 80 of 80. No white and no black picture between the icon and Home. Home is still 5.2 to 6.2 s after the red begins |
| The same with a start by the test tool | 20 each on iPhone SE, iPhone 17 Pro Max and iPad mini upright | Home, 60 of 60. No flash |
| Measured where the name stands in each picture at the end | The same 140 films | Its last steps get smaller and smaller, for example 14, then 7, then 2 points, and then it rests. No jump |
| Tapped the middle 0.6 to 4.0 s after the tap on the icon | 8 on iPhone SE, 7 on iPhone 17 Pro Max, 8 on iPad mini | The opening ends and Home stands there. Fault 1 is the one exception |
| Left for the Home Screen 0.5 to 4.2 s after the tap on the icon and came back | 6 on iPhone SE, 4 on iPad mini | Home at once, without the opening, 10 of 10 |
| Turned the phone 0.7 to 4.1 s after the tap on the icon | 6 on iPhone SE, 6 on iPad mini | The opening plays on and ends on Home, right on its side and upright again, 12 of 12. Fault 2 shows on the way |
| Reduce Motion on | 3 each on iPhone SE and iPad mini | No opening. The television fades through the name to Home in 1.6 s |
| The largest text | 3 each on iPhone SE and iPad mini | The opening ends on Home with the large text, 6 of 6 |
| Kept the Mac's processor busy | 4 each on iPhone SE and iPad mini | The opening takes up to a second longer and ends on Home, 8 of 8 |
| Made the app take 8 s to load | 2 each on iPhone SE and iPad mini | The name waits in the middle until Home is there, and Home is clear 10.9 s after the red began, 4 of 4. The opening did not stand over a Home that was ready |
| Started the app by a link to an essay, to the gallery and to an experiment | 3 each on iPhone SE and iPad mini | No opening, and the named page each time |
