--the total contribution of each class of service to revenue and the average ticket price for each of them
SELECT
    tf.fare_conditions AS class,
    COUNT(*) AS tickets_sold,
    ROUND(SUM(tf.amount), 2) AS total_revenue,
    ROUND(AVG(tf.amount), 2) AS avg_ticket_price,
    ROUND(
        100.0 * SUM(tf.amount) / SUM(SUM(tf.amount)) OVER (),
        2
    ) AS revenue_share_percent
FROM bookings.bookings b
JOIN bookings.tickets t ON b.book_ref = t.book_ref
JOIN bookings.ticket_flights tf ON t.ticket_no = tf.ticket_no
GROUP BY tf.fare_conditions
ORDER BY total_revenue DESC;