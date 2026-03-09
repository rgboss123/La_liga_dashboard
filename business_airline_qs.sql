ALTER TABLE revenue_transactions
ADD COLUMN origin_airport VARCHAR(20),
ADD COLUMN destination_airport VARCHAR(20),
ADD COLUMN flight_id VARCHAR(20);

Select * from revenue_transactions

UPDATE revenue_transactions r
SET flight_id = p.flight_id,
    origin_airport=p.origin_airport,
	destination_airport=p.destination_airport
FROM passengers p
WHERE r.PNR = p.passenger_id;
ALTER TABLE crew_assignments
ADD COLUMN origin_airport VARCHAR(20),
ADD COLUMN destination_airport VARCHAR(20);


UPDATE crew_assignments c
SET origin_airport=r.origin_airport,
	destination_airport=r.destination_airport
FROM flights r
WHERE c.flight_id = r.flight_id

select * from crew_assignments

1. Find total ticket revenue per month yearwise


SELECT EXTRACT(YEAR FROM p.travel_date::date) AS year,SUM(r.amount)/12 AS total_avg_monthly_revenue  from passengers p
 join revenue_transactions r
on r.PNR=p.passenger_id
where revenue_type = 'Ticket' 
group by year
order by year

2. Identify the top 10 routes by total revenue.

WITH route_revenue AS (
    SELECT
        CONCAT(p.origin_airport, '-', p.destination_airport) AS route,
        SUM(r.amount) AS total_revenue,
        DENSE_RANK() OVER (
            ORDER BY SUM(r.amount) DESC
        ) AS rnk
    FROM passengers p
    JOIN revenue_transactions r
        ON r.PNR = p.passenger_id
    GROUP BY
        CONCAT(p.origin_airport, '-', p.destination_airport)
)

SELECT
    route,
    total_revenue
FROM route_revenue
WHERE rnk <= 10
ORDER BY rnk, total_revenue DESC;

3. Calculate average ticket price by travel class across each route.

select origin_airport,destination_airport,
travel_class,round(avg(ticket_price),0) as Average_ticket_price from passengers
group by travel_class, origin_airport,destination_airport
order by round(avg(ticket_price),0) desc

4. Calculate the average delay time over the years

SELECT EXTRACT(YEAR FROM flight_date::date) AS YR,
ROUND(AVG(delay_minutes),0) AS average_delay_in_mins
FROM FLIGHT_DELAYS
GROUP BY YR
ORDER BY YR


5. Compute revenue split between tickets, meals, and baggage.

SELECT revenue_type,round(SUM(AMOUNT)/(select sum(amount) from revenue_transactions),4)*100 AS Total_revenue_percentage FROM revenue_transactions
GROUP BY revenue_type
order by Total_revenue_percentage desc

6. Find top 5 airports generating highest ancillary revenue.


SELECT origin_airport, ancilliary_revenue
FROM (
    SELECT
        p.origin_airport,
        SUM(r.amount) AS ancilliary_revenue,
        DENSE_RANK() OVER (ORDER BY SUM(r.amount) DESC) AS rnk
    FROM passengers p
    JOIN revenue_transactions r
        ON p.passenger_id = r.PNR
    WHERE r.revenue_type <> 'Ticket'
    GROUP BY p.origin_airport
) t
WHERE rnk <= 5
ORDER BY ancilliary_revenue DESC;


7. Count domestic vs international passengers per year.

select travel_type,EXTRACT(YEAR FROM travel_date::date) as YEAR,count(*) as total_passengers from passengers 
group by travel_type,YEAR
order by YEAR

8. Identify passengers who traveled more than 5 times in a year.
(here it is considered that passengers with same name are one and the same since no such unique passsenger id is recorded , though not an real life scenario,since PNR is unique and no other passenger_id)

select passenger_name,EXTRACT(YEAR FROM travel_date::date) as year,count(*) from passengers 
group by passenger_name,year
having count(*)>=5
order by count(*)

9. Find loyalty tier wise passenger distribution.

SELECT
    COALESCE(loyalty_tier, 'None') AS loyalty_tier,
    ROUND(
        COUNT(*) * 100.0 /
        (SELECT COUNT(*) FROM passengers),
        2
    ) AS loyalty_tier_percentage
FROM passengers
GROUP BY COALESCE(loyalty_tier, 'None')
ORDER BY loyalty_tier_percentage DESC;



10. Calculate average baggage weight per passenger by class.

WITH RW AS(
  ROUND 
)
SELECT
    p.travel_class,
    round(AVG(baggage_weight_kg)::numeric,2) AS avg_baggage_weight
FROM baggage_details b
JOIN passengers p
    ON p.passenger_id = b.PNR
GROUP BY p.travel_class;


11. Find top 5 destination countries by passenger volume.

WITH ranked_destinations AS (
    SELECT
        destination_country,
        COUNT(*) AS passenger_count,
        DENSE_RANK() OVER (ORDER BY COUNT(*) DESC) AS rnk
    FROM passengers
    GROUP BY destination_country
)
SELECT
    destination_country,
    passenger_count
FROM ranked_destinations
WHERE rnk <= 5
ORDER BY passenger_count DESC;

12. Identify routes where business class contributes >50% revenue.




13.Rank airports by revenue per flight.

select dense_rank() over(order by ( sum(amount)/count(distinct flight_id)) desc) as airport_rank,
       origin_airport as airport,
       count(distinct flight_id) as total_flights,
       sum(amount)/count(distinct flight_id) as revenue_per_flight
	   
	   
from revenue_transactions
group by origin_airport

14.Identify loss-making routes after costs.

WITH TOTAL_COST AS (
 SELECT  CONCAT(origin_airport, '-', destination_airport) AS route,
 c.crew_payment_inr + a.maintenance_cost_inr as TOTAL_COST FROM crew_assignments  c
 JOIN aircraft_maintenance a ON 
 a.flight_id = c.flight_id
group by route,TOTAL_COST
 )
SELECT * FROM TOTAL_COST
GROUP BY route

15. Calculate the percentage of delay minutes for security and late crew reasons over the years

WITH YEARS AS(SELECT EXTRACT(YEAR FROM flight_date::date) AS YR,
            SUM(DELAY_MINUTES) AS TD FROM FLIGHT_DELAYS 
        WHERE delay_reason = 'Security' OR  delay_reason = 'Late Crew'
		GROUP BY YR)
SELECT YR,TD*100.0/(SELECT SUM(DELAY_MINUTES) FROM FLIGHT_DELAYS) AS delay_percentage
		 FROM YEARS
GROUP BY YR,TD
ORDER BY YR



