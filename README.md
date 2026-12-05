# Stat 159 Final Project – Team 21: Berkeley Police Department Data

**Team:** Justin Kang, Joshua Sundjojo, Lance Li, Jiwoo Lee

## Motivation and research question

The Berkeley Police Department's 2024 Annual Report says its High Intensity
Traffic enforcement targets high-collision locations, but the report does not
test that claim against the city's own data. Enforcement also competes
with other police work: an officer answering a call is not making a traffic
stop. We use BPD's open data to check whether enforcement lines up with
crash risk and with police workload.

**Research question:** *Is Berkeley's traffic enforcement aligned with crash
risk and police workload in where, when and what it targets, and where are
the gaps?*

| Sub-question | Lead | Datasets |
|---|---|---|
| **Where:** do stops happen at the locations where collisions happen? | Lance Li | stops, collisions |
| **When:** does the hour × weekday pattern of stops match that of collisions? | Joshua Sundjojo | stops, collisions |
| **What:** do stops for a violation happen at the hours when crashes with the matching cause happen, and when do severe crashes occur? | Jiwoo Lee | stops, collisions |
| **Workload:** when does call volume peak, and do officer-initiated stops drop when calls are high? | Justin Kang | calls, stops |

All analyses cover January 2021 – April 2026, the period the three
datasets share.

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
