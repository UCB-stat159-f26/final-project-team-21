# Data

All data come from the Berkeley Police Department's
[BPD Transparency Hub](https://bpd-transparency-initiative-berkeleypd.hub.arcgis.com/search),
which is hosted on ArcGIS Online. Download everything with:

```bash
make data        # runs utils/download_data.R
```

## Files in `raw/`

| File | Hub dataset | How it is downloaded | Coverage |
|---|---|---|---|
| `stops_2020-10_to_2023-12.csv` | Berkeley PD - Stop Data (October 1, 2020 – December 31, 2023) | CSV item `35cc0ccb17ba400b93cba5db5a37b140` | Oct 2020 – Dec 2023 |
| `stops_2024_to_current.csv` | Berkeley PD Stop Data (2024 - Current) | CSV item `078f7d987228453ca30cf7a99311d8de` | Jan 2024 – present |
| `calls_for_service_2019_to_current.csv` | Berkeley PD Calls for Service (2019 - Current) | CSV item `272dfb0d5c5144679368fb2f97422a35` (fallback: `callsforservice_csv` feature layer) | 2019 – present |
| `collisions_2011_to_current.csv` | Collision Data (2011 to Current) | `Collision_Data_(2011_to_Current)` feature layer | 2011 – present |
| `download_log.csv` | – | written by the script | when each file was downloaded, rows, size |

The Hub's "Stop Data (10/2020 - Current, Table)" layer stopped updating in
April 2023, so we use the two stop CSV files instead.

## Things to know before cleaning

- **Stop data has one row per person stopped**, not per stop (`PersonNum`).
  Count stops with distinct `LEA_RecordID`.
- **Stop data columns used most:** `DateTimeOfStop`, `TypeOfStop`
  (vehicle / pedestrian / bicycle), `RespToServiceCall`, `Latitude`,
  `Longitude`, `LocationDescription`, `PrimaryReasonForStop`,
  `TrafficViolation`, `ResultOfStop`.
- **Calls for service have no coordinates**, only `Block_Address` and
  `ZIP_Code`. Other columns: `Incident_Number`, `CreateDatetime`,
  `Call_Type`, `Source`, `Priority`, `Dispositions`.
- **Collisions have coordinates** (`longitude`, `latitude`, added from the
  layer's point geometry) plus `Accident_Location`, `Hour`, `Day_of_Week`,
  `PCF_Category`, `PCF_Description`, `Injury_Severity`.
- **Timestamps from feature layers are written in UTC** (ending in `Z`).
  Convert to `America/Los_Angeles` during cleaning, and check the result
  against the collision data's own `Hour` column.
- **The data change over time.** Records are added and revised, so results
  depend on the download date recorded in `download_log.csv`.

## `processed/`

Cleaned and trimmed tables written by the analysis notebooks, so later
notebooks read them instead of recomputing.
