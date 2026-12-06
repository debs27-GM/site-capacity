# Backbone Mesh Capacity

A small capacity-management example: 10 sites (Jakarta, Depok, Bogor, Tangerang, Cisauk, Rangkas, Banten, Serang, Subang, Purwakarta) connected in a full mesh of 45 links, each 300 Gbps.

The web page (`index.html`) shows a network summary, a mesh graph colored by utilization, a watch list of the busiest links, and sortable tables for links and sites.

## Files

| File | What it is |
| --- | --- |
| `index.html` | The web page, published with GitHub Pages |
| `data/links.csv` | One row per link: `link_id, site_a, site_b, capacity_gbps, available_pct` |
| `data/sites.csv` | One row per site: `site, capacity_gbps, available_pct` |
| `data/Site Capacity.xlsx` | Excel version with formulas |
| `data/capacity_management.sql` | SQL script: tables, data and example queries |
| `data/capacity.db` | Ready-made SQLite database |

## Thresholds

- Green: below 70% used
- Amber: 70–79% used
- Red: 80% used or more

## Updating the numbers

Edit `available_pct` in `data/links.csv` or `data/sites.csv` (pencil icon on GitHub), then commit. The page picks up the new values within a minute or two.

Sample data for learning purposes.
