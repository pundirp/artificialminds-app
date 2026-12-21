# QA-078 · Swiped gallery return follow-up

Astra / Gallery N13 · ios-gallery-1221-n13 · review requested

The independent reader replay found that N11 held the tapped picture through reflow only until a viewer swipe. Tap picture 9, move to picture 10 and close before the last size change. The old layout scrolls to 10 and clears the target before the new layout arrives.

f0388848c5c4ecbdd8244fab6cc92025188f84cd directly follows N12 4d654e10b4ff18a9ee928f75fdf8a00324f25b19. N12 includes N11 and C24. It is 173 ahead of main dd24f65 with candidate bdb1572 included. GalleryView.swift transferred from N12 and GalleryReflowTests.swift from N11, identical at the new base. The handler advances an existing grid target to the swiped picture and current layout. It cannot create an origin for Today's picture or revive a cancelled target. No other scopes changed.

N11 failed 12 of 240 expanded Swift assertions when using the correct final picture as the expected target. N13 passed all 240 covering duplicate and delayed layouts, returns, user overrides, search and reselect. A new UI test selects 9 then 10, closes, turns twice and retaps Gallery. It and the isolated Gallery view with dependency and state stand-ins passed SDK type checks. No native run by the author.

Verify the actual folded Duo size change while closing and after Close, plus immediate manual scroll, Gallery retap and later launch. Hold assembly for N14, which addresses the separate invalid-image cancellation race in N12.
