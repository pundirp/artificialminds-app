## Recipe for the owner's Mac
The full working file is .github/workflows/step7e-mac.yml on fix/step7e-start (commit 5fe4869 and later). The parts to copy:

```yaml
on:
  push:
    branches: ['<your branch>']
    paths: ['.github/<your folder>/mac.txt']   # runs only when you change this file; never pull_request
concurrency:
  group: <your name>-mac
  cancel-in-progress: false
jobs:
  mac:
    runs-on: [self-hosted, pundir-mac]
    timeout-minutes: 40
    strategy:
      max-parallel: 1          # one runner: jobs one at a time, in matrix order
      matrix:
        include:
          - tag: iphone
            type: com.apple.CoreSimulator.SimDeviceType.iPhone-SE-3rd-generation
          - tag: ipad
            type: com.apple.CoreSimulator.SimDeviceType.iPad-Pro-13-inch-M5-12GB
    env:
      DERIVED: ${{ github.workspace }}/DerivedData      # inside the workspace
    defaults: { run: { shell: bash } }
    steps:
      - uses: actions/checkout@v7
      - name: Generate the Xcode project (pinned XcodeGen into ./.tools, the one approved download)
        run: |
          BIN="$(sh tools/install-xcodegen.sh)"
          "$BIN/xcodegen" generate --spec project.yml
      - name: Create this job's simulator
        id: sim
        run: |
          RT="$(python3 - <<'PY'
          import json, re, subprocess
          d = json.loads(subprocess.check_output(["xcrun", "simctl", "list", "runtimes", "--json"]))
          rts = sorted([r for r in d["runtimes"] if r.get("isAvailable") and r["name"].startswith("iOS")],
                       key=lambda r: [int(x) for x in re.findall(r"\d+", r["version"])], reverse=True)
          print(rts[0]["identifier"] if rts else "")
          PY
          )"
          id="$(xcrun simctl create "am-ci-${{ matrix.tag }}-${{ github.run_id }}" "${{ matrix.type }}" "$RT")"
          echo "id=$id" >> "$GITHUB_OUTPUT"
      # build-for-testing and test-without-building with -destination "id=${{ steps.sim.outputs.id }}"
      # and -derivedDataPath "$DERIVED", as in ci.yml (no sudo, no xcode-select: the Mac's Xcode is used)
      - name: Delete this job's simulator only
        if: always() && steps.sim.outputs.id != ''
        run: |
          xcrun simctl shutdown "${{ steps.sim.outputs.id }}" > /dev/null 2>&1 || true
          xcrun simctl delete "${{ steps.sim.outputs.id }}" || true
```
- Never `pkill -f xcodebuild` on the Mac (it would stop the owner's own builds); bound a test run with `perl -e 'alarm shift; exec @ARGV' <seconds> xcodebuild ...` instead.
- Print nothing about the machine: no hostname, whoami, env, home folder. After the first job, read the log's "Set up job" lines: runner name and machine name must both read am-mac.
- How the Mac differs from ci.yml's image: the Mac has Xcode 27.3 (27C47) and the iOS 27.3 runtime only; ci.yml selects Xcode_27.2.app when the image has it and picks its simulators on that image's runtimes. So a result that differs between the Mac and GitHub's runners may come from the Xcode or iOS version, or from the hardware (the Mac is not loaded by other jobs); explain it, do not average it.
- Mac run 50120085353 (commit 5fe4869, 4 jobs one at a time, about 1 minute in all): every build stopped at once with `error: cannot execute tool 'metal' due to missing Metal Toolchain; use: xcodebuild -downloadComponent MetalToolchain`. The Mac's Xcode 27.3 lacks the Metal Toolchain component, which the app's build needs (it compiles Metal shaders). Installing it is a download into Xcode outside the workspace, so it was not done: the owner decides. Each job made its own am-ci- simulator and deleted it (4 created, 4 deleted, logged). Runner name and machine name read am-mac in the log. No further jobs were sent to the Mac.
- For the recipe: until the Metal Toolchain is installed on the Mac (by the owner, `xcodebuild -downloadComponent MetalToolchain`), no build of this app can run there.

