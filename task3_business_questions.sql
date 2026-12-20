SELECT 'shipments' AS table_name, COUNT(*) FROM shipments
UNION ALL SELECT 'drivers', COUNT(*) FROM drivers
UNION ALL SELECT 'customers', COUNT(*) FROM customers
UNION ALL SELECT 'vehicles', COUNT(*) FROM vehicles
UNION ALL SELECT 'routes', COUNT(*) FROM routes;

SELECT column_name, data_type
FROM information_schema.columns
WHERE table_name = 'shipments'
ORDER BY ordinal_position;

ALTER TABLE shipments ADD PRIMARY KEY (shipment_id);
ALTER TABLE drivers   ADD PRIMARY KEY (driver_id);
ALTER TABLE customers ADD PRIMARY KEY (customer_id);
ALTER TABLE vehicles  ADD PRIMARY KEY (vehicle_id);
ALTER TABLE routes    ADD PRIMARY KEY (route_id);

ALTER TABLE shipments ADD FOREIGN KEY (driver_id)   REFERENCES drivers (driver_id);
ALTER TABLE shipments ADD FOREIGN KEY (customer_id) REFERENCES customers (customer_id);
ALTER TABLE shipments ADD FOREIGN KEY (vehicle_id)  REFERENCES vehicles (vehicle_id);
ALTER TABLE shipments ADD FOREIGN KEY (route_id)    REFERENCES routes (route_id);

CREATE OR REPLACE VIEW delivered_trips AS
SELECT *,
       delivery_datetime > promised_delivery_datetime AS is_late
FROM shipments
WHERE delivery_status = 'Delivered'
  AND delivery_datetime IS NOT NULL;

SELECT COUNT(*) FROM delivered_trips;

-- Q1: On-time vs late, 2024 vs 2025
-- Answer: 79.6% on time, 20.4% late (2,870 of 14,037). About 1 in 5 trips is late.
-- 2025 (20.5% late) was no better than 2024 (20.4%), even with 32% more deliveries.


SELECT EXTRACT(YEAR FROM order_date) AS year,
       COUNT(*) AS delivered,
       SUM(CASE WHEN is_late THEN 1 ELSE 0 END) AS late,
       ROUND(100.0 * AVG(CASE WHEN is_late THEN 1 ELSE 0 END), 1) AS late_pct,
       ROUND(100.0 * AVG(CASE WHEN is_late THEN 0 ELSE 1 END), 1) AS on_time_pct
FROM delivered_trips
GROUP BY ROLLUP (EXTRACT(YEAR FROM order_date))
ORDER BY year;

-- Q2: Which priority type is late most often?
-- Answer: Express is late most often: 37.6% (1,375 of 3,659). Standard 14.6%, Same Day 11.4%.
-- The service customers pay more for is the least reliable. Express promises may be too tight.
SELECT priority,
       COUNT(*) AS delivered,
       SUM(CASE WHEN is_late THEN 1 ELSE 0 END) AS late,
       ROUND(100.0 * AVG(CASE WHEN is_late THEN 1 ELSE 0 END), 1) AS late_pct
FROM delivered_trips
GROUP BY priority
ORDER BY late_pct DESC;

-- Q3: Which 5 routes are late most often?
-- Answer:  Worst routes: Lagos to Port Harcourt 62.9% late, Lagos to Kano 57.8%, Lagos to Warri 43.9%,
-- Lagos to Abuja 43.8%, Abuja to Port Harcourt 36.2%. 4 of the 5 start in Lagos, and all are long trips.
-- The average is 20.4%, so these routes need longer promised times or better planning.
SELECT origin_city || ' to ' || destination_city AS route,
       COUNT(*) AS delivered,
       SUM(CASE WHEN is_late THEN 1 ELSE 0 END) AS late,
       ROUND(100.0 * AVG(CASE WHEN is_late THEN 1 ELSE 0 END), 1) AS late_pct
FROM delivered_trips
GROUP BY origin_city, destination_city
HAVING COUNT(*) >= 50
ORDER BY late_pct DESC
LIMIT 5;

