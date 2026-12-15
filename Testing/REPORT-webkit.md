# Step 4 blind test: family "webkit" (Playwright WebKit sweep of the reader)

Status: in progress

- Family: webkit. Devices: none; Playwright WebKit on Linux (ubuntu-24.04 GitHub runner), modelling the reader at phone, Duo, fold and iPad sizes.
- `main` tested: 94e6b4282a4aaa40277f8a23270d40b3fd62df5e.
- Site copy: pundirp/artificialminds at b0ae0abc6aa3ebd22c55963685261a8dc32f68a4 (checked out in the job).
- Runs:
  - 1: 49464294998 on 94e6b42 (all jobs green). Its artifacts could not be downloaded here: the workspace's network proxy refuses the artifact storage host. Only the job logs' last lines were readable.
  - 2: (started next) the same sweep, plus a job that commits a small copy of the results to this branch under `Testing/webkit-data/` with [skip ci].

The verdict table follows once the first run is in.
