# Лабораторная работа 2: Анализ предпочтений пассажиров по времени бронирования билетов
Необходимо было провести анализ предпочтений пассажиров времени бронирования билетов по дням недели и времени суток: определить наиболее востребованные дни недели и часы, найти наиболее оптимальное время для бронирования относительно средней цены на рейс и учитывая класс бронирования (вариант 3)

## Шаг 1. Определение общей активности бронирований по дням недели и времени суток

### Скрипт
```sql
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
```

### Что делали
На первом этапе был выполнен SQL-запрос, группирующий данные по дню недели и часу бронирования.  
Использовались функции `EXTRACT(DOW FROM book_date)` и `EXTRACT(HOUR FROM book_date)` для выделения дня недели и часа из даты бронирования,  
а также агрегирующая функция `COUNT(*)` для подсчёта количества бронирований.

### Использованные конструкции
- `GROUP BY` — для группировки записей по дню недели и часу;
- `ORDER BY` — для сортировки по убыванию количества бронирований;
- `TO_CHAR(book_date, 'Day')` — для отображения дня недели в читаемом виде.

### Вывод терминала
```
 day_of_week | dow_num | hour_of_day | total_bookings 
-------------+---------+-------------+----------------
 Monday      |       1 |          12 |           7031 
 Tuesday     |       2 |          11 |           7020
 Monday      |       1 |          21 |           7005
 Tuesday     |       2 |           8 |           7003
 Tuesday     |       2 |          13 |           6995
 Tuesday     |       2 |           9 |           6955
 Tuesday     |       2 |           7 |           6932
 Sunday      |       0 |          15 |           6931
 Tuesday     |       2 |           2 |           6923
 Sunday      |       0 |          19 |           6885
```

### Выводы
Наибольшая активность бронирования наблюдается **во вторник и понедельник**, особенно в диапазоне **с 11 до 13 часов дня** и **вечером около 21 часа**.  
В выходные (в частности, в воскресенье) также присутствует заметная активность, но меньше, чем в рабочие дни.  
Это может свидетельствовать о том, что большинство клиентов планируют свои перелёты заранее, начиная рабочую неделю.

---

## Шаг 2. Анализ по классам обслуживания

### Скрипт
```sql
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
```

### Что делали
На втором этапе был выполнен запрос с применением оконной функции  
`ROW_NUMBER() OVER (PARTITION BY class ORDER BY COUNT(*) DESC)`,  
которая позволила определить **топ-5 наиболее популярных временных интервалов** для каждого класса обслуживания  
(`Business`, `Comfort`, `Economy`).

### Использованные конструкции
- `PARTITION BY` — разделение записей по классам обслуживания;
- `ROW_NUMBER()` — нумерация строк внутри каждой группы для отбора топ-5 по популярности;
- `WITH` (CTE) — для повышения читаемости запроса.

### Вывод терминала
```
  class   | day_of_week | dow_num | hour_of_day | bookings_count 
----------+-------------+---------+-------------+----------------
 Business | Monday      |       1 |          17 |            757 
 Business | Monday      |       1 |          12 |            755
 Business | Sunday      |       0 |           5 |            753
 Business | Tuesday     |       2 |           2 |            751
 Business | Tuesday     |       2 |          13 |            744
 Comfort  | Tuesday     |       2 |          11 |            139
 Comfort  | Saturday    |       6 |          11 |            137
 Comfort  | Monday      |       1 |           0 |            133
 Comfort  | Sunday      |       0 |          16 |            131
 Comfort  | Monday      |       1 |          11 |            130
 Economy  | Tuesday     |       2 |           8 |           6196
 Economy  | Tuesday     |       2 |          11 |           6181
 Economy  | Monday      |       1 |          12 |           6175
 Economy  | Monday      |       1 |          21 |           6154
 Economy  | Tuesday     |       2 |          13 |           6145
```

### Выводы
- **Бизнес-класс** чаще всего бронируется **в понедельник днём (12:00–17:00)** и **во вторник ранним утром**.  
  Это логично для деловых пассажиров, планирующих перелёты в начале недели.  
- **Комфорт-класс** показывает умеренную активность **в понедельник и вторник в первой половине дня**,  
  а также **в выходные (воскресенье, суббота)** — характерно для отдыхающих и туристов.  
- **Эконом-класс** имеет наиболее стабильный и высокий спрос — пиковая активность приходится  
  на **вторник и понедельник в диапазоне с 8 до 13 часов** и **около 21 часа**.

---

