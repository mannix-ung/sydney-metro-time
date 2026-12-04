WITH daily AS (
    SELECT f.service_date, d.weekday, d.day_type, COUNT(*) AS num_arrivals,
           ROUND(AVG(ABS(arrival_delay) <= 60) * 100, 1) AS pct_ontime,
           ROUND(AVG(arrival_delay > 60) * 100, 1) AS pct_late,
           ROUND(AVG(arrival_delay < -60) * 100, 1) AS pct_early,
           ROUND(AVG(arrival_delay)) AS avg_delay,
           q.data_issue
    from arrivals_dir as f
    JOIN dates d ON f.service_date = d.service_date
    JOIN day_quality q ON f.service_date = q.service_date
    WHERE d.has_data = 1
    GROUP BY f.service_date, q.data_issue
)
SELECT d.service_date, d.weekday, d.day_type, d.pct_ontime,
       d.pct_late, d.pct_early, d.avg_delay, d.data_issue, 
       RANK() OVER (ORDER BY d.pct_ontime) AS worst_rank,
       ROUND(AVG(CASE WHEN d.data_issue = 0 THEN d.pct_ontime END) OVER (ORDER BY d.service_date
             ROWS BETWEEN 6 PRECEDING AND CURRENT ROW), 1) AS rolling_7day
FROM daily AS d
ORDER BY d.service_date
