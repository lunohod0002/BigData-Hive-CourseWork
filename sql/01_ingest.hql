CREATE DATABASE IF NOT EXISTS weather_dw;
USE weather_dw;

DROP TABLE IF EXISTS weather_raw;
CREATE TABLE weather_raw (
  observation_id STRING,
  city STRING,
  observed_at STRING,
  temperature_c STRING,
  humidity_pct STRING,
  pressure_hpa STRING,
  wind_speed_ms STRING,
  precipitation_mm STRING,
  weather_condition STRING
)
ROW FORMAT DELIMITED FIELDS TERMINATED BY ','
STORED AS TEXTFILE;

LOAD DATA INPATH '/home/hadoop/data/raw/weather_observations.csv'
OVERWRITE INTO TABLE weather_raw;

SELECT 'RAW ROW COUNT' AS report, COUNT(*) AS rows_count FROM weather_raw;
SELECT 'RAW SAMPLE' AS report, * FROM weather_raw LIMIT 8;
SELECT 'RAW CITY DISTRIBUTION' AS report, city, COUNT(*) AS rows_count
FROM weather_raw GROUP BY city ORDER BY rows_count DESC;
