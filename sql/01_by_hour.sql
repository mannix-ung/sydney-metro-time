select hour, COUNT(*) as num_arrivals, ROUND(AVG(ABS(arrival_delay) <= 60) * 100, 1) as percentage_ontime,
       ROUND(AVG(arrival_delay > 60) * 100, 1) as percentage_late,
       ROUND(AVG(arrival_delay < -60) * 100, 1) as percentage_early,
       ROUND(AVG(arrival_delay)) as delay_sec
from final_arrivals as f
join dates d on f.service_date = d.service_date
JOIN day_quality q ON f.service_date = q.service_date
where d.has_data = 1 AND q.data_issue = 0
group by hour
order by hour