## Шаг 3. Сравнение объёмов продаж и доходности по классам

### Скрипт
```sql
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
```

### Что делали
На третьем шаге были рассчитаны суммарные показатели по каждому классу:
- количество проданных билетов (`COUNT(*)`);
- общая выручка (`SUM(price)`);
- средняя цена билета (`AVG(price)`);
- доля выручки от общего объёма (`revenue_share_percent`).

### Использованные конструкции
- агрегирующие функции `COUNT`, `SUM`, `AVG`;
- вычисляемые поля с процентным отношением.

### Вывод терминала
```
  class   | tickets_sold | total_revenue  | avg_ticket_price | revenue_share_percent 
----------+--------------+----------------+------------------+-----------------------
 Economy  |       920793 | 14695684400.00 |         15959.81 |                 70.76
 Business |       107642 |  5505179600.00 |         51143.42 |                 26.51
 Comfort  |        17291 |   566116900.00 |         32740.55 |                  2.73
```

### Выводы
- Основную долю рынка (**≈71 %**) занимает **эконом-класс**, обеспечивая максимальный пассажиропоток.  
- **Бизнес-класс** формирует около **26 %** выручки при значительно меньшем числе проданных билетов,  
  что отражает высокую маржинальность данного сегмента.  
- **Комфорт-класс** имеет наименьшую долю (**≈3 %**), занимая промежуточную позицию по цене и спросу.  

Таким образом, наиболее значимыми для авиакомпании являются рейсы **эконом-класса (по объёму продаж)**  
и **бизнес-класса (по доходности)**.

---

## Шаг 4. Оптимальное время для бронирования относительно цены

### Скрипт
```sql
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
```

### Что делали
На последнем этапе проведено сопоставление **уровня спроса (`tickets_sold`)**  
и **средней цены (`avg_price`)** для различных временных интервалов.  
Добавлен показатель **отношения спроса к цене (`demand_price_ratio`)**,  
который позволяет определить, в какие часы и дни достигается наилучшее сочетание высокой активности  
и умеренной стоимости билетов.

### Использованные конструкции
- `JOIN` — для объединения данных по бронированиям, билетам и классам;
- агрегаты `COUNT` и `AVG`;
- вычисляемое поле `tickets_sold / avg_price` — для определения соотношения «спрос / цена».

### Вывод терминала
```
 day_of_week | dow_num | hour_of_day |  class  | tickets_sold | avg_price | demand_price_ratio 
-------------+---------+-------------+---------+--------------+-----------+--------------------
 Mon         |       1 |          12 | Economy |         6175 |  15829.43 |               0.39
 Mon         |       1 |          16 | Economy |         5990 |  15359.15 |               0.39
 Tue         |       2 |           8 | Economy |         6196 |  15697.93 |               0.39
 Tue         |       2 |          11 | Economy |         6181 |  15960.36 |               0.39
 Tue         |       2 |           7 | Economy |         6117 |  15727.78 |               0.39
 Mon         |       1 |          21 | Economy |         6154 |  15916.92 |               0.39
 Mon         |       1 |           1 | Economy |         5885 |  15633.63 |               0.38
 Mon         |       1 |          22 | Economy |         5930 |  15457.05 |               0.38
 Sun         |       0 |          19 | Economy |         6107 |  16020.40 |               0.38
 Mon         |       1 |          10 | Economy |         5857 |  15500.38 |               0.38
```

### Выводы
Оптимальным временем для бронирования является **понедельник и вторник в диапазоне 7–13 часов дня**,  
где наблюдается **высокий спрос при умеренных ценах** (около **15 500–16 000 ₽** за билет).  
Значения показателя `demand_price_ratio` подтверждают, что именно в эти интервалы  
клиенты получают наилучшее соотношение цены и удобства времени.

---

## Общие выводы

В результате анализа выявлены следующие тенденции:

1. **Наиболее активные дни бронирования — понедельник и вторник.**  
   Это объясняется тем, что большинство пассажиров планируют поездки в начале недели.

2. **Пик активности приходится на дневное и утреннее время (7:00–13:00).**  
   Вечерние бронирования характерны для эконом-класса.

3. **Бизнес-класс бронируют преимущественно в рабочие часы,**  
   что соответствует модели поведения деловых клиентов.

4. **Оптимальные периоды для бронирования при учёте цены и спроса — утренние часы понедельника и вторника,**  
   когда цена ниже средней, а спрос остаётся высоким.

5. **Эконом-класс формирует основной объём продаж, а бизнес-класс — основную долю прибыли.**