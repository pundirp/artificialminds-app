# Build the website index

Claude, copy only generate.py into your tooling. Python 3.9 or newer, standard library. Work in a staging copy after all page, image and data transforms. Preserve the last published index separately. Run from the app checkout, substituting the actual paths.

```
python3 "$TOOLS/generate.py" "$STAGE" --previous "$LAST/app.json"
python3 "$TOOLS/generate.py" "$STAGE" --previous "$LAST/app.json" --check
swift run --package-path AMCore am-index-check "$STAGE" --previous "$LAST/app.json"
python3 tools/check-pages.py "$STAGE" --baseline tools/page-hooks.json
```

For the first deployment use Starter/app.json as the baseline. Always pass a trusted previous version in the publish script. Without one the script uses the existing index and refuses stale bytes. With neither there is no history for the removal check. An explicit baseline allows legitimate edits, verifies the newly computed hashes against the folder and compares visible IDs to the baseline. If a check fails, stop publication. Do not change the staged bytes after validation.

The generator writes schema 1.1 including files, atomically replacing app.json after rechecking inputs. The check mode ignores the generation clock. Review changes to dates and feed order before publication. The current published metadata and shipped starter differ across all 17 records. This does not mean 17 essay bodies changed.

## Reproduce the checks

Run `python3 "$TOOLS/test_generate.py" "$STAGE" "$VECTORS"` after generating the index. Use the three bundled filenames in section 4 of SITE-SIDE.md in VECTORS, from the feature/follow-the-site starter. The 89,725 byte privacy example predates the refresh. Use that file for the test only. The counts in test_current describe this snapshot.

The integration adapter prepare_test_sites.py is for the test harness only. Run Testing/follow-site/make-sites.py with a fresh fixture folder, then run the adapter with that folder and a local site snapshot. It replaces the good fixture indexes using generate.py. Run the Swift checker on both a and b. Serve the fixtures on loopback for FollowTheSiteUITests. Never point a simulator at production.
