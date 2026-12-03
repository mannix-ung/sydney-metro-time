select d.day_type, f.hour,
    COUNT(*) as num_arrivals, ROUND(AVG(ABS(arrival_delay) <= 60) * 100, 1) as percentage_ontime
from arrivals_dir as f
join dates d on f.service_date = d.service_date
where d.has_data = 1
group by d.day_type, f.hour
order by d.day_type, f.hour
