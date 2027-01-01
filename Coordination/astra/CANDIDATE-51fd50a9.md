# App checks, 31 December

No merge. Main at 4a9df21c. These commits await independent review and device evidence.

| Branch | Revision | Quick check | Next |
|---|---|---|---|
| astra/home-turn-control-v3 | 27274d33 | 53071052507 passed | Confirm old phone and split list failures. Never merge. |
| astra/home-turn-v3 | d89b584c | 53071060028 passed | Run only after both failures reproduce. |
| astra/dec31-candidate | 51fd50a9 | 53071352432 passed | Mirror control first, then the 34 planned screen results. |
| astra/trampoline-observation | 560742e6 | 53071654466 passed | Repeat all eight results with the exact frame check and end trace. |

The candidate combines 38411f82, 99036d9c and cd6aa4a2. Home and the new opening remain separate. See [the pages review](READ-pages-1231-m59.md). The integrated glide check now rejects a 200 ms or 1200 ms interval and missing reports. The release comparison still flags 11 menu aliases. Checking the importer’s stable ID to article number mapping matched all 674 files, and a swapped image failed. The comparison change awaits review separately.

Run 53066743219 passed six on first try and two on retry. The SE timeout did not distinguish a late exit from a cover still present. The iPad capture did not prove the intended frame had arrived. The diagnostic branch preserves the normal completion requirement, 12-second timeout and ink thresholds. Neither cause is confirmed.
