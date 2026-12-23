USE weather_dw;

SELECT 'RAW ROW COUNT' AS report, COUNT(*) AS rows_count FROM weather_raw;
SELECT 'PARSED ROW COUNT' AS report, COUNT(*) AS rows_count FROM weather_parsed;
SELECT 'DEDUPLICATED ROW COUNT' AS report, COUNT(*) AS rows_count FROM weather_dedup;
SELECT 'FINAL ROW COUNT' AS report, COUNT(*) AS rows_count FROM weather_clean;

SHOW PARTITIONS weather_clean;
