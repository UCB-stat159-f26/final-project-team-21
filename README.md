# Stat 159 Final Project – Team 21: Berkeley Police Department Data

[![Binder](https://mybinder.org/badge_logo.svg)](https://mybinder.org/v2/gh/UCB-stat159-f26/final-project-team-21/HEAD?urlpath=lab)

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

## Analysis

The notebooks in `notebooks/` run in order; each reads the files the
previous ones saved.

| Notebook | What it does |
|---|---|
| `01_clean.ipynb` (Lance) | Combines the two stop files into one row per stop, converts all timestamps to Berkeley local time and checks them, standardizes locations, violation codes and injury severity, restricts all data to Jan 2021 – Apr 2026 and writes `data/processed/` |
| `02_eda.ipynb` (Lance) | Overview of the cleaned data: completeness, monthly counts, hour and weekday profiles, map of stops and collisions |
| `03_where.ipynb` (Lance) | Counts enforcement stops and collisions on a grid of about 440 m cells, measures how concentrated each is, rank-correlates them overall and by year, maps each cell's share of stops against its share of collisions and lists collision hotspots with few stops (`data/processed/where_gaps.csv`) |
| `04_when` (Joshua) | Compares hour × weekday profiles of stops and collisions, with a permutation test of their difference |
| `05_what` (Jiwoo) | Matches stops and collisions by Vehicle Code section (e.g. unsafe speed) and compares their timing, including severe crashes |
| `06_workload.ipynb` (Justin) | Counts public calls for service (leaving out officer-initiated records, which include the stops themselves), enforcement stops and collisions in every hour, compares their daily rhythm, and models hourly stops against calls within the same weekday, hour and month (quasi-Poisson), with checks using urgent calls, the previous hour, days and single years. Asks whether workload explains the afternoon enforcement gap from `04_when` (`data/processed/workload_*.csv`) |
| `main.ipynb` | Narrative summary of the results, read from saved outputs |

**Main limits.** There is no traffic-volume data, so stops and collisions
both partly reflect how busy a place or hour is; alignment does not by
itself mean enforcement is effective. Calls have only block addresses, so
location work on calls is coarse. Injury coding changed in 2023, and the
collision data have no records between midnight and 1 a.m.

## Data

Three datasets from the
[BPD Transparency Hub](https://bpd-transparency-initiative-berkeleypd.hub.arcgis.com/search):
Stop Data, Traffic Safety (collisions) and Calls for Service. Sources and
download dates are in [`data/README.md`](data/README.md).

## Repository layout

```
.
├── main.ipynb          # main report: summarises the results (no analysis)
├── contributions.ipynb # author contributions and reflections
├── notebooks/          # analysis notebooks (01_..., 02_..., run in order)
├── utils/              # shared R functions, documented with comments
├── tests/              # testthat tests for the functions in utils/
├── data/raw/           # data as downloaded
├── data/processed/     # cleaned / intermediate tables
├── figures/            # saved figures
├── environment.yml     # conda environment (also used by Binder)
├── Makefile            # env, data, all, test
├── index.md            # website landing page
├── myst.yml            # website configuration (title, authors, contents)
└── .github/workflows/deploy.yml   # builds and publishes the website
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

## Website

The analysis is also published as a website, built from `index.md`,
`myst.yml` and the notebooks with [MyST](https://mystmd.org) and deployed to
GitHub Pages by `.github/workflows/deploy.yml` on every push to `main`:

<https://ucb-stat159-f26.github.io/final-project-team-21/>

Build it locally with `myst build --html` (output in `_build/html`, which
git ignores) or preview it with `myst start`, after `npm install -g mystmd`.

## Running it on Binder

Click the Binder badge above to open this repository in JupyterLab in your
browser, with R, the IR kernel and every package already installed from
`environment.yml`. The data are in the repository, so `make data` is not
needed. Open a notebook in `notebooks/` and choose *Run → Run All Cells*;
the notebooks read and write paths relative to their own folder, so they
run as they are. The first build after a new commit takes several minutes
while Binder builds the image; later visits start in seconds.

## Testing

```bash
make test    # runs the testthat files in tests/
```

## License

Code is BSD 3-Clause, text and figures CC BY 4.0, and derived data CC0,
following Stodden's Reproducible Research Standard. See [`LICENSE`](LICENSE).
