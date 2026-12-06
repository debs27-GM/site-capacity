-- Capacity management example (SQLite / works with minor changes in PostgreSQL & MySQL)

-- 1. TABLES ---------------------------------------------------------------
DROP VIEW IF EXISTS v_link_usage;
DROP TABLE IF EXISTS links;
DROP TABLE IF EXISTS sites;

CREATE TABLE sites (
  site_name      TEXT PRIMARY KEY,
  capacity_gbps  INTEGER NOT NULL,
  available_pct  REAL    NOT NULL   -- e.g. 60 = 60% free
);

CREATE TABLE links (
  link_id        TEXT PRIMARY KEY,
  site_a         TEXT NOT NULL REFERENCES sites(site_name),
  site_b         TEXT NOT NULL REFERENCES sites(site_name),
  capacity_gbps  INTEGER NOT NULL,
  available_pct  REAL    NOT NULL
);

-- 2. DATA -----------------------------------------------------------------
INSERT INTO sites VALUES
  ('Jakarta', 300, 60),
  ('Depok', 300, 45),
  ('Bogor', 300, 55),
  ('Tangerang', 300, 70),
  ('Cisauk', 300, 35),
  ('Rangkas', 300, 37),
  ('Banten', 300, 40),
  ('Serang', 300, 62),
  ('Subang', 300, 72),
  ('Purwakarta', 300, 74);

INSERT INTO links VALUES
  ('L01', 'Jakarta', 'Depok', 300, 44),
  ('L02', 'Jakarta', 'Bogor', 300, 50),
  ('L03', 'Jakarta', 'Tangerang', 300, 55),
  ('L04', 'Jakarta', 'Cisauk', 300, 27),
  ('L05', 'Jakarta', 'Rangkas', 300, 33),
  ('L06', 'Jakarta', 'Banten', 300, 60),
  ('L07', 'Jakarta', 'Serang', 300, 40),
  ('L08', 'Jakarta', 'Subang', 300, 40),
  ('L09', 'Jakarta', 'Purwakarta', 300, 52),
  ('L10', 'Depok', 'Bogor', 300, 51),
  ('L11', 'Depok', 'Tangerang', 300, 60),
  ('L12', 'Depok', 'Cisauk', 300, 16),
  ('L13', 'Depok', 'Rangkas', 300, 49),
  ('L14', 'Depok', 'Banten', 300, 19),
  ('L15', 'Depok', 'Serang', 300, 60),
  ('L16', 'Depok', 'Subang', 300, 65),
  ('L17', 'Depok', 'Purwakarta', 300, 60),
  ('L18', 'Bogor', 'Tangerang', 300, 34),
  ('L19', 'Bogor', 'Cisauk', 300, 17),
  ('L20', 'Bogor', 'Rangkas', 300, 50),
  ('L21', 'Bogor', 'Banten', 300, 17),
  ('L22', 'Bogor', 'Serang', 300, 50),
  ('L23', 'Bogor', 'Subang', 300, 54),
  ('L24', 'Bogor', 'Purwakarta', 300, 67),
  ('L25', 'Tangerang', 'Cisauk', 300, 19),
  ('L26', 'Tangerang', 'Rangkas', 300, 30),
  ('L27', 'Tangerang', 'Banten', 300, 30),
  ('L28', 'Tangerang', 'Serang', 300, 60),
  ('L29', 'Tangerang', 'Subang', 300, 63),
  ('L30', 'Tangerang', 'Purwakarta', 300, 65),
  ('L31', 'Cisauk', 'Rangkas', 300, 53),
  ('L32', 'Cisauk', 'Banten', 300, 50),
  ('L33', 'Cisauk', 'Serang', 300, 55),
  ('L34', 'Cisauk', 'Subang', 300, 57),
  ('L35', 'Cisauk', 'Purwakarta', 300, 55),
  ('L36', 'Rangkas', 'Banten', 300, 60),
  ('L37', 'Rangkas', 'Serang', 300, 59),
  ('L38', 'Rangkas', 'Subang', 300, 68),
  ('L39', 'Rangkas', 'Purwakarta', 300, 58),
  ('L40', 'Banten', 'Serang', 300, 44),
  ('L41', 'Banten', 'Subang', 300, 60),
  ('L42', 'Banten', 'Purwakarta', 300, 55),
  ('L43', 'Serang', 'Subang', 300, 58),
  ('L44', 'Serang', 'Purwakarta', 300, 61),
  ('L45', 'Subang', 'Purwakarta', 300, 63);

-- 3. VIEW: calculate used capacity once, reuse everywhere ----------------
CREATE VIEW v_link_usage AS
SELECT link_id,
       site_a,
       site_b,
       capacity_gbps,
       capacity_gbps * available_pct / 100.0          AS available_gbps,
       capacity_gbps * (100 - available_pct) / 100.0  AS used_gbps,
       100 - available_pct                            AS used_pct
FROM links;

-- 4. QUERIES --------------------------------------------------------------

-- Q1. Links that need attention (used >= 80%)
SELECT link_id, site_a, site_b, used_gbps, used_pct
FROM v_link_usage
WHERE used_pct >= 80
ORDER BY used_pct DESC;

-- Q2. Top 5 busiest links
SELECT link_id, site_a || ' - ' || site_b AS link, used_pct
FROM v_link_usage
ORDER BY used_pct DESC
LIMIT 5;

-- Q3. Per-site view: each link counts for BOTH its ends (UNION ALL)
WITH site_links AS (
  SELECT site_a AS site, link_id, used_gbps, used_pct, capacity_gbps FROM v_link_usage
  UNION ALL
  SELECT site_b AS site, link_id, used_gbps, used_pct, capacity_gbps FROM v_link_usage
)
SELECT site,
       COUNT(*)                                  AS links,
       SUM(capacity_gbps)                        AS total_capacity_gbps,
       ROUND(SUM(used_gbps), 0)                  AS total_used_gbps,
       ROUND(AVG(used_pct), 1)                   AS avg_used_pct,
       MAX(used_pct)                             AS worst_link_pct,
       SUM(CASE WHEN used_pct >= 80 THEN 1 ELSE 0 END) AS links_over_80
FROM site_links
GROUP BY site
ORDER BY avg_used_pct DESC;

-- Q4. Headroom: how many Gbps can still be added before each link hits 80%
SELECT link_id, site_a, site_b, used_pct,
       ROUND(capacity_gbps * 0.80 - used_gbps, 0) AS headroom_to_80pct_gbps
FROM v_link_usage
ORDER BY headroom_to_80pct_gbps
LIMIT 10;

-- Q5. Whole network summary
SELECT COUNT(*)                         AS links,
       SUM(capacity_gbps)               AS total_capacity_gbps,
       ROUND(SUM(used_gbps), 0)         AS total_used_gbps,
       ROUND(100.0 * SUM(used_gbps) / SUM(capacity_gbps), 1) AS network_used_pct,
       SUM(CASE WHEN used_pct >= 80 THEN 1 ELSE 0 END)                        AS red_links,
       SUM(CASE WHEN used_pct >= 70 AND used_pct < 80 THEN 1 ELSE 0 END)      AS amber_links
FROM v_link_usage;
