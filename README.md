# Schemify package index

Listings for the Schemify store: plugins and themes. Authors add or update a listing by pull
request; Scouren reviews it, signs the index and publishes it with a copy of every file at
`store.scouren.com`. The Schemify app reads only that signed index.

The listing format, the checks and the author tools (`schemify plugin new / check / preview /
publish`) are described in the Schemify plugin docs: https://github.com/Scouren/Schemify-Plugins

How to add or update a listing, the image rules and the review policy: [CONTRIBUTING.md](CONTRIBUTING.md).
The pull-request checks are `check/check.py` (run it locally with `python3 check/check.py --base origin/main`).

## Signing

The `sign` workflow signs and publishes the index: run it from the Actions tab, or let it start on
the 1st and the 15th. It waits for the `sign` environment's reviewer. The key is that environment's
`STORE_KEY` secret, which only a job on `main` that the reviewer approved can read. Read what is on
`main` before approving: approving signs it. The signer is a release asset pinned by sha256 in
`.github/workflows/sign.yml`; Scouren builds it with `tools/signer` from Schemify.
