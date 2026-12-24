# Walk 5, for brief 5: the things nobody had checked before submission

**This report is being built part by part.** The verdict goes here when the last part is done. Finished so far: part 2 (privacy). Started: part 1 (an update over build 26).

## For Pundir's ten minutes with a real iPhone

1. **Spotlight (step 11).** Open the app once, wait a minute, swipe down on the Home Screen and type "Aldous Finch". The article should show under the app's name and open in the app.
2. **A turned iPad.** Tap Search, type three letters and turn the iPad left, then right, with the keyboard up and with it down. No part of the sheet may be grey. This needs the build that holds h13, the cure for that fault.
3. **One share row into a real app.** Tap Share in an article, then Email or WhatsApp, and see that the link is in the message.
4. **VoiceOver by ear on Home.** Turn VoiceOver on, swipe right through Home, open an article, open Contents and close it.
5. **Send a message.** Tap the row in Settings and see that Safari opens with the form, and not the app again.

## Part 2. What the app tells Apple about privacy, against the code

Read at `main` `ae3e337`, with `Submission/APP-PRIVACY.md`, both privacy manifests, the bundled pages and the live policy's text. The newer papers on `ready/refresh-1223-h12` (`13c8a33`) were read too.

**"Data Not Collected" is true for this code.** Nothing about the reader leaves the device unless the reader taps something that says so. I found no address that the papers hide and no wrong answer for Apple's form. The seven differences below are all in the wording of the papers, and none changes an answer.

### Every address the app can contact

| Address | When | What is sent |
|---|---|---|
| `artificial-minds.org/app.json` | At every launch, when the app comes back after ten minutes or more, when the connection returns, and on a pull down on Home. The file is not on the site, so the answer today is 404. | A plain request. No account, no cookie, no identifier. If the site ever gives the file a version mark, that mark goes back with the next request. |
| `artificial-minds.org/search-index.json`, Home's pictures and the widget's next seven pictures | After each of the above, for what the device does not hold | A plain request for each file |
| `artificial-minds.org/favicon-brain.ico` | While the site does not answer: again after 5 seconds, then with a growing pause up to a minute | A plain request |
| `artificial-minds.org`, a page or a picture | When the reader opens something the app does not carry in its newest state, opens a gallery picture at full size, or taps Keep for the gallery | A plain request for each file |
| `artificial-minds.org/about/about.html#write-h`, in Safari | A tap on Send a message in Settings, or on "About page" in the privacy policy | The visit is Safari's and the website's own counter counts it |
| `wa.me`, `www.linkedin.com`, `x.com`, `bsky.app`, or the mail app | A tap on that row of the share panel | The article's title and address |
| The system's share sheet | A tap on More options | The article's address, to the app that the reader picks |
| Any other website that an article links to | A tap on the link. It opens in Safari. | The visit is Safari's |

The website's host sees an IP address with each request to `artificial-minds.org`, and the policy says so. By the system's habit it also sees the app's name and build. That last point is from the code and not from a recorded request, because my simulators never ask the live site.

**What cannot be contacted.** The reader's web view has a rule list that blocks every other host, and no page loads before that list is ready ([code](https://github.com/pundirp/artificialminds-app/blob/ae3e337b26fe91d6075288980e9c267b8962849f/App/Reader/SiteWebView.swift#L627)). The app's own handler refuses every other host as well. The website's visit counter is off in every build ([one line](https://github.com/pundirp/artificialminds-app/blob/ae3e337b26fe91d6075288980e9c267b8962849f/AMCore/Sources/AMCore/Util/BuildFlags.swift#L23)). The contact form's service (`workers.dev`) is on the bundled About page, but the form is hidden there and the rule list blocks its address. The widget has no network code.

### Everything the app stores on the device

| What | Where |
|---|---|
| Text size, the last visit to Latest, the closed introduction | The app's settings |
| The tab, the Home card, the gallery row and the article or picture that was open last | The app's settings |
| The numbers of the pictures saved to Photos, so that a second save asks first | The app's settings |
| The place in each article, how far it was read, when it was last read and whether it was finished | `places.json` in the folder shared with the widget |
| The list of kept files, the kept pictures and pages, the last index | The same folder. The kept files are left out of the phone's backup. |
| Titles, summaries and words of the articles and pictures | The phone's own Spotlight index |

### Where the papers and the code disagree

1. **"The app uses no third-party code"** (APP-PRIVACY.md, the paragraph "Checked again"). The counter's script `count.js` by GoatCounter ships inside the app with its licence. It never runs in version 1, and section D of the same paper calls it third-party code. True words: "The app runs no third-party code. One unused script, the website's visit counter, ships with it and is switched off."
2. **The list of what the app remembers is short.** Section A names the text size, reading places, what is kept, the last visit to Latest and the closed introduction. The code also keeps the last open screen, the pictures saved to Photos, and the date each article was last read. All of it stays on the device.
3. **The manifest's comment** says that the app's settings hold "the reader's own text size and two small switches". There are more, as listed above. The reason code CA92.1 is still the right one.
4. **The table of requests** leaves out the small icon that the app asks for while the site does not answer.
5. **The policy says "The app downloads new essays".** It cannot today, because `app.json` is not on the site. This becomes true on the day that file goes live.
6. **AUDIT.md, row 20,** says that a page still loads if the rule list fails. The code no longer does that: with no list there is no page. The paper is stricter on the app than the app deserves.
7. **The policy's "stay on your device"** leaves out the phone's own backup. The reading places are part of an iCloud or computer backup, like those of any app. Apple does not count that as collecting.

### The About message form and the links that leave the app

- **The form is not in the app.** The bundled About page carries it, and the reader hides it. The three links in the privacy policy that lead to it open Safari, as Send a message does.
- **An unused form screen is still in the code** (`MessageView`). No button leads to it, and it can send nothing. If a later version turns it on, section B of the paper has the answers.
- **Links to other sites** go to Safari through one table. The bundled pages hold 703 https links, one plain http link and 30 mail links. The mail links belong to the website's own share panel, which the app hides.
- **No loop back into the app.** The website's link file opens the About page in the app, and it leaves out the form's address on purpose. So a tap on Send a message should stay in Safari. That can only be seen on a real iPhone, and it is on the short list at the top.
