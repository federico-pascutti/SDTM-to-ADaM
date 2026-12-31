# Input data and its origin

The input is the clean SDTM of the fictional study FICT-RHI-201, taken from the repository SDTM-error-sim at commit
`a498ecb35492a9f38e2fea74ba38cc28419cea54`. It is the study without seeded errors. All data are simulated.

`data/sdtm/` holds a frozen copy of the 11 XPT files. `data/sdtm/MANIFEST.csv` records the commit, SHA-256, number of records
and number of variables of each file. `R/read_sdtm.R` checks the SHA-256 every time a program reads a dataset.

## Why the files are copied

In SDTM-error-sim the datasets are not committed: they are built with `make sdtm`. Each XPT file holds its creation date, so
a rebuilt file never has the same SHA-256, even when the data are equal. A committed copy keeps the SHA-256 valid.

## Proof that the copy comes from that commit

The copied files were built on 2026-12-28, before commit `a498ecb` was made. To check that this commit gives the same data:

1. The commit was exported with `git archive` to a new folder, and the SDTM was rebuilt there with `make sdtm`.
2. `data-raw/compare_rebuild.R` compared both sets of files byte by byte, outside the four header fields that hold dates.

Result on 2026-12-31: no byte differs in any of the 11 files (`docs/rebuild_check.csv`).

## How to repeat it

```
git -C <SDTM-error-sim> archive --format=zip -o sdtm-rebuild.zip a498ecb
unzip -q sdtm-rebuild.zip -d sdtm-rebuild
cd sdtm-rebuild
uv sync --frozen
make sdtm
cd <SDTM-to-ADaM>
Rscript data-raw/compare_rebuild.R <sdtm-rebuild>/output/clean
```

On WSL 1, `uv sync` can fail with "Cannot allocate memory"; run it again.

`data-raw/import_sdtm.R` made the copy and the manifest. It refuses to run while `data/sdtm/` holds XPT files.
