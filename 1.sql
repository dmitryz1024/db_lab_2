-- top 10 day/hour combinations with the most bookings
SELECT
    TO_CHAR(b.book_date, 'Day') AS day_of_week,
    EXTRACT(DOW FROM b.book_date) AS dow_num,
    EXTRACT(HOUR FROM b.book_date) AS hour_of_day,
    COUNT(*) AS total_bookings
FROM bookings.bookings b
JOIN bookings.tickets t ON b.book_ref = t.book_ref
JOIN bookings.ticket_flights tf ON t.ticket_no = tf.ticket_no
GROUP BY day_of_week, dow_num, hour_of_day
ORDER BY total_bookings DESC
LIMIT 10;