# SDTM-to-ADaM

ADaM datasets and report tables made in R from the SDTM data of a small, simulated clinical trial.

This is the daily work of a statistical programmer: turn SDTM data into analysis datasets that follow a written plan, then make the report
tables from those datasets.

This is the second part of [SDTM-error-sim](https://github.com/federico-pascutti/SDTM-error-sim). That project simulates the study and
builds its SDTM datasets. This one takes the clean version of those datasets and follows the next steps of the chain:

**SDTM → ADaM → tables**

The study, FICT-RHI-201, is a randomized, double-blind trial of FICT-001 10 mg against placebo in seasonal allergic rhinitis. 64
subjects were screened and 60 were randomized. Everything is fictional: the sponsor, the drug, the sites and the subjects.

Standards and tools: ADaM Implementation Guide 1.3, ADaM structure for occurrence data 1.1, XPT v5, R 4.5.2, admiral, xportr, cards, gt,
emmeans, diffdf, testthat and renv.

## Datasets

| Dataset | Content | Records |
|---|---|---|
| ADSL | Subjects: treatment, dates, populations, disposition, baseline values | 64 |
| ADTNSS | Total Nasal Symptom Score (TNSS) and its four symptoms, by visit | 1205 |
| ADVS | Vital signs by visit | 956 |
| ADAE | Adverse events | 89 |
| ADEX | Treatment duration, tablets taken and compliance | 180 |

The rules and their sources are in the [statistical analysis plan](docs/sap.md), and the variables in
[spec/adam_spec.csv](spec/adam_spec.csv). The [reviewer's guide](docs/adrg.md) is a short introduction to the datasets.

## Tables

Each table is saved as HTML, as RTF, and as a CSV file with the results before rounding. Every table is made from ADaM only; a test fails
if a table program uses another way to read data.

| Table | Title |
|---|---|
| 14.1.1 | Subject disposition |
| 14.1.2 | Demographic and baseline characteristics |
| 14.1.3 | Exposure and compliance |
| 14.2.1 | Change from baseline in TNSS at Week 4: ANCOVA |
| 14.2.2 | Sensitivity analysis: early termination value for missing Week 4 |
| 14.2.3 | TNSS total and individual symptoms by visit |
| 14.3.1.1 | Overview of treatment-emergent adverse events |
| 14.3.1.2 | Treatment-emergent adverse events by system organ class and preferred term |
| 14.3.1.3 | Treatment-emergent adverse events by maximum severity and by relationship |
| 14.3.5 | Vital signs by visit |

## Result of the main analysis

Change from baseline in TNSS (0 to 12, lower is better) at Week 4. ANCOVA with treatment, baseline TNSS and site.

| Analysis | Subjects | FICT-001 minus placebo (SE) | 95 % CI | p-value |
|---|---|---|---|---|
| Main: observed Week 4 values (14.2.1) | 58 | -0.9 (0.36) | -1.7 to -0.2 | 0.0114 |
| Sensitivity: early termination value for 2 subjects without Week 4 (14.2.2) | 60 | -0.8 (0.35) | -1.5 to -0.1 | 0.0211 |

**The data are simulated, and the analysis method was chosen after the data had been seen.** These numbers show how the analysis is
done. They are not evidence about any drug.

## Quality control

- **Second programming.** ADSL was programmed twice: with admiral (`R/adsl.R`), and with base R and haven (`qc/qc_adsl.R`), from the
  specification and without seeing the first program. The comparison with diffdf has no differences. It was a separate session, not a
  second person. The [QC log](docs/qc_log.md) has the details.
- **ANCOVA.** The tests calculate it again with matrix algebra in base R and compare the results.
- **Conformance.** The datasets are checked against the specification with xportr, and tests cite rules of the ADaM Implementation Guide.
  This is [not an official validation](docs/adam_conformance.md).

## How to run

You need Linux, R 4.5 and the package renv. The packages come from a dated repository, almost all as binaries for Ubuntu 26.04
([details](docs/environment.md)); on another system, change the repository in `.Rprofile`. From the project folder:

```
Rscript -e 'renv::restore()'
Rscript run_all.R
Rscript -e 'testthat::test_dir("tests/testthat")'
```

`run_all.R` makes the datasets and the tables from `data/sdtm/`, one program at a time, in about 2 minutes.

An XPT file holds its creation date, so git shows the datasets as changed after each run. To compare the content with another copy
of the project:

```
Rscript scripts/compare_outputs.R <other copy>
```

**On WSL 1**, GNU tar 1.35 fails with "Cannot open: Function not implemented" when packages are installed. `.Rprofile` detects WSL 1 and
uses the tar of R instead, so nothing has to be done. Packages are installed one at a time, to use little memory.

## Repository map

| Path | Content |
|---|---|
| `data/sdtm/` | Input: frozen copy of the SDTM datasets, with a manifest ([where they come from](docs/provenance.md)) |
| `data/adam/` | ADaM datasets (XPT v5) |
| `docs/` | Analysis plan, reviewer's guide, QC log, conformance checks, provenance, R environment |
| `spec/` | Specification of datasets, variables and parameters; table shells |
| `R/` | Programs of the datasets; `R/tables/` has those of the tables |
| `qc/` | Second program of ADSL, comparison and conformance checks |
| `output/` | Tables (`output/tables/`) and their results as data (`output/ard/`) |
| `tests/` | Tests |
| `data-raw/`, `scripts/` | Import and check of the input; check of the R packages; comparison of two copies |
| `run_all.R` | Runs everything in order |

## Limits

- The data are simulated, with one small study and few irregular cases.
- Adverse events are coded with an invented dictionary, in which every term starts with "FAKE". MedDRA is not used.
- There is no Define-XML.
- This is not a validated GxP environment.
- Only ADSL has a second programming. The other datasets are covered by tests.
- The CDISC ADaM conformance rules were not applied: CORE 1.0.0 has no ADaM rules.
- There are no listings, narratives or figures.

## License

[MIT](LICENSE)

## Author

Federico Pascutti

Bachelor's degree in Biotechnology and PhD candidate in molecular biology, moving into clinical data management.

https://www.linkedin.com/in/federico-pascutti
