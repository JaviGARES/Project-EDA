--1. Which neighbourhoods in Barcelona have the highest average nightly price?

SELECT
  neighbourhood_cleansed AS neighbourhood,
  ROUND(AVG(price), 2) AS avg_price,
  COUNT(*) AS listings_count
FROM listings
GROUP BY neighbourhood
ORDER BY avg_price DESC
LIMIT 10;


--2. Which neighbourhoods generate the highest estimated monthly revenue?

WITH bookings AS (
  SELECT
    listing_id,
    COUNT(*) AS booked_days
  FROM calendar
  WHERE available = 0
  GROUP BY listing_id
)
SELECT
  l.neighbourhood_cleansed AS neighbourhood,
  ROUND(AVG(l.price * b.booked_days), 2) AS avg_est_revenue,
  COUNT(l.id) AS listings_count
FROM listings l
JOIN bookings b ON l.id = b.listing_id
GROUP BY l.neighbourhood_cleansed
ORDER BY avg_est_revenue DESC
LIMIT 10;


--3. What are the most common room types, and how do their prices compare?

SELECT
  room_type,
  COUNT(*) AS listings_count,
  ROUND(AVG(price), 2) AS avg_price
FROM listings
GROUP BY room_type
ORDER BY listings_count DESC;


--4. How does host “superhost” status impact occupancy rate and average price?

WITH occ AS (
  SELECT
    listing_id,
    SUM(CASE WHEN available = 0 THEN 1 ELSE 0 END) * 1.0 / COUNT(*) AS occupancy
  FROM calendar
  GROUP BY listing_id
)
SELECT
  l.host_is_superhost,
  ROUND(AVG(l.price), 2) AS avg_price,
  ROUND(AVG(o.occupancy), 3) AS avg_occupancy
FROM listings l
JOIN occ o ON l.id = o.listing_id
GROUP BY l.host_is_superhost;


--5. How concentrated is the market — what % of listings are managed by multi-property hosts?

SELECT
  ROUND(100.0 * SUM(CASE WHEN calculated_host_listings_count > 1 THEN 1 ELSE 0 END) / COUNT(*), 2) AS pct_multi_property,
  ROUND(100.0 * SUM(CASE WHEN calculated_host_listings_count >= 10 THEN 1 ELSE 0 END) / COUNT(*), 2) AS pct_10plus_hosts
FROM listings;


--6. How do review scores differ across neighbourhoods and room types?

SELECT
  neighbourhood_cleansed AS neighbourhood,
  room_type,
  ROUND(AVG(review_scores_rating), 2) AS avg_rating,
  COUNT(*) AS listings_count
FROM listings
WHERE review_scores_rating IS NOT NULL
GROUP BY neighbourhood_cleansed, room_type
HAVING COUNT(*) >= 10
ORDER BY avg_rating DESC;


--7. What percentage of listings have valid licenses?

SELECT
  ROUND(100.0 * SUM(CASE WHEN license = 1 THEN 1 ELSE 0 END) / COUNT(*), 2) AS pct_with_license
FROM listings;


--8. Are superhosts more likely to hold valid licenses?

SELECT
  host_is_superhost,
  ROUND(100.0 * SUM(CASE WHEN license = 1 THEN 1 ELSE 0 END) / COUNT(*), 2) AS pct_with_license,
  COUNT(*) AS listings_count
FROM listings
GROUP BY host_is_superhost; 


--9. Are there seasonal trends in average price or availability?

WITH monthly AS (
  SELECT
    strftime('%Y-%m', date) AS year_month,
    SUM(CASE WHEN available = 0 THEN 1 ELSE 0 END) AS booked_days,
    COUNT(*) AS total_days
  FROM calendar
  GROUP BY strftime('%Y-%m', date)
)
SELECT
  year_month,
  ROUND(100.0 * booked_days / total_days, 2) AS occupancy_rate,
  ROUND(100.0 * (1.0 - booked_days * 1.0 / total_days), 2) AS availability_rate
FROM monthly
ORDER BY year_month;


--10. What is the relationship between minimum nights and booking frequency?

WITH listing_occ AS (
  SELECT
    l.id,
    l.minimum_nights,
    SUM(CASE WHEN c.available = 0 THEN 1 ELSE 0 END) * 1.0 / COUNT(*) AS occupancy
  FROM listings l
  JOIN calendar c ON l.id = c.listing_id
  GROUP BY l.id, l.minimum_nights
)
SELECT
  CASE
    WHEN minimum_nights <= 2 THEN '1–2'
    WHEN minimum_nights <= 7 THEN '3–7'
    WHEN minimum_nights <= 14 THEN '8–14'
    WHEN minimum_nights <= 30 THEN '15–30'
    ELSE '31+'
  END AS nights_range,
  ROUND(AVG(occupancy), 3) AS avg_occupancy,
  COUNT(*) AS listings_count
FROM listing_occ
GROUP BY nights_range
ORDER BY MIN(minimum_nights);