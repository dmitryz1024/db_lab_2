-- optimal hours/days for ticket purchase
WITH agg AS (
    SELECT
        EXTRACT(DOW FROM b.book_date) AS dow_num,
        TO_CHAR(b.book_date, 'Dy') AS day_of_week,
        EXTRACT(HOUR FROM b.book_date) AS hour_of_day,
        tf.fare_conditions AS class,
        COUNT(*) AS tickets_sold,
        ROUND(AVG(tf.amount), 2) AS avg_price
    FROM bookings.bookings b
    JOIN bookings.tickets t ON b.book_ref = t.book_ref
    JOIN bookings.ticket_flights tf ON t.ticket_no = tf.ticket_no
    GROUP BY dow_num, day_of_week, hour_of_day, tf.fare_conditions
)
SELECT
    day_of_week,
    dow_num,
    hour_of_day,
    class,
    tickets_sold,
    avg_price,
    ROUND(tickets_sold / NULLIF(avg_price, 0), 2) AS demand_price_ratio
FROM agg
ORDER BY demand_price_ratio DESC
LIMIT 10;