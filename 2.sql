-- the hours and days of the greatest popularity of each class of service
WITH ranked AS (
    SELECT
        TO_CHAR(b.book_date, 'Day') AS day_of_week,
        EXTRACT(DOW FROM b.book_date) AS dow_num,
        EXTRACT(HOUR FROM b.book_date) AS hour_of_day,
        tf.fare_conditions AS class,
        COUNT(*) AS bookings_count,
        ROW_NUMBER() OVER (
            PARTITION BY tf.fare_conditions
            ORDER BY COUNT(*) DESC
        ) AS rn
    FROM bookings.bookings b
    JOIN bookings.tickets t ON b.book_ref = t.book_ref
    JOIN bookings.ticket_flights tf ON t.ticket_no = tf.ticket_no
    GROUP BY day_of_week, dow_num, hour_of_day, tf.fare_conditions
)
SELECT
    class,
    day_of_week,
    dow_num,
    hour_of_day,
    bookings_count
FROM ranked
WHERE rn <= 5
ORDER BY class, bookings_count DESC;