USE weather_dw;

-- 1. Parse string columns and convert invalid numeric strings to NULL.
DROP TABLE IF EXISTS weather_parsed;
CREATE TABLE weather_parsed STORED AS ORC AS
SELECT observation_id, city,
       CAST(observed_at AS TIMESTAMP) AS observed_at,
       CAST(temperature_c AS DOUBLE) AS temperature_c,
       CAST(humidity_pct AS DOUBLE) AS humidity_pct,
       CAST(pressure_hpa AS DOUBLE) AS pressure_hpa,
       CAST(wind_speed_ms AS DOUBLE) AS wind_speed_ms,
       CAST(precipitation_mm AS DOUBLE) AS precipitation_mm,
       COALESCE(weather_condition, 'Unknown') AS weather_condition
FROM weather_raw
WHERE observed_at RLIKE '^[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}$';

SELECT 'PARSED ROWS (invalid timestamps excluded)' AS report, COUNT(*) AS rows_count FROM weather_parsed;
SELECT 'PARSED SAMPLE' AS report, * FROM weather_parsed LIMIT 8;

-- 2. Keep physically plausible measurements. Missing values are allowed and filled below.
DROP TABLE IF EXISTS weather_valid;
CREATE TABLE weather_valid STORED AS ORC AS
SELECT observation_id, city, observed_at,
       CASE WHEN temperature_c BETWEEN -60 AND 60 THEN temperature_c END AS temperature_c,
       CASE WHEN humidity_pct BETWEEN 0 AND 100 THEN humidity_pct END AS humidity_pct,
       CASE WHEN pressure_hpa BETWEEN 850 AND 1100 THEN pressure_hpa END AS pressure_hpa,
       CASE WHEN wind_speed_ms BETWEEN 0 AND 70 THEN wind_speed_ms END AS wind_speed_ms,
       CASE WHEN precipitation_mm BETWEEN 0 AND 500 THEN precipitation_mm END AS precipitation_mm,
       weather_condition
FROM weather_parsed;

SELECT 'VALID ROWS' AS report, COUNT(*) AS rows_count FROM weather_valid;
SELECT 'NULLS AFTER VALIDATION' AS report,
       SUM(CASE WHEN humidity_pct IS NULL THEN 1 ELSE 0 END) AS null_humidity,
       SUM(CASE WHEN wind_speed_ms IS NULL THEN 1 ELSE 0 END) AS null_wind
FROM weather_valid;

-- 3. Remove duplicate observation IDs; retain one row for each ID.
DROP TABLE IF EXISTS weather_dedup;
CREATE TABLE weather_dedup STORED AS ORC AS
SELECT observation_id, city, observed_at, temperature_c, humidity_pct,
       pressure_hpa, wind_speed_ms, precipitation_mm, weather_condition
FROM (
  SELECT v.*, ROW_NUMBER() OVER (PARTITION BY observation_id ORDER BY observed_at) AS rn
  FROM weather_valid v
) s
WHERE rn = 1;

SELECT 'DEDUP ROW COUNT' AS report, COUNT(*) AS rows_count FROM weather_dedup;

-- 4. Fill numeric gaps using the average for the same city.
DROP TABLE IF EXISTS weather_filled;
CREATE TABLE weather_filled STORED AS ORC AS
SELECT d.observation_id, d.city, d.observed_at,
       COALESCE(d.temperature_c, a.avg_temp) AS temperature_c,
       COALESCE(d.humidity_pct, a.avg_humidity) AS humidity_pct,
       COALESCE(d.pressure_hpa, a.avg_pressure) AS pressure_hpa,
       COALESCE(d.wind_speed_ms, a.avg_wind) AS wind_speed_ms,
       COALESCE(d.precipitation_mm, 0.0) AS precipitation_mm,
       COALESCE(d.weather_condition, 'Unknown') AS weather_condition
FROM weather_dedup d
JOIN (
  SELECT city, AVG(temperature_c) AS avg_temp, AVG(humidity_pct) AS avg_humidity,
         AVG(pressure_hpa) AS avg_pressure, AVG(wind_speed_ms) AS avg_wind
  FROM weather_dedup GROUP BY city
) a ON d.city = a.city;

-- 5. Final compact table, partitioned by observation date and stored as ORC.
DROP TABLE IF EXISTS weather_clean;
CREATE TABLE weather_clean (
  observation_id STRING,
  city STRING,
  observed_at TIMESTAMP,
  temperature_c DOUBLE,
  humidity_pct DOUBLE,
  pressure_hpa DOUBLE,
  wind_speed_ms DOUBLE,
  precipitation_mm DOUBLE,
  weather_condition STRING
)
PARTITIONED BY (obs_date STRING)
STORED AS ORC;

SET hive.exec.dynamic.partition=true;
SET hive.exec.dynamic.partition.mode=nonstrict;
INSERT OVERWRITE TABLE weather_clean PARTITION (obs_date)
SELECT observation_id, city, observed_at, temperature_c, humidity_pct,
       pressure_hpa, wind_speed_ms, precipitation_mm, weather_condition,
       FROM_UNIXTIME(UNIX_TIMESTAMP(observed_at), 'yyyy-MM-dd') AS obs_date
FROM weather_filled;

SELECT 'FINAL CLEAN ROW COUNT' AS report, COUNT(*) AS rows_count FROM weather_clean;
SELECT 'FINAL SAMPLE' AS report, * FROM weather_clean LIMIT 10;
