---
title: "Berkeley Traffic Enforcement: Where, When and What"
subtitle: UC Berkeley Stat 159/259, Fall 2026, Team 21
---

[![Binder](https://mybinder.org/badge_logo.svg)](https://mybinder.org/v2/gh/UCB-stat159-f26/final-project-team-21/HEAD?urlpath=lab)

**Team:** Justin Kang, Joshua Sundjojo, Lance Li, Jiwoo Lee

## Research question

The Berkeley Police Department's 2024 Annual Report says its High Intensity
Traffic enforcement targets high-collision locations, but the report does not
test that claim against the city's own data. Enforcement also competes with
other police work: an officer answering a call is not making a traffic stop.
We use BPD's open data (stops, collisions and calls for service) to ask:

> *Is Berkeley's traffic enforcement aligned with crash risk and police
> workload in where, when and what it targets, and where are the gaps?*

| Sub-question | Lead |
|---|---|
| **Where:** do stops happen at the locations where collisions happen? | Lance Li |
| **When:** does the hour × weekday pattern of stops match that of collisions? | Joshua Sundjojo |
| **What:** do stops for a violation happen at the hours when crashes with the matching cause happen? | Jiwoo Lee |
| **Workload:** when does call volume peak, and do officer-initiated stops drop when calls are high? | Justin Kang |

All analyses cover January 2021 – April 2026, the period the three datasets
share.

## How this site is organized

- **[Main report](main.ipynb)** summarises the results of all four
  sub-questions and discusses what they mean. Start here.
- **Analysis notebooks** (left sidebar) run in order. Each reads the files
  the previous ones saved:
  [01 Clean](notebooks/01_clean.ipynb) prepares the data,
  [02 Overview](notebooks/02_eda.ipynb) describes it, and the later
  notebooks each answer one sub-question, starting with
  [03 Where](notebooks/03_where.ipynb).
- **Data sources** describes the three BPD datasets and when they were
  downloaded.
- **[Contributions](contributions.ipynb)** describes what each team member
  did and their reflections.

## Run it yourself

Click the **Binder** badge above to open the repository in JupyterLab in your
browser, with R and every package already installed. Open a notebook in
`notebooks/` and choose *Run → Run All Cells*. The data are in the
repository, so nothing else needs to be downloaded.

To run it on your own computer, see the
[README](https://github.com/UCB-stat159-f26/final-project-team-21#readme).
