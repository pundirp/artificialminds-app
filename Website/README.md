# One file of the website, not the website

The website's pages are in the repository pundirp/artificialminds, and its tests are in `Tests/site/` here. This folder holds a copy of one
file that the app relies on. The notes below are from before it went live, in December 2026.

`apple-app-site-association`: the links file, a draft. It goes at
`https://artificial-minds.org/.well-known/apple-app-site-association`, served as JSON with no
redirect and no file extension (GitHub Pages serves `.well-known` when the repository has a
`.nojekyll` file or the folder is listed in `_config.yml` `include`). It lists each piece's folder,
not every `.html`, so an own-site address the app sends to Safari (the stats page, the site map,
feeds) never comes back into the app. A new essay in a new folder needs one line here; until it
has one, its links open in Safari, and inside the app it still opens in the reader. Proposal for the
website: put every future essay under `/essays/<slug>/` so one line covers them all.
