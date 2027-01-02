**Yes, build 70 may go to Apple.** Fault 1 of walk 23 is gone, and I found nothing that should hold the build back.

# WALK-24: the opening of build 70, a short look

Build 70 is the commit `4b311d11`. Its TestFlight run built that commit and gave it the number 70. I tested that commit in the Simulator with iOS 27.3, started by a tap on its icon, and I repaired nothing. The website in the test was a copy of `4eb11f3` beside the Simulator.

| Point | Result |
|---|---|
| 1. A tap on the white | The opening ends, Home stands there and nothing opens, 130 of 130 |
| 2. A tap during the lift | It does its job at the first touch, 35 of 35 |
| 3. Two quick taps on the white | The first ends the opening. The second opens what lies under it on Home, 52 of 52 |
| 4. Starts left alone | Home 30 of 30, no flash and no jump |
| 5. Command-F on an iPad | On the white it ends the opening and opens Search as well, 14 of 14. Once Home stands there it opens Search, 2 of 2 |

## Faults, worst first

All three can wait.

| | What | Where | Steps | How often | Picture |
|---|---|---|---|---|---|
| 1 | The second of two quick taps on the white opens what lies under it. The first tap ends the opening, and the second finds Home a third of a second later. In the middle of iPhone 17 Pro Max that is an essay. The reader sees Home for that third of a second, and the essay's logo leads back. | iPhone 17 Pro Max, iPhone SE, the closed Duo, iPad mini | Start the app. Tap twice on the white, a third of a second apart, where something on Home can be pressed | 52 of 52 | [From the dots to the essay](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-24/two-quick-taps.jpg) |
| 2 | Command-F on the white does more than end the opening: Search comes up at once. The Command key alone already ends the opening, 3 of 3. So I think that the F after it finds Home uncovered, and the new guard over Search comes too late. The reader gets what they asked for, and they see it come. | iPad mini | Start the app. Press Command-F 3.2 to 4.6 s after the tap on the icon | 14 of 14, with 0.05 to 0.25 s between the two keys | [From the dots to Search](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-24/command-f-on-white.jpg) |
| 3 | As the lift begins, a tap can still act on a Home that the reader cannot see. The tap counts from the first moment of the lift, and the white needs up to 0.2 s more to leave the place under the finger. That time is my sum from the code. | iPhone 17 Pro Max. By the code, every device | Start the app. Tap where Latest stands, 5.2 s after the tap on the icon | Seen once, in the one tap that fell so early: 4 ms into the lift it chose Latest | [From the white to Latest](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-24/tap-as-lift-begins.jpg) |

## Point 1. Fault 1 again

I tapped the middle and three quarters of the height, ten times each, 3.2 to 4.4 s after the tap on the icon. On iPhone SE and iPad mini, and in the middle of the Duo, nothing that can be pressed lies at those places. So on iPhone SE and iPad mini I also tapped ten times on something that can be pressed.

| Device | Middle | Three quarters | On a thing that can be pressed | Something opened |
|---|---|---|---|---|
| iPhone 17 Pro Max | 10, over "Continue reading" | 10, over a card | | 0 of 20 |
| iPhone SE | 10 | 10 | 10, "Continue reading" | 0 of 30 |
| The closed Duo | 10 | 10, over "Continue reading" | | 0 of 20 |
| The open Duo | 10 | 10, over "Continue reading" | | 0 of 20 |
| iPad mini | 10 | 10 | 10 on "Continue reading", 10 on a card | 0 of 40 |

The films show the white under the tap in 127 of the 130. In the other three the film misses that moment, and the end is right. This is [a tap in the middle now](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-24/tap-on-white-now.jpg), where build 69 opened an essay.

## Point 2. A tap during the lift

The app's own record says when each tap came. I count the taps between the start of the lift and its end, about half a second.

| Device | What I tapped | It did its job |
|---|---|---|
| iPhone 17 Pro Max | Latest 5, a card 5 | 10 of 10 |
| iPhone SE | Latest 5, "Continue reading" 3 | 8 of 8 |
| The closed Duo | Latest 5, a card 3 | 8 of 8 |
| iPad mini | Latest 5, a card 4 | 9 of 9 |

For the three taps on "Continue reading" the essay hides the record, so I placed them by their films. In one of them the film misses the moment of the tap. I did not test this on the open Duo.

## Point 3. Two quick taps

Yes, the second tap opens what has just appeared, every time. I sent the second tap 0.33 s after the first, 3.3 to 3.9 s after the tap on the icon.

| Device | Under the finger on Home | The second tap opened it |
|---|---|---|
| iPhone 17 Pro Max | "Continue reading" 14, a card 8 | 22 of 22 |
| iPhone SE | "Continue reading" 6 | 6 of 6 |
| The closed Duo | "Continue reading" 8, the tab Latest 4 | 12 of 12 |
| iPad mini | "Continue reading" 8, a card 4 | 12 of 12. At one of these first taps the television was still in sight |

Where nothing that can be pressed lies under the finger, as in the middle of iPhone SE, there is nothing to open. My first tries at this point do not count: the test tool lost the second tap, so nothing opened in them. I found that by the same two taps on a Home at rest. I then sent each tap by itself, and at rest the second one opened the essay 6 of 6.

## Point 4. Starts left alone

| Device | Starts | At the end | Flash | The name |
|---|---|---|---|---|
| iPhone 17 Pro Max | 20 | Home 20 of 20, still 5.1 to 5.5 s after the red begins | None | Its last steps get smaller and smaller, for example 11, then 5, then 1 point. No jump |
| iPad mini | 10 | Home 10 of 10 | None | The same in the 7 films that hold the whole landing. In 3 the film misses a part of it |

I filmed these twice. In the first 30 starts four simulators ran at once, and the films had holes of up to half a second. Those starts ended on Home too, 30 of 30, and the films show no flash. The table is from the second time, with a quieter Mac. Even there a film can miss a tenth or two of a second, so a flash shorter than that could escape me. I did not see the doubled television of walk 23 in these 30 films.

## Point 5. A keyboard on an iPad

On iPad mini, with the keys of a hardware keyboard.

| Keys | When | How often | What I saw |
|---|---|---|---|
| Command-F | On the white | 14 | The opening ends and Search comes up at once, 14 of 14. Fault 2. One film misses the white before it |
| Command-F | On the television | 2 | The opening ends and Home stands there. Search stays shut |
| Command-F again | Home stands there after that | 2 | Search opens, 2 of 2 |
| Command alone | On the white | 3 | The opening ends, and nothing else |
| F alone | On the white | 2 | The same |

## What I could not test

- A real iPhone or iPad, a real keyboard, and VoiceOver.
- iPad Pro. The keys were tried on iPad mini alone.
- Two quick taps and the lift on the open Duo. In point 1 the finger there fell on the words "Continue reading" by their place in the picture. I could not repeat it on a card, because my test no longer found the app's icon on the open screen.
