SELECT COUNT(*) AS num_arrivals,
       ROUND(AVG(ABS(arrival_delay) <= 60) * 100, 1) AS pct_within_1min,
       ROUND(AVG(ABS(arrival_delay) <= 300) * 100, 1) AS pct_within_5min,
       ROUND(AVG(arrival_delay > 60) * 100, 1) AS pct_late
FROM final_arrivals f
JOIN dates d ON f.service_date = d.service_date
JOIN day_quality q ON f.service_date = q.service_date
WHERE d.has_data = 1 AND q.data_issue = 0