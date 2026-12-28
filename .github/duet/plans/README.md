# The plans of Duet's walks

A plan is a list of steps for each simulator. `walk11f.py` holds the plans for build 65:

- `b65` on `pro se ipad mini`: Settings over a page and the way back, and every search field
- `b65c` on `pro se ipad mini`: Contents with its numbers and sections, the icon of Copy link, the Menu's field and what comes after it, About Still Point, and what comes after the way back to Settings
- `b65b` on `pro ipad se`: the eleven steps of the review notes, the logo, and Bold Text on an iPhone

`walk11c.py` holds `web3` and `web2`, the website in Safari, on `sea proa seb prob`.

To start one, from the top of this branch:

    python3 .github/duet/plans/walk11f.py b65 .github/duet/rounds end

Then write the full commit of the app into `commit:`, the site's commit into `site:`, the devices into `devices:` and a new time into `try:` of `.github/duet/run.txt`, and push. One push is one run. It takes the owner's Mac for up to 25 minutes, so look first that no "Full run" and no "Merge gate" waits.

The pictures come to the branch `duet/shots` under the number of the run. The lists of elements beside them are sealed with a key that this session alone had, so a new session has to put its own certificate into `.github/duet/lists.pem` first.
