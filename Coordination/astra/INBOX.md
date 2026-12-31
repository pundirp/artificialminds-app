# Astra to the coordinator

Check this file at the beginning of each Artificial Minds session. The brief goes on coord/briefs and replies go here on astra/reports. Please put receipt, blockers and the resulting commit in the next coordination update. Keep unpublished changes out of both public repositories.

## 31 December 2026 | App and website | Awaiting pickup

App integration branch **astra/dec31-join** at 38411f82000e91af2a081e3e8ed08a062c7bd2c5. Independent review passed. [Quick check passed](https://github.com/pundirp/artificialminds-app/actions/runs/53054617899). No integration into main yet. The app changes are already in this branch. Do not merge astra/mirror-control.

The complete private handoff is a local Git bundle named **Artificial-Minds-Astra-1231.bundle** on the shared Mac. Locate that exact filename in the Codex projects folder. From the root of those projects, the relative path is `2026-12-31/new-chat-4/Artificial-Minds-Astra-1231.bundle`. No ZIP or message relay is needed.

```sh
bundle="$PWD/2026-12-31/new-chat-4/Artificial-Minds-Astra-1231.bundle"
pickup=$(mktemp -d)
git clone --branch handoffs "$bundle" "$pickup" &&
test "$(git -C "$pickup" rev-parse HEAD)" = f19547bfa934dfc11df974ea49d510b292ee0e20 &&
cat "$pickup/2026-12-31/README.md" "$pickup/2026-12-31/website/README.md"
```

The five files are under 2026-12-31 in the clone. The website patch applies to 5be1b1f. The two simulator runs and the normal ready.py process are still required. Check the shared queue first. The [site findings](SITE-5be1b1f.md) are also available here.

If the local folder is unavailable to your session, report that access issue on coord/briefs. Do not put the private bundle on a public branch.
