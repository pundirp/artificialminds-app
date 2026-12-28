# The file that lets the app follow the website

`build_app_json.py` writes `app.json` from a folder with the published website. Installed apps read that file at each start and bring new and changed essays, experiments and pictures to their readers. The rules for the file are in `Contract/app-json-v1.md` and `Contract/SITE-SIDE.md`.

Made by Duet on 28 December 2026, on the branch `duet/app-json`. It is not part of the website's publish script. No `app.json` has been put on the live site. The owner decides about both after the launch.

## Use

    python3 build_app_json.py SITE_FOLDER --previous LIVE_APP_JSON

`LIVE_APP_JSON` is the file that is live now. Before the first publish, leave `--previous` out.

It needs Python 3.9 or newer and nothing else. It reads the folder, and it writes `SITE_FOLDER/app.json`. When something on the site is missing or two places disagree, it writes nothing, says why in one line that starts with `STOPPED:`, and leaves with status 1. An older `app.json` in the folder then stays as it was, so a publish script must stop too.

A line that starts with `LOOK:` is no fault. It names something to look at, for example a new page that has no line in `.well-known/apple-app-site-association` yet.

## Before a publish

1. Write every page, picture and `search-index.json` first. Run this tool last.
2. `python3 tools/check-pages.py SITE_FOLDER --baseline tools/page-hooks.json`
3. `swift run --package-path AMCore am-index-check SITE_FOLDER --previous LIVE_APP_JSON`. For the first publish `LIVE_APP_JSON` is `Starter/app.json` of the app in the store.
4. Publish the site without `app.json`, wait until it is live, then publish `app.json`.

## What the site has to say for a new piece

- **A new essay:** a card on the home page, an entry in the site map, an entry in `search-index.json`, and on its own page the description, the share picture with its size and words, and `article:published_time` with the day.
  Name every picture whole in the page. The app cannot see a name that a script puts together, so it fetches such a picture again at each opening and may not have it offline.
  The Menu looks for a drawing at `img/menu/p<id>.webp` and shows the card's picture without it.
- **A new experiment:** a card on its essay's page, a line in the site map under "Experiments", and an entry in `search-index.json`.
- **A picture:** `stillpoint/data.js` alone. The id of a picture that is taken out goes into `GALLERY_RETIRED`.
- **A page that moved:** a page at the old address that sends the reader on, as the site does today.
- **An essay that is taken off:** its card, its line in the site map and its entry in `search-index.json` go. The tool then needs `--previous`: it marks the essay as `withdrawn`, and a reader who has it open at that moment keeps the page. Without it the page that is open turns white. Look for its title in the other essays, because they keep it.
- **The number of pictures:** the words "Ninety-nine pictures" on the home page, the two gallery pages and the site map are typed by hand. Change them when pictures come or go.
- **A changed text:** `article:modified_time` on the page. The app marks the essay "Updated" in Latest by that date alone.

The numbers in Contents come from the page. The site map prints none for the chapters of "Same Camera, New Lens" and "Artificial Minds and the Law", so the tool reads them in the page's own Contents. Under the chapters it also takes the numbered sections that the same Contents lists, such as 1.1 to 5.2 in the Law. An app that does not know the sections passes over them.

The first seventeen pieces keep the short ids the app has always known them by. They stand in the table `LASTING` in the tool. A new piece needs no line there: its id is its `id` in `search-index.json`, and it must not change later.

## The other files here

- `test_build_app_json.py SITE_FOLDER` checks the tool: the same folder gives the same bytes, an essay that is taken off stays in the list as withdrawn, and 26 planted faults each stop it.
- `make_states.py SITE_FOLDER OUT_FOLDER` makes thirteen states of the site for a rehearsal: a changed word, a new essay, a page that moved, a file cut in half and so on. Its texts are for a test and must never be published.
- `.github/workflows/app-json.yml` runs all checks on GitHub's Linux machine on a push to this branch.
