**Yes, these pages may go into the app as they are.** All five can be finished from the first screen to the last on every device that I tried, and none of the seven faults below holds the build.

# WALK-14: the five new experiments (brief 14, site `6c1a41f`)

The first fault is the one to mend soon, because a web view that is set like the app's shows it too. The others belong to Safari, or to Macs that print. That web view is my own small copy of the app's settings. I did not walk build 66 itself, because it does not hold these pages yet.

## Faults, the worst first

| | What | Where | Picture | Holds the build? |
|---|---|---|---|---|
| 1 | A double tap on "Show me" in The Stitched Movie zooms the page, and it stays zoomed to the end with its right edge cut off. A double tap on "Keep it to myself" in Mirror Search does the same | iPhone SE, iPhone 17 Pro Max, the closed Duo, in Safari and in a web view like the app's | [Safari](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-14/3-zoomed.jpg), [like the app](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-14/2-zoom-app-view.jpg) | Can wait |
| 2 | Mirror Search, step 7: the page jumps up and down while one types, and "See both lines" often ends up behind the keyboard | Safari on the same three | [iPhone SE](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-14/1-keyboard-se.jpg), [the other two](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-14/1-keyboard-max-duo.jpg), [like the app](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-14/1-app-view.jpg) | Can wait. Like the app, the button stays free, but a very long line half covers it on the closed Duo |
| 3 | The Grammar Trap and The Stitched Movie keep empty holes after the closed Duo was turned to its side and back | Safari on the closed Duo | [before and after](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-14/2-turned-duo.jpg), [like the app](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-14/3-turned-duo-app-view.jpg) | Can wait. Like the app, The Grammar Trap has no hole |
| 4 | Safari's bar lies on the button that moves on, and on two of the red words. A scroll frees them. With Safari's text at 150 percent it lies on "Human" and "Machine" too, and my tap there hit Safari's reload button and lost the round | Safari on iPhone SE and the closed Duo, at 150 percent on iPhone 17 Pro Max too | [iPhone SE](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-14/4-bar-se.jpg), [150 percent](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-14/4-bar-150.jpg) | Can wait. The app has no such bar |
| 5 | A swipe from the left edge in the middle leaves the experiment for the essay, and the answers are gone. Mirror Search alone goes back one step | Safari on the same three | [before and after the swipe](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-14/5-swipe-out.jpg) | Can wait. The app has this swipe switched off in its pages |
| 6 | A print that starts in the first four seconds after a page has opened gives an empty sheet | This Mac's web engine, 11 of 11 tries. Not confirmed in Safari itself: one print there, about six seconds after opening, was right | [empty, right, and a last screen](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-14/6-print.jpg) | Can wait. It concerns the website |
| 7 | The Stitched Movie, part 2: a strip that is held opens Safari's menu for pictures | Safari on the same three | [picture](https://raw.githubusercontent.com/pundirp/artificialminds-app/duet/shots/walk-14/5-strip-menu.jpg) | Can wait. Like the app, no menu opens |

**The way back from the zoom.** A second double tap zoomed in further. My light pinches changed nothing, and a strong one opened Safari's list of tabs. A hand may do better than my tool here.

**What I think is behind them.** This is a guess from reading the pages.

- **1:** the button disappears after the first tap, so the second tap lands on the page behind it, and that page may zoom.
- **2:** the page works out its free height without the small bar that floats above the keyboard.
- **3:** a height that was measured on the side is kept after turning back.
- **5:** Mirror Search writes its steps into Safari's history. The other four write only their last screen, or nothing.
- **6:** the page's own work for the printer comes too early the first time.

## What I tried

Devices: iPhone SE, iPhone 17 Pro Max, iPhone Duo (closed and open) and iPad mini, as simulators with iOS 27.3. I walked a copy of the site at `6c1a41f`. Then I opened each page on the live site on two devices and played three of them to the end and two in part. They looked the same.

**Job 1**

