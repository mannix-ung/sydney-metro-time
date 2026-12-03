select s.station, COUNT(DISTINCT f.service_date) as num_days,
    COUNT(*) as num_arrivals, ROUND(AVG(ABS(arrival_delay) <= 60) * 100, 1) as percentage_ontime,
    ROUND(AVG(arrival_delay > 60) * 100, 1) as percentage_late,
    ROUND(AVG(arrival_delay < -60) * 100, 1) as percentage_early,
    ROUND(AVG(arrival_delay)) as delay_sec
from final_arrivals as f
join dates d on f.service_date = d.service_date
join stops s on f.stop_id = s.stop_id
where d.has_data = 1
group by s.station
order by percentage_ontime