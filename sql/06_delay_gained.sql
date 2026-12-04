with segments as (SELECT service_date, trip_id, direction, stop_sequence, station,
       LAG(station) OVER (PARTITION BY service_date, trip_id
                          ORDER BY stop_sequence) AS prev_station,
       arrival_delay
         - LAG(arrival_delay) OVER (PARTITION BY service_date, trip_id
                                    ORDER BY stop_sequence) AS delay_gained
FROM arrivals_dir)

select f.station, f.direction, prev_station,
    COUNT(*) as num_segments, ROUND(AVG(delay_gained > 60) * 100, 2) as pct_gain_over_1,
    ROUND(AVG(delay_gained)) as delay_sec
from segments as f
join dates d on f.service_date = d.service_date
JOIN day_quality q ON f.service_date = q.service_date
where d.has_data = 1 and f.direction != 'Short trip' and prev_station is not null AND q.data_issue = 0
group by direction, prev_station, station
having count(*) >= 100
order by pct_gain_over_1 DESC