| | How often | What came out |
|---|---|---|
| First screen to last | Each experiment at least twice on every device | All finished. It is clear on every screen what to do |
| Turning in the middle and on the last screen | 14 turns to the side on each device, most of them with the turn back | Nothing is lost. Fault 3 |
| Lines on a turned device | 6 to 10 drags on each device, turned left and right | Both lines move |
| Back: the page's own, Safari's, "Leave the experiment" | Four times in Mirror Search, once or twice in each of the others | All lead to the right place. Fault 5 |
| Drags of the lines from the left edge | 12 on the closed Duo, 10 each on iPhone 17 Pro Max and iPad mini, 6 on iPhone SE, all with a page behind to go back to | None started the swipe |
| Another app, locked screen, another tab, reload | Each experiment once on each device, the other app for a minute once | All stays. The Stitched Movie stops itself and shows "Paused". A reload starts anew, as the page means it to |
| Double taps, two buttons at once, a tap while something moves, drags out of the frame, scrolls that begin on a button | 34 such moves on each device | Nothing is counted twice or skipped. Fault 1 |
| Largest system text | iPhone SE | The words keep their size. Safari's bar grows and covers more, and a flick frees what it covers |
| Safari's text at 150 percent | iPhone 17 Pro Max, three experiments to the end and two in part | The words grow and wrap well, nothing is cut. More buttons lie under Safari's bar, fault 4 |
| Dark mode, high contrast, Reduce Motion | One walk each | All right. The pages stay white in dark mode. With Reduce Motion nothing blinks, and the page tells the reader so |
| VoiceOver | The stops on every kind of screen, on iPad mini and iPhone 17 Pro Max | Every word and button is there, in the right order and with a name |

**Job 2**

| | How often | What came out |
|---|---|---|
| Mirror Search, long line and emoji | Both on each device | The last screen shows the line whole. It ends at 140 letters, with "0 left". The blue key works |
| Human or Machine? | 4 rounds with set guesses on each phone and 6 on the iPad: all human, all machine, mixed, all wrong | Every score was right. "Read it again" works |
| The Grammar Trap | Two other orders, words put back and out again | Right each time |
| The Stitched Movie, pictures | Found at once, found after one and two hints, shown | All right. The pictures are sharp |
| The blinks | Filmed on two iPhones | 0.53 seconds apart, so never more than two a second. They are even |
| The clock | Three seconds of pause, on each device | It stops. A finger that only rests on the picture does not stop it |
| The warning | All devices | At the usual text size it stands whole on the first screen, right under Start |
| Where the Light Begins | Both lines to all 11 places on each device, same place, crossing, fast throws, busy processor | Right each time. The line that flies off the screen never came back |

**Job 3**

| | How often | What came out |
|---|---|---|
| The essay's cards and back | Each card once or twice on each device | They open the right page. Safari's back lands where one left |
| Appendix, "Change", Share, Menu, Next experiment | Once on each device | All work. I sent and shared nothing |
| Print | In this Mac's web engine: the last screen of each page once, the first screen of three pages twice and of the other two once. In Safari's own preview: the first screen of Mirror Search | The last screens came out clean. The first screens were empty at the first try and right at the second, fault 6. I did not print the first screens of Human or Machine? and The Stitched Movie a second time. Safari's preview was right |

**Safari on the Mac.** Safari on this Mac does not let itself be steered, and I left its setting alone. So I walked the five pages in Safari 27 on a rented Mac from GitHub, in two window sizes, and in this Mac's own web engine. All five can be finished in both.

## What I could not test

- VoiceOver itself. A simulator shows what it would find, and it does not speak.
- Two fingers on the two lines at once. The simulator mixes them up.
- A real finger, a real iPhone and a real printer.
- Safari's print preview for the other four pages. The rented Mac did not come free in time.
- The 13-inch iPad. I took the iPad mini.
- WhatsApp, Mail and the other ways to share, beyond opening the list.
