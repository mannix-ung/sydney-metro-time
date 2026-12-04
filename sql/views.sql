
-- Removes delays over an hour and rows with no time
DROP VIEW IF EXISTS clean_arrivals;
CREATE VIEW clean_arrivals AS
SELECT a.* FROM arrivals a
where ABS(arrival_delay) <= 3600 and (arrival_time IS NOT NULL OR departure_time IS NOT NULL);

-- Trips matched to the wrong timetable slot (shifted by one headway)
DROP VIEW IF EXISTS shifted_arrivals;
CREATE VIEW shifted_arrivals AS
SELECT service_date, trip_id, AVG(arrival_delay) as mean_delay,
(AVG(arrival_delay * arrival_delay) - AVG(arrival_delay) * AVG(arrival_delay)) * (COUNT(*) * 1.0) / (COUNT(*) - 1) as variance
FROM clean_arrivals
group by service_date, trip_id
Having variance < 3600 and ABS(mean_delay) BETWEEN 150 and 300;

-- Final arrivals: clean arrivals minus shifted trips
DROP VIEW IF EXISTS final_arrivals;
CREATE VIEW final_arrivals AS
SELECT c.*
FROM clean_arrivals c
LEFT JOIN shifted_arrivals s ON c.service_date = s.service_date AND c.trip_id = s.trip_id
WHERE s.trip_id IS NULL;

-- View that finds direction
DROP VIEW IF EXISTS arrivals_dir;
CREATE VIEW arrivals_dir AS
WITH trips AS (
    select f.*, s.station, FIRST_VALUE(s.station) 
    OVER (PARTITION by f.service_date, f.trip_id
        ORDER BY f.stop_sequence DESC) as destination
from final_arrivals as f
join stops s on f.stop_id = s.stop_id
)

SELECT *,
       CASE destination
           WHEN 'Chatswood' THEN 'To Chatswood'
           WHEN 'Tallawong' THEN 'To Tallawong'
           ELSE 'Short trip'
       END AS direction
FROM trips;

-- View shows day quality
DROP VIEW IF EXISTS day_quality;
CREATE VIEW day_quality AS
SELECT service_date,
       AVG(arrival_delay) AS avg_delay,
       ABS(AVG(arrival_delay)) > 90 AS data_issue
FROM final_arrivals
GROUP BY service_date; 