-- Q4: Does weather at pickup change the late %?
-- Answer: Bad weather makes us late much more often. Flooding 53.7% late, Heavy Rain 34.7%,
-- Harmattan Haze 24.0%, Rain 22.4%, Clear only 15.9%. Flooding is 3x worse than clear days.
-- Promised times should allow extra time in the rainy season.
SELECT COALESCE(weather_at_pickup, 'Not recorded') AS weather,
       COUNT(*) AS delivered,
       SUM(CASE WHEN is_late THEN 1 ELSE 0 END) AS late,
       ROUND(100.0 * AVG(CASE WHEN is_late THEN 1 ELSE 0 END), 1) AS late_pct
FROM delivered_trips
GROUP BY weather_at_pickup
ORDER BY late_pct DESC;

-- Q5: Top 5 and bottom 5 drivers by on-time %, with at least 50 trips
-- Answer: Best 5 drivers are on time 98.5% to 98.9% (Wale Okoro DRV-0005 is top at 98.9%).
-- Worst 5 are on time only 61.9% to 64.5% (Femi Ojo DRV-0049 is lowest at 61.9%).
-- Caution: the worst drivers may be doing harder routes. Check their routes before judging them.
SELECT t.driver_id,
       d.full_name,
       COUNT(*) AS delivered,
       ROUND(100.0 * AVG(CASE WHEN t.is_late THEN 0 ELSE 1 END), 1) AS on_time_pct
FROM delivered_trips t
JOIN drivers d ON t.driver_id = d.driver_id
GROUP BY t.driver_id, d.full_name
HAVING COUNT(*) >= 50
ORDER BY on_time_pct ASC
LIMIT 5;

-- Q6: Revenue per year, and which industry pays us the most?
-- Answer:(excluding cancelled) grew from N3.28bn in 2024 to N3.75bn in 2025 (+14.4%).
-- But shipments grew faster (+34.1%), so average revenue per shipment fell from N526,575 to N449,049 (-14.7%).
SELECT EXTRACT(YEAR FROM order_date) AS year,
       COUNT(*) AS shipments,
       ROUND(SUM(shipping_cost)::numeric, 0) AS revenue
FROM shipments
WHERE delivery_status <> 'Cancelled'
GROUP BY ROLLUP (EXTRACT(YEAR FROM order_date))
ORDER BY year;

-- Q6b: which industry pays us the most?
-- Answer: E-commerce pays the most: N1.34bn (19.1%). Then Fashion & Textiles 16.8%, FMCG 16.3%.
-- Pharmaceuticals pays the least: 9.9%. No industry is above 20%, so revenue is well spread.
SELECT c.industry,
       COUNT(*) AS shipments,
       ROUND(SUM(s.shipping_cost)::numeric, 0) AS revenue,
       ROUND(100.0 * SUM(s.shipping_cost)::numeric
             / SUM(SUM(s.shipping_cost)::numeric) OVER (), 1) AS revenue_pct
FROM shipments s
JOIN customers c ON s.customer_id = c.customer_id
WHERE s.delivery_status <> 'Cancelled'
GROUP BY c.industry
ORDER BY revenue DESC;

-- Q7: Average rating for late vs on-time trips
-- Answer: On-time trips are rated 4.26 out of 5, late trips only 3.00.
-- Being late costs about 1.3 stars, so lateness directly hurts customer happiness.
SELECT CASE WHEN is_late THEN 'Late' ELSE 'On time' END AS arrival,
       COUNT(*) AS delivered,
       COUNT(customer_rating) AS rated,
       ROUND(AVG(customer_rating)::numeric, 2) AS avg_rating
FROM delivered_trips
GROUP BY is_late;

-- Q8: Which cargo type is cancelled or returned most often?
-- Answer: -- Answer: Fragile is lost most often (5.1%), then Electronics 4.9%. Hazardous is lowest (4.2%).
-- The gap is small (overall 4.6%, 693 of 15,000), so cargo type is not a big reason for cancellations or returns.
SELECT cargo_type,
       COUNT(*) AS shipments,
       SUM(CASE WHEN delivery_status = 'Cancelled' THEN 1 ELSE 0 END) AS cancelled,
       SUM(CASE WHEN delivery_status = 'Returned' THEN 1 ELSE 0 END) AS returned,
       ROUND(100.0 * AVG(CASE WHEN delivery_status IN ('Cancelled', 'Returned') THEN 1 ELSE 0 END), 1) AS lost_pct
FROM shipments
GROUP BY cargo_type
ORDER BY lost_pct DESC;