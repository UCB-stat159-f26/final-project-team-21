# Stat 159 Final Project – Team 21: Berkeley Police Department Data

**Team:** Justin Kang, Joshua Sundjojo, Lance Li, Jiwoo Lee

## Motivation and research question

*To be written once the team settles on the research question.*

## Data

Three datasets from the
[BPD Transparency Hub](https://bpd-transparency-initiative-berkeleypd.hub.arcgis.com/search):
Stop Data, Traffic Safety (collisions) and Calls for Service. Sources and
download dates are in [`data/README.md`](data/README.md).

## Repository layout

```
.
├── notebooks/          # analysis notebooks (01_..., 02_..., run in order)
├── utils/              # shared R functions, documented with comments
├── tests/              # testthat tests for the functions in utils/
├── data/raw/           # data as downloaded
├── data/processed/     # cleaned / intermediate tables
├── figures/            # saved figures
├── environment.yml     # conda environment
└── Makefile            # env, data, all, test
```

## Installation

Requires [conda](https://docs.conda.io/) (Miniforge recommended).

```bash
git clone https://github.com/UCB-stat159-f26/final-project-team-21.git
cd final-project-team-21
make env                  # creates (or updates) the bpd-final environment
conda activate bpd-final
```

## Getting the data

```bash
make data    # downloads the raw BPD datasets into data/raw/
```

See [`data/README.md`](data/README.md) for the sources and what each file
contains.

## Running the analysis

```bash
make all     # runs notebooks/*.ipynb in order, then main.ipynb
```

## Testing

```bash
make test    # runs the testthat files in tests/
```

## License

Code is BSD 3-Clause, text and figures CC BY 4.0, and derived data CC0,
following Stodden's Reproducible Research Standard. See [`LICENSE`](LICENSE).
