USE weather_dw;

-- A. Average temperature and humidity by city.
SELECT 'CITY WEATHER SUMMARY' AS report, city,
       ROUND(AVG(temperature_c), 2) AS avg_temperature_c,
       ROUND(AVG(humidity_pct), 2) AS avg_humidity_pct,
       ROUND(AVG(wind_speed_ms), 2) AS avg_wind_ms,
       COUNT(*) AS observations
FROM weather_clean
GROUP BY city
ORDER BY avg_temperature_c DESC;

-- B. Daily mean temperature by city.
DROP TABLE IF EXISTS weather_daily;
CREATE TABLE weather_daily STORED AS ORC AS
SELECT city, obs_date,
       ROUND(AVG(temperature_c), 2) AS avg_temperature_c,
       ROUND(AVG(precipitation_mm), 2) AS total_precipitation_mm,
       COUNT(*) AS observations
FROM weather_clean
GROUP BY city, obs_date;

SELECT 'DAILY SUMMARY SAMPLE' AS report, *
FROM weather_daily ORDER BY city, obs_date LIMIT 15;

-- C. Monthly/city-style summary for the generated period.
SELECT 'CONDITION COUNTS' AS report, weather_condition, COUNT(*) AS observations
FROM weather_clean
GROUP BY weather_condition
ORDER BY observations DESC;

-- D. Warmest 5 city-days (simple ranking for report).
SELECT 'TOP 5 WARMEST CITY-DAYS' AS report, city, obs_date, avg_temperature_c
FROM weather_daily
ORDER BY avg_temperature_c DESC
LIMIT 5;
