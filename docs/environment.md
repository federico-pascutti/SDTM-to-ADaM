# R environment

- R 4.5.2 on Ubuntu 26.04 (WSL 1).
- Packages: Posit Package Manager, snapshot of 2026-12-30. `renv.lock` records the version of all 101 packages.
- To rebuild it: `renv::restore()`, then `Rscript scripts/check_environment.R`.

## Installed from source: admiral 1.6.1

This section describes the machine on which the outputs of this repository were made. All packages were installed as binaries
except admiral. On 2026-12-31 the snapshot offered no binary of admiral 1.6.1 for R 4.5 on Ubuntu 26.04, only the source
package. It did offer one for R 4.6.

This does not change the results. admiral has no compiled code (`NeedsCompilation: no`), so no compiler or system library
takes part in the installation: R only processes the same R code on this machine. The version and the snapshot are fixed in
`renv.lock`. If a binary is published later, `renv::restore()` may use it, with the same version of the code.

SHA-256 of the source package used (`admiral_1.6.1.tar.gz`):
`fbad30c5433940960f83d11debf61a34ccb6c59842481b8da0a3facd5f33e1d1`
