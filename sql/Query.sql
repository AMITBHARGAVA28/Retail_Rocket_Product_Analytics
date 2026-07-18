SELECT VERSION();

CREATE DATABASE IF NOT EXISTS retailrocket_analytics;
USE retailrocket_analytics;

CREATE TABLE raw_events (
    timestamp_ms BIGINT NOT NULL,
    visitor_id BIGINT NOT NULL,
    event_type VARCHAR(20) NOT NULL,
    item_id BIGINT NOT NULL,
    transaction_id BIGINT NULL
);

CREATE TABLE raw_category_tree (
    category_id BIGINT NOT NULL,
    parent_category_id BIGINT NULL
);

CREATE TABLE raw_item_properties_part1 (
    timestamp_ms BIGINT NOT NULL,
    item_id BIGINT NOT NULL,
    property_name VARCHAR(50) NOT NULL,
    property_value TEXT NOT NULL
);

CREATE TABLE raw_item_properties_part2 (
    timestamp_ms BIGINT NOT NULL,
    item_id BIGINT NOT NULL,
    property_name VARCHAR(50) NOT NULL,
    property_value TEXT NOT NULL
);

SHOW VARIABLES LIKE 'local_infile';
SET GLOBAL local_infile = 1;

LOAD DATA LOCAL INFILE "C:/Projects/Product growth analytics/data/raw/events.csv"
INTO TABLE raw_events
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(timestamp_ms, visitor_id, event_type, item_id, @transaction_id)
SET transaction_id = NULLIF(TRIM(@transaction_id), '');

LOAD DATA LOCAL INFILE 'C:/Projects/Product growth analytics/data/raw/category_tree.csv'
INTO TABLE raw_category_tree
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(category_id, @parent_id)
SET parent_category_id = NULLIF(TRIM(@parent_id), '');

LOAD DATA LOCAL INFILE 'C:/Projects/Product growth analytics/data/raw/item_properties_part1.csv'
INTO TABLE raw_item_properties_part1
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(timestamp_ms, item_id, property_name, property_value);

LOAD DATA LOCAL INFILE 'C:/Projects/Product growth analytics/data/raw/item_properties_part2.csv'
INTO TABLE raw_item_properties_part2
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(timestamp_ms, item_id, property_name, property_value);

CREATE INDEX idx_events_visitor_time
ON raw_events (visitor_id, timestamp_ms);

CREATE INDEX idx_events_item_time
ON raw_events (item_id, timestamp_ms);

CREATE INDEX idx_events_type
ON raw_events (event_type);

CREATE INDEX idx_categories_id
ON raw_category_tree (category_id);

CREATE INDEX idx_categories_parent
ON raw_category_tree (parent_category_id);

-- Use UTC consistently when converting Unix timestamps.
SET SESSION time_zone = '+00:00';

SELECT @@session.time_zone;

SELECT
    event_type,
    COUNT(*) AS event_count
FROM raw_events
GROUP BY event_type
ORDER BY event_count DESC;

DROP TABLE IF EXISTS stg_item_properties;

CREATE TABLE stg_item_properties (
    property_timestamp_ms BIGINT NOT NULL,
    item_id BIGINT NOT NULL,
    property_name VARCHAR(50) NOT NULL,
    property_value TEXT NOT NULL
) ENGINE = InnoDB;

INSERT INTO stg_item_properties (
    property_timestamp_ms,
    item_id,
    property_name,
    property_value
)
SELECT
    timestamp_ms,
    item_id,
    TRIM(property_name),
    TRIM(property_value)
FROM raw_item_properties_part1
WHERE property_name IN ('categoryid', 'available');

INSERT INTO stg_item_properties (
    property_timestamp_ms,
    item_id,
    property_name,
    property_value
)
SELECT
    timestamp_ms,
    item_id,
    TRIM(property_name),
    TRIM(property_value)
FROM raw_item_properties_part2
WHERE property_name IN ('categoryid', 'available');

SELECT
    property_name,
    COUNT(*) AS row_count,
    COUNT(DISTINCT item_id) AS distinct_items
FROM stg_item_properties
GROUP BY property_name
ORDER BY row_count DESC;

CREATE INDEX idx_stg_properties_item_property_time
ON stg_item_properties (
    item_id,
    property_name,
    property_timestamp_ms
);

CREATE INDEX idx_stg_properties_property_item_time
ON stg_item_properties (
    property_name,
    item_id,
    property_timestamp_ms
);

DROP TABLE IF EXISTS stg_events;

CREATE TABLE stg_events AS
SELECT DISTINCT
    timestamp_ms AS event_timestamp_ms,
    visitor_id,
    LOWER(TRIM(event_type)) AS event_type,
    item_id,
    transaction_id
FROM raw_events;

ALTER TABLE stg_events
ADD COLUMN event_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY FIRST;

ALTER TABLE stg_events
ADD COLUMN event_timestamp DATETIME(3) NULL AFTER event_timestamp_ms,
ADD COLUMN event_date DATE NULL AFTER event_timestamp;

SET SQL_SAFE_UPDATES = 0;

UPDATE stg_events
SET
    event_timestamp = CAST(
        FROM_UNIXTIME(event_timestamp_ms / 1000.0)
        AS DATETIME(3)
    ),
    event_date = DATE(
        FROM_UNIXTIME(event_timestamp_ms / 1000.0)
    );
    
SET SQL_SAFE_UPDATES = 1;

SELECT
    COUNT(*) AS total_rows,
    SUM(event_timestamp IS NULL) AS missing_timestamps,
    MIN(event_timestamp) AS minimum_timestamp,
    MAX(event_timestamp) AS maximum_timestamp
FROM stg_events;

ALTER TABLE stg_events
MODIFY event_timestamp DATETIME(3) NOT NULL,
MODIFY event_date DATE NOT NULL;

CREATE INDEX idx_stg_events_visitor_time
ON stg_events (
    visitor_id,
    event_timestamp,
    event_id
);

CREATE INDEX idx_stg_events_item_time
ON stg_events (
    item_id,
    event_timestamp
);

CREATE INDEX idx_stg_events_type
ON stg_events (
    event_type
);

SELECT
    (SELECT COUNT(*) FROM raw_events) AS raw_event_count,
    (SELECT COUNT(*) FROM stg_events) AS cleaned_event_count,
    (
        SELECT COUNT(*) FROM raw_events
    ) - (
        SELECT COUNT(*) FROM stg_events
    ) AS duplicates_removed;

DROP TABLE IF EXISTS stg_categories;

CREATE TABLE stg_categories AS
SELECT DISTINCT
    category_id,
    parent_category_id
FROM raw_category_tree;

ALTER TABLE stg_categories
ADD PRIMARY KEY (category_id);

CREATE INDEX idx_stg_categories_parent
ON stg_categories (
    parent_category_id
);

SELECT
    COUNT(*) AS total_categories,
    SUM(parent_category_id IS NULL) AS root_categories,
    COUNT(DISTINCT parent_category_id) AS distinct_parent_categories
FROM stg_categories;

DROP TABLE IF EXISTS product_category_changes;

CREATE TABLE product_category_changes AS
SELECT DISTINCT
    item_id,
    property_timestamp_ms AS valid_from_ms,
    CAST(property_value AS UNSIGNED) AS category_id
FROM stg_item_properties
WHERE property_name = 'categoryid'
  AND property_value REGEXP '^[0-9]+$';
  
CREATE INDEX idx_category_changes_item_time
ON product_category_changes (
    item_id,
    valid_from_ms
);

CREATE INDEX idx_category_changes_category
ON product_category_changes (
    category_id
);

DROP TABLE IF EXISTS product_category_history;

CREATE TABLE product_category_history AS
SELECT
    item_id,
    category_id,
    valid_from_ms,
    LEAD(valid_from_ms) OVER (
        PARTITION BY item_id
        ORDER BY valid_from_ms
    ) AS valid_to_ms
FROM product_category_changes;

CREATE INDEX idx_category_history_item_interval
ON product_category_history (
    item_id,
    valid_from_ms,
    valid_to_ms
);

CREATE INDEX idx_category_history_category
ON product_category_history (
    category_id
);

SELECT
    COUNT(*) AS category_history_rows,
    COUNT(DISTINCT item_id) AS products_with_category,
    COUNT(DISTINCT category_id) AS distinct_categories
FROM product_category_history;

SELECT COUNT(*) AS invalid_intervals
FROM product_category_history
WHERE valid_to_ms IS NOT NULL
  AND valid_to_ms <= valid_from_ms;
  
DROP TABLE IF EXISTS product_availability_changes;

CREATE TABLE product_availability_changes AS
SELECT DISTINCT
    item_id,
    property_timestamp_ms AS valid_from_ms,
    CAST(property_value AS UNSIGNED) AS available
FROM stg_item_properties
WHERE property_name = 'available'
  AND property_value IN ('0', '1');
  
SELECT
    available,
    COUNT(*) AS row_count
FROM product_availability_changes
GROUP BY available;

CREATE INDEX idx_availability_changes_item_time
ON product_availability_changes (
    item_id,
    valid_from_ms
);

DROP TABLE IF EXISTS product_availability_history;

CREATE TABLE product_availability_history AS
SELECT
    item_id,
    available,
    valid_from_ms,
    LEAD(valid_from_ms) OVER (
        PARTITION BY item_id
        ORDER BY valid_from_ms
    ) AS valid_to_ms
FROM product_availability_changes;

CREATE INDEX idx_availability_history_item_interval
ON product_availability_history (
    item_id,
    valid_from_ms,
    valid_to_ms
);

SELECT
    COUNT(*) AS availability_history_rows,
    COUNT(DISTINCT item_id) AS products_with_availability
FROM product_availability_history;

SELECT COUNT(*) AS invalid_intervals
FROM product_availability_history
WHERE valid_to_ms IS NOT NULL
  AND valid_to_ms <= valid_from_ms;
  
DROP TABLE IF EXISTS dim_products;

CREATE TABLE dim_products AS
WITH all_products AS (
    SELECT item_id
    FROM stg_events

    UNION

    SELECT item_id
    FROM stg_item_properties
),

latest_category AS (
    SELECT
        item_id,
        category_id AS latest_category_id,
        valid_from_ms AS latest_category_timestamp_ms
    FROM (
        SELECT
            item_id,
            category_id,
            valid_from_ms,
            ROW_NUMBER() OVER (
                PARTITION BY item_id
                ORDER BY valid_from_ms DESC
            ) AS row_num
        FROM product_category_history
    ) ranked_categories
    WHERE row_num = 1
),

latest_availability AS (
    SELECT
        item_id,
        available AS latest_available,
        valid_from_ms AS latest_availability_timestamp_ms
    FROM (
        SELECT
            item_id,
            available,
            valid_from_ms,
            ROW_NUMBER() OVER (
                PARTITION BY item_id
                ORDER BY valid_from_ms DESC
            ) AS row_num
        FROM product_availability_history
    ) ranked_availability
    WHERE row_num = 1
),

category_summary AS (
    SELECT
        item_id,
        MIN(valid_from_ms) AS first_category_timestamp_ms,
        MAX(valid_from_ms) AS last_category_timestamp_ms,
        COUNT(*) AS category_record_count,
        COUNT(DISTINCT category_id) AS category_state_count
    FROM product_category_history
    GROUP BY item_id
),

availability_summary AS (
    SELECT
        item_id,
        MIN(valid_from_ms) AS first_availability_timestamp_ms,
        MAX(valid_from_ms) AS last_availability_timestamp_ms,
        COUNT(*) AS availability_record_count,
        COUNT(DISTINCT available) AS availability_state_count
    FROM product_availability_history
    GROUP BY item_id
)

SELECT
    p.item_id,

    lc.latest_category_id,

    la.latest_available,

    cs.first_category_timestamp_ms,
    cs.last_category_timestamp_ms,
    COALESCE(cs.category_record_count, 0) AS category_record_count,
    COALESCE(cs.category_state_count, 0) AS category_state_count,

    avs.first_availability_timestamp_ms,
    avs.last_availability_timestamp_ms,
    COALESCE(
        avs.availability_record_count,
        0
    ) AS availability_record_count,
    COALESCE(
        avs.availability_state_count,
        0
    ) AS availability_state_count,

    CASE
        WHEN lc.latest_category_id IS NOT NULL THEN 1
        ELSE 0
    END AS has_category_metadata,

    CASE
        WHEN la.latest_available IS NOT NULL THEN 1
        ELSE 0
    END AS has_availability_metadata

FROM all_products p

LEFT JOIN latest_category lc
    ON p.item_id = lc.item_id

LEFT JOIN latest_availability la
    ON p.item_id = la.item_id

LEFT JOIN category_summary cs
    ON p.item_id = cs.item_id

LEFT JOIN availability_summary avs
    ON p.item_id = avs.item_id;
    
ALTER TABLE dim_products
ADD PRIMARY KEY (item_id);

CREATE INDEX idx_dim_products_category
ON dim_products (
    latest_category_id
);

CREATE INDEX idx_dim_products_available
ON dim_products (
    latest_available
);

SELECT
    COUNT(*) AS total_products,
    SUM(has_category_metadata) AS products_with_category,
    SUM(has_availability_metadata) AS products_with_availability,
    ROUND(
        100.0 * SUM(has_category_metadata) / COUNT(*),
        2
    ) AS category_coverage_pct,
    ROUND(
        100.0 * SUM(has_availability_metadata) / COUNT(*),
        2
    ) AS availability_coverage_pct
FROM dim_products;

SET SESSION cte_max_recursion_depth = 10000;

DROP TABLE IF EXISTS dim_categories;

CREATE TABLE dim_categories AS
WITH RECURSIVE category_hierarchy AS (

    SELECT
        category_id,
        parent_category_id,
        category_id AS root_category_id,
        0 AS category_level,
        CAST(category_id AS CHAR(5000)) AS category_path
    FROM stg_categories
    WHERE parent_category_id IS NULL

    UNION ALL

    SELECT
        child.category_id,
        child.parent_category_id,
        parent.root_category_id,
        parent.category_level + 1,
        CONCAT(
            parent.category_path,
            ' > ',
            child.category_id
        ) AS category_path
    FROM stg_categories child

    INNER JOIN category_hierarchy parent
        ON child.parent_category_id = parent.category_id

    WHERE FIND_IN_SET(
        child.category_id,
        REPLACE(parent.category_path, ' > ', ',')
    ) = 0
)

SELECT
    category_id,
    parent_category_id,
    root_category_id,
    category_level,
    category_path,
    CASE
        WHEN parent_category_id IS NULL THEN 1
        ELSE 0
    END AS is_root_category
FROM category_hierarchy;

ALTER TABLE dim_categories
ADD PRIMARY KEY (category_id);

CREATE INDEX idx_dim_categories_parent
ON dim_categories (
    parent_category_id
);

CREATE INDEX idx_dim_categories_root
ON dim_categories (
    root_category_id
);

SELECT
    (SELECT COUNT(*) FROM stg_categories) AS staging_categories,
    (SELECT COUNT(*) FROM dim_categories) AS hierarchy_categories,
    (
        SELECT COUNT(*) FROM stg_categories
    ) - (
        SELECT COUNT(*) FROM dim_categories
    ) AS unmatched_categories;
    
SELECT
    category_level,
    COUNT(*) AS category_count
FROM dim_categories
GROUP BY category_level
ORDER BY category_level;

SELECT c.*
FROM stg_categories c
LEFT JOIN dim_categories d
    ON c.category_id = d.category_id
WHERE d.category_id IS NULL;

DROP TABLE IF EXISTS event_sessions;

CREATE TABLE event_sessions AS
WITH ordered_events AS (
    SELECT
        event_id,
        event_timestamp_ms,
        event_timestamp,
        event_date,
        visitor_id,
        event_type,
        item_id,
        transaction_id,

        LAG(event_timestamp_ms) OVER (
            PARTITION BY visitor_id
            ORDER BY event_timestamp_ms, event_id
        ) AS previous_event_timestamp_ms

    FROM stg_events
),

session_boundaries AS (
    SELECT
        *,

        CASE
            WHEN previous_event_timestamp_ms IS NULL THEN 1

            WHEN event_timestamp_ms
                 - previous_event_timestamp_ms
                 > 30 * 60 * 1000
            THEN 1

            ELSE 0
        END AS new_session_flag

    FROM ordered_events
),

numbered_sessions AS (
    SELECT
        *,

        SUM(new_session_flag) OVER (
            PARTITION BY visitor_id
            ORDER BY event_timestamp_ms, event_id
            ROWS BETWEEN UNBOUNDED PRECEDING
                     AND CURRENT ROW
        ) AS session_number

    FROM session_boundaries
)

SELECT
    event_id,
    event_timestamp_ms,
    event_timestamp,
    event_date,
    visitor_id,
    event_type,
    item_id,
    transaction_id,
    previous_event_timestamp_ms,
    new_session_flag,
    session_number,

    CONCAT(
        visitor_id,
        '_',
        session_number
    ) AS session_id

FROM numbered_sessions;

ALTER TABLE event_sessions
ADD PRIMARY KEY (event_id);

CREATE INDEX idx_event_sessions_session
ON event_sessions (
    session_id
);

CREATE INDEX idx_event_sessions_visitor_session
ON event_sessions (
    visitor_id,
    session_number
);

CREATE INDEX idx_event_sessions_item_time
ON event_sessions (
    item_id,
    event_timestamp_ms
);

CREATE INDEX idx_event_sessions_type
ON event_sessions (
    event_type
);

SELECT
    (SELECT COUNT(*) FROM stg_events) AS staging_events,
    (SELECT COUNT(*) FROM event_sessions) AS sessionized_events,
    (
        SELECT COUNT(*) FROM event_sessions
    ) - (
        SELECT COUNT(*) FROM stg_events
    ) AS row_difference;
    
DROP TABLE IF EXISTS dim_sessions;

CREATE TABLE dim_sessions AS
SELECT
    session_id,
    visitor_id,
    session_number,

    MIN(event_timestamp) AS session_start,
    MAX(event_timestamp) AS session_end,

    TIMESTAMPDIFF(
        SECOND,
        MIN(event_timestamp),
        MAX(event_timestamp)
    ) / 60.0 AS session_duration_minutes,

    COUNT(*) AS event_count,

    SUM(event_type = 'view') AS view_count,

    SUM(event_type = 'addtocart') AS cart_count,

    SUM(event_type = 'transaction') AS transaction_count,

    COUNT(DISTINCT item_id) AS distinct_items,

    COUNT(DISTINCT CASE
        WHEN event_type = 'transaction'
        THEN transaction_id
    END) AS distinct_transactions,

    MAX(event_type = 'transaction') AS converted_flag,

    MAX(event_type = 'addtocart') AS added_to_cart_flag,

    CASE
        WHEN MAX(event_type = 'addtocart') = 1
         AND MAX(event_type = 'transaction') = 0
        THEN 1
        ELSE 0
    END AS cart_abandonment_flag

FROM event_sessions
GROUP BY
    session_id,
    visitor_id,
    session_number;
    
ALTER TABLE dim_sessions
ADD PRIMARY KEY (session_id);

CREATE INDEX idx_dim_sessions_visitor
ON dim_sessions (
    visitor_id
);

CREATE INDEX idx_dim_sessions_start
ON dim_sessions (
    session_start
);

CREATE INDEX idx_dim_sessions_converted
ON dim_sessions (
    converted_flag
);

SELECT
    COUNT(*) AS total_sessions,
    COUNT(DISTINCT visitor_id) AS unique_visitors,
    ROUND(AVG(event_count), 2) AS avg_events_per_session,
    ROUND(AVG(session_duration_minutes), 2) AS avg_session_minutes,
    ROUND(
        100.0 * AVG(converted_flag),
        2
    ) AS session_conversion_pct,
    ROUND(
        100.0 * AVG(cart_abandonment_flag),
        2
    ) AS cart_abandonment_session_pct
FROM dim_sessions;

SELECT
    MIN(session_duration_minutes) AS minimum_duration,
    AVG(session_duration_minutes) AS average_duration,
    MAX(session_duration_minutes) AS maximum_duration
FROM dim_sessions;

DROP TABLE IF EXISTS fact_events;

CREATE TABLE fact_events AS
SELECT
    e.event_id,
    e.event_timestamp_ms,
    e.event_timestamp,
    e.event_date,
    e.visitor_id,
    e.session_id,
    e.session_number,
    e.item_id,
    e.event_type,
    e.transaction_id,

    c.category_id,

    a.available AS available_at_event

FROM event_sessions e

LEFT JOIN product_category_history c
    ON e.item_id = c.item_id
   AND e.event_timestamp_ms >= c.valid_from_ms
   AND (
        e.event_timestamp_ms < c.valid_to_ms
        OR c.valid_to_ms IS NULL
   )

LEFT JOIN product_availability_history a
    ON e.item_id = a.item_id
   AND e.event_timestamp_ms >= a.valid_from_ms
   AND (
        e.event_timestamp_ms < a.valid_to_ms
        OR a.valid_to_ms IS NULL
   );
   
ALTER TABLE fact_events
ADD PRIMARY KEY (event_id);

CREATE INDEX idx_fact_events_visitor_time
ON fact_events (
    visitor_id,
    event_timestamp
);

CREATE INDEX idx_fact_events_session
ON fact_events (
    session_id
);

CREATE INDEX idx_fact_events_item_time
ON fact_events (
    item_id,
    event_timestamp
);

CREATE INDEX idx_fact_events_category
ON fact_events (
    category_id
);

CREATE INDEX idx_fact_events_type_date
ON fact_events (
    event_type,
    event_date
);

SELECT
    (SELECT COUNT(*) FROM event_sessions) AS original_event_count,
    (SELECT COUNT(*) FROM fact_events) AS enriched_event_count,
    (
        SELECT COUNT(*) FROM fact_events
    ) - (
        SELECT COUNT(*) FROM event_sessions
    ) AS row_difference;
    
SELECT
    COUNT(*) AS total_events,

    COUNT(category_id) AS events_with_category,

    ROUND(
        100.0 * COUNT(category_id) / COUNT(*),
        2
    ) AS category_coverage_pct,

    COUNT(available_at_event) AS events_with_availability,

    ROUND(
        100.0 * COUNT(available_at_event) / COUNT(*),
        2
    ) AS availability_coverage_pct

FROM fact_events;

SELECT
    event_date,
    COUNT(*) AS total_events,

    ROUND(
        100.0 * COUNT(category_id) / COUNT(*),
        2
    ) AS category_coverage_pct,

    ROUND(
        100.0 * COUNT(available_at_event) / COUNT(*),
        2
    ) AS availability_coverage_pct

FROM fact_events
GROUP BY event_date
ORDER BY event_date;

DROP TABLE IF EXISTS dim_visitors;

CREATE TABLE dim_visitors AS
SELECT
    visitor_id,

    MIN(event_timestamp) AS first_seen_at,
    MAX(event_timestamp) AS last_seen_at,

    DATEDIFF(
        MAX(event_timestamp),
        MIN(event_timestamp)
    ) AS observed_lifetime_days,

    COUNT(*) AS total_events,

    SUM(event_type = 'view') AS total_views,

    SUM(event_type = 'addtocart') AS total_cart_additions,

    SUM(event_type = 'transaction') AS total_transaction_events,

    COUNT(DISTINCT transaction_id) AS distinct_transactions,

    COUNT(DISTINCT item_id) AS distinct_items,

    COUNT(DISTINCT event_date) AS active_days,

    COUNT(DISTINCT session_id) AS total_sessions,

    MAX(event_type = 'transaction') AS converted_flag,

    CASE
        WHEN COUNT(DISTINCT event_date) > 1 THEN 1
        ELSE 0
    END AS repeat_visitor_flag,

    CASE
        WHEN COUNT(DISTINCT transaction_id) > 1 THEN 1
        ELSE 0
    END AS repeat_purchaser_flag

FROM fact_events
GROUP BY visitor_id;

ALTER TABLE dim_visitors
ADD PRIMARY KEY (visitor_id);

CREATE INDEX idx_dim_visitors_converted
ON dim_visitors (
    converted_flag
);

CREATE INDEX idx_dim_visitors_repeat
ON dim_visitors (
    repeat_visitor_flag,
    repeat_purchaser_flag
);

SELECT
    COUNT(*) AS total_visitors,

    SUM(converted_flag) AS purchasing_visitors,

    ROUND(
        100.0 * AVG(converted_flag),
        2
    ) AS visitor_conversion_pct,

    SUM(repeat_visitor_flag) AS repeat_visitors,

    ROUND(
        100.0 * AVG(repeat_visitor_flag),
        2
    ) AS repeat_visitor_pct,

    SUM(repeat_purchaser_flag) AS repeat_purchasers,

    ROUND(
        100.0 * AVG(repeat_purchaser_flag),
        2
    ) AS repeat_purchaser_pct

FROM dim_visitors;

SELECT
    'stg_events' AS table_name,
    COUNT(*) AS row_count
FROM stg_events

UNION ALL

SELECT
    'stg_item_properties',
    COUNT(*)
FROM stg_item_properties

UNION ALL

SELECT
    'product_category_history',
    COUNT(*)
FROM product_category_history

UNION ALL

SELECT
    'product_availability_history',
    COUNT(*)
FROM product_availability_history

UNION ALL

SELECT
    'event_sessions',
    COUNT(*)
FROM event_sessions

UNION ALL

SELECT
    'fact_events',
    COUNT(*)
FROM fact_events

UNION ALL

SELECT
    'dim_sessions',
    COUNT(*)
FROM dim_sessions

UNION ALL

SELECT
    'dim_visitors',
    COUNT(*)
FROM dim_visitors

UNION ALL

SELECT
    'dim_products',
    COUNT(*)
FROM dim_products

UNION ALL

SELECT
    'dim_categories',
    COUNT(*)
FROM dim_categories;

SELECT
    event_type,
    COUNT(*) AS event_count
FROM fact_events
GROUP BY event_type
ORDER BY event_count DESC;

SELECT COUNT(*) AS non_transaction_events_with_transaction_id
FROM fact_events
WHERE event_type <> 'transaction'
  AND transaction_id IS NOT NULL;
  
SELECT COUNT(*) AS transactions_without_transaction_id
FROM fact_events
WHERE event_type = 'transaction'
  AND transaction_id IS NULL;
  
SELECT COUNT(*) AS invalid_sessions
FROM dim_sessions
WHERE session_end < session_start
   OR event_count <= 0
   OR view_count < 0
   OR cart_count < 0
   OR transaction_count < 0;
   
SELECT
    (SELECT COUNT(*) FROM fact_events) AS fact_event_count,
    (SELECT SUM(event_count) FROM dim_sessions) AS session_event_count,
    (
        SELECT COUNT(*) FROM fact_events
    ) - (
        SELECT SUM(event_count) FROM dim_sessions
    ) AS difference;

SELECT
    CASE
        WHEN session_duration_minutes = 0 THEN '01. Single-timestamp'
        WHEN session_duration_minutes <= 5 THEN '02. 0–5 minutes'
        WHEN session_duration_minutes <= 15 THEN '03. 5–15 minutes'
        WHEN session_duration_minutes <= 30 THEN '04. 15–30 minutes'
        WHEN session_duration_minutes <= 60 THEN '05. 30–60 minutes'
        ELSE '06. More than 60 minutes'
    END AS duration_bucket,
    COUNT(*) AS sessions,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS session_pct
FROM dim_sessions
GROUP BY duration_bucket
ORDER BY duration_bucket;

SELECT
    SUM(converted_flag) AS purchasing_visitors,
    SUM(repeat_purchaser_flag) AS repeat_purchasers,

    ROUND(
        100.0
        * SUM(repeat_purchaser_flag)
        / NULLIF(SUM(converted_flag), 0),
        2
    ) AS repeat_purchaser_pct_among_purchasers
FROM dim_visitors;

SELECT
    SUM(added_to_cart_flag) AS cart_sessions,

    SUM(cart_abandonment_flag) AS abandoned_cart_sessions,

    ROUND(
        100.0
        * SUM(cart_abandonment_flag)
        / NULLIF(SUM(added_to_cart_flag), 0),
        2
    ) AS cart_abandonment_rate_pct,

    ROUND(
        100.0
        * SUM(
            added_to_cart_flag = 1
            AND converted_flag = 1
        )
        / NULLIF(SUM(added_to_cart_flag), 0),
        2
    ) AS cart_to_purchase_conversion_pct
FROM dim_sessions;

DROP TABLE IF EXISTS mart_daily_kpis;

CREATE TABLE mart_daily_kpis AS
WITH daily_events AS (
    SELECT
        event_date,

        COUNT(*) AS total_events,

        COUNT(DISTINCT visitor_id) AS daily_active_visitors,

        COUNT(DISTINCT session_id) AS total_sessions,

        SUM(event_type = 'view') AS view_events,

        SUM(event_type = 'addtocart') AS cart_events,

        SUM(event_type = 'transaction') AS transaction_events,

        COUNT(DISTINCT CASE
            WHEN event_type = 'transaction'
            THEN transaction_id
        END) AS transactions,

        COUNT(DISTINCT CASE
            WHEN event_type = 'transaction'
            THEN visitor_id
        END) AS purchasing_visitors,

        COUNT(DISTINCT CASE
            WHEN event_type = 'transaction'
            THEN session_id
        END) AS converting_sessions

    FROM fact_events
    GROUP BY event_date
),

daily_sessions AS (
    SELECT
        DATE(session_start) AS event_date,

        AVG(event_count) AS avg_events_per_session,

        AVG(session_duration_minutes) AS avg_session_duration_minutes,

        SUM(added_to_cart_flag) AS cart_sessions,

        SUM(cart_abandonment_flag) AS abandoned_cart_sessions

    FROM dim_sessions
    GROUP BY DATE(session_start)
)

SELECT
    e.event_date,
    e.total_events,
    e.daily_active_visitors,
    e.total_sessions,
    e.view_events,
    e.cart_events,
    e.transaction_events,
    e.transactions,
    e.purchasing_visitors,
    e.converting_sessions,

    ROUND(s.avg_events_per_session, 2)
        AS avg_events_per_session,

    ROUND(s.avg_session_duration_minutes, 2)
        AS avg_session_duration_minutes,

    s.cart_sessions,
    s.abandoned_cart_sessions,

    ROUND(
        100.0 * e.purchasing_visitors
        / NULLIF(e.daily_active_visitors, 0),
        2
    ) AS visitor_conversion_pct,

    ROUND(
        100.0 * e.converting_sessions
        / NULLIF(e.total_sessions, 0),
        2
    ) AS session_conversion_pct,

    ROUND(
        100.0 * s.abandoned_cart_sessions
        / NULLIF(s.cart_sessions, 0),
        2
    ) AS cart_abandonment_pct,

    ROUND(
        100.0 * e.transactions
        / NULLIF(e.cart_events, 0),
        2
    ) AS transaction_to_cart_event_ratio_pct

FROM daily_events e

LEFT JOIN daily_sessions s
    ON e.event_date = s.event_date

ORDER BY e.event_date;

ALTER TABLE mart_daily_kpis
ADD PRIMARY KEY (event_date);

SELECT *
FROM mart_daily_kpis
ORDER BY event_date
LIMIT 20;

SELECT
    MIN(event_date) AS first_date,
    MAX(event_date) AS last_date,
    COUNT(*) AS observed_days,
    ROUND(AVG(daily_active_visitors), 2) AS avg_daily_visitors,
    ROUND(AVG(visitor_conversion_pct), 2)
        AS avg_daily_visitor_conversion_pct,
    ROUND(AVG(cart_abandonment_pct), 2)
        AS avg_daily_cart_abandonment_pct
FROM mart_daily_kpis;

DROP TABLE IF EXISTS dim_date;

CREATE TABLE dim_date AS
WITH RECURSIVE calendar AS (
    SELECT DATE('2015-05-03') AS calendar_date

    UNION ALL

    SELECT DATE_ADD(calendar_date, INTERVAL 1 DAY)
    FROM calendar
    WHERE calendar_date < '2015-09-18'
)

SELECT
    calendar_date,
    YEAR(calendar_date) AS year_number,
    QUARTER(calendar_date) AS quarter_number,
    MONTH(calendar_date) AS month_number,
    MONTHNAME(calendar_date) AS month_name,
    WEEK(calendar_date, 3) AS iso_week_number,
    DAY(calendar_date) AS day_of_month,
    DAYOFWEEK(calendar_date) AS day_of_week_number,
    DAYNAME(calendar_date) AS day_name,
    CASE
        WHEN DAYOFWEEK(calendar_date) IN (1, 7) THEN 1
        ELSE 0
    END AS is_weekend
FROM calendar;

ALTER TABLE dim_date
ADD PRIMARY KEY (calendar_date);

SELECT *
FROM dim_date
ORDER BY calendar_date
LIMIT 10;

DROP TABLE IF EXISTS mart_funnel_overall;

CREATE TABLE mart_funnel_overall AS
WITH visitor_flags AS (
    SELECT
        visitor_id,
        MAX(event_type = 'view') AS viewed_flag,
        MAX(event_type = 'addtocart') AS cart_flag,
        MAX(event_type = 'transaction') AS purchased_flag
    FROM fact_events
    GROUP BY visitor_id
),

funnel_counts AS (
    SELECT
        COUNT(*) AS total_visitors,
        SUM(viewed_flag) AS viewers,
        SUM(cart_flag) AS cart_users,
        SUM(purchased_flag) AS purchasers
    FROM visitor_flags
)

SELECT
    total_visitors,
    viewers,
    cart_users,
    purchasers,

    ROUND(
        100.0 * viewers / NULLIF(total_visitors, 0),
        2
    ) AS visitor_to_view_pct,

    ROUND(
        100.0 * cart_users / NULLIF(viewers, 0),
        2
    ) AS view_to_cart_pct,

    ROUND(
        100.0 * purchasers / NULLIF(cart_users, 0),
        2
    ) AS cart_to_purchase_pct,

    ROUND(
        100.0 * purchasers / NULLIF(total_visitors, 0),
        2
    ) AS overall_purchase_conversion_pct

FROM funnel_counts;

SELECT *
FROM mart_funnel_overall;

DROP TABLE IF EXISTS mart_session_funnel;

CREATE TABLE mart_session_funnel AS
WITH funnel_counts AS (
    SELECT
        COUNT(*) AS total_sessions,
        SUM(view_count > 0) AS viewing_sessions,
        SUM(cart_count > 0) AS cart_sessions,
        SUM(transaction_count > 0) AS purchasing_sessions
    FROM dim_sessions
)

SELECT
    total_sessions,
    viewing_sessions,
    cart_sessions,
    purchasing_sessions,

    ROUND(
        100.0 * viewing_sessions / NULLIF(total_sessions, 0),
        2
    ) AS session_to_view_pct,

    ROUND(
        100.0 * cart_sessions / NULLIF(viewing_sessions, 0),
        2
    ) AS view_to_cart_pct,

    ROUND(
        100.0 * purchasing_sessions / NULLIF(cart_sessions, 0),
        2
    ) AS cart_to_purchase_pct,

    ROUND(
        100.0 * purchasing_sessions / NULLIF(total_sessions, 0),
        2
    ) AS overall_session_conversion_pct

FROM funnel_counts;

SELECT *
FROM mart_session_funnel;

DROP TABLE IF EXISTS mart_daily_funnel;

CREATE TABLE mart_daily_funnel AS
WITH daily_visitor_flags AS (
    SELECT
        event_date,
        visitor_id,
        MAX(event_type = 'view') AS viewed_flag,
        MAX(event_type = 'addtocart') AS cart_flag,
        MAX(event_type = 'transaction') AS purchased_flag
    FROM fact_events
    GROUP BY
        event_date,
        visitor_id
),

daily_counts AS (
    SELECT
        event_date,
        COUNT(*) AS active_visitors,
        SUM(viewed_flag) AS viewers,
        SUM(cart_flag) AS cart_users,
        SUM(purchased_flag) AS purchasers
    FROM daily_visitor_flags
    GROUP BY event_date
)

SELECT
    event_date,
    active_visitors,
    viewers,
    cart_users,
    purchasers,

    ROUND(
        100.0 * cart_users / NULLIF(viewers, 0),
        2
    ) AS view_to_cart_pct,

    ROUND(
        100.0 * purchasers / NULLIF(cart_users, 0),
        2
    ) AS cart_to_purchase_pct,

    ROUND(
        100.0 * purchasers / NULLIF(active_visitors, 0),
        2
    ) AS visitor_conversion_pct

FROM daily_counts
ORDER BY event_date;

ALTER TABLE mart_daily_funnel
ADD PRIMARY KEY (event_date);

SELECT *
FROM mart_daily_funnel
ORDER BY event_date
LIMIT 20;

SELECT * FROM mart_funnel_overall;

SELECT * FROM mart_session_funnel;

SELECT
    MIN(event_date) AS first_date,
    MAX(event_date) AS last_date,
    ROUND(AVG(view_to_cart_pct), 2) AS avg_view_to_cart_pct,
    ROUND(AVG(cart_to_purchase_pct), 2) AS avg_cart_to_purchase_pct,
    ROUND(AVG(visitor_conversion_pct), 2) AS avg_daily_conversion_pct
FROM mart_daily_funnel;

DROP TABLE IF EXISTS mart_category_performance;

CREATE TABLE mart_category_performance AS
WITH category_events AS (
    SELECT
        f.category_id,

        COUNT(*) AS total_events,

        SUM(f.event_type = 'view') AS view_events,
        SUM(f.event_type = 'addtocart') AS cart_events,
        SUM(f.event_type = 'transaction') AS transaction_events,

        COUNT(DISTINCT f.visitor_id) AS unique_visitors,
        COUNT(DISTINCT f.session_id) AS unique_sessions,
        COUNT(DISTINCT f.item_id) AS distinct_products,

        COUNT(DISTINCT CASE
            WHEN f.event_type = 'view'
            THEN f.visitor_id
        END) AS viewing_visitors,

        COUNT(DISTINCT CASE
            WHEN f.event_type = 'addtocart'
            THEN f.visitor_id
        END) AS cart_visitors,

        COUNT(DISTINCT CASE
            WHEN f.event_type = 'transaction'
            THEN f.visitor_id
        END) AS purchasing_visitors,

        COUNT(DISTINCT CASE
            WHEN f.event_type = 'view'
            THEN f.session_id
        END) AS viewing_sessions,

        COUNT(DISTINCT CASE
            WHEN f.event_type = 'addtocart'
            THEN f.session_id
        END) AS cart_sessions,

        COUNT(DISTINCT CASE
            WHEN f.event_type = 'transaction'
            THEN f.session_id
        END) AS purchasing_sessions,

        COUNT(DISTINCT CASE
            WHEN f.event_type = 'transaction'
            THEN f.transaction_id
        END) AS distinct_transactions,

        COUNT(f.available_at_event)
            AS events_with_availability_metadata,

        SUM(f.available_at_event = 1)
            AS events_available,

        SUM(f.available_at_event = 0)
            AS events_unavailable

    FROM fact_events f

    WHERE f.category_id IS NOT NULL

    GROUP BY f.category_id
),

market_totals AS (
    SELECT
        SUM(view_events) AS all_category_views,
        SUM(cart_events) AS all_category_carts,
        SUM(transaction_events) AS all_category_transaction_events,
        SUM(distinct_transactions) AS all_category_transactions
    FROM category_events
)

SELECT
    c.category_id,
    d.parent_category_id,
    d.root_category_id,
    d.category_level,
    d.category_path,
    d.is_root_category,

    c.total_events,
    c.view_events,
    c.cart_events,
    c.transaction_events,

    c.unique_visitors,
    c.unique_sessions,
    c.distinct_products,

    c.viewing_visitors,
    c.cart_visitors,
    c.purchasing_visitors,

    c.viewing_sessions,
    c.cart_sessions,
    c.purchasing_sessions,

    c.distinct_transactions,

    c.events_with_availability_metadata,
    c.events_available,
    c.events_unavailable,

    ROUND(
        100.0 * c.cart_visitors
        / NULLIF(c.viewing_visitors, 0),
        2
    ) AS visitor_view_to_cart_pct,

    ROUND(
        100.0 * c.purchasing_visitors
        / NULLIF(c.cart_visitors, 0),
        2
    ) AS visitor_cart_to_purchase_pct,

    ROUND(
        100.0 * c.purchasing_visitors
        / NULLIF(c.viewing_visitors, 0),
        2
    ) AS visitor_view_to_purchase_pct,

    ROUND(
        100.0 * c.cart_sessions
        / NULLIF(c.viewing_sessions, 0),
        2
    ) AS session_view_to_cart_pct,

    ROUND(
        100.0 * c.purchasing_sessions
        / NULLIF(c.cart_sessions, 0),
        2
    ) AS session_cart_to_purchase_pct,

    ROUND(
        100.0 * c.purchasing_sessions
        / NULLIF(c.viewing_sessions, 0),
        2
    ) AS session_view_to_purchase_pct,

    ROUND(
        100.0 * c.cart_events
        / NULLIF(c.view_events, 0),
        2
    ) AS event_view_to_cart_pct,

    ROUND(
        100.0 * c.transaction_events
        / NULLIF(c.cart_events, 0),
        2
    ) AS event_cart_to_transaction_pct,

    ROUND(
        100.0 * c.transaction_events
        / NULLIF(c.view_events, 0),
        2
    ) AS event_view_to_transaction_pct,

    ROUND(
        100.0 * c.events_available
        / NULLIF(c.events_with_availability_metadata, 0),
        2
    ) AS availability_rate_pct,

    ROUND(
        100.0 * c.events_with_availability_metadata
        / NULLIF(c.total_events, 0),
        2
    ) AS availability_metadata_coverage_pct,

    ROUND(
        100.0 * c.view_events
        / NULLIF(m.all_category_views, 0),
        4
    ) AS marketplace_view_share_pct,

    ROUND(
        100.0 * c.cart_events
        / NULLIF(m.all_category_carts, 0),
        4
    ) AS marketplace_cart_share_pct,

    ROUND(
        100.0 * c.transaction_events
        / NULLIF(m.all_category_transaction_events, 0),
        4
    ) AS marketplace_transaction_event_share_pct,

    ROUND(
        100.0 * c.distinct_transactions
        / NULLIF(m.all_category_transactions, 0),
        4
    ) AS marketplace_transaction_share_pct

FROM category_events c

LEFT JOIN dim_categories d
    ON c.category_id = d.category_id

CROSS JOIN market_totals m;

ALTER TABLE mart_category_performance
ADD PRIMARY KEY (category_id);

CREATE INDEX idx_category_performance_root
ON mart_category_performance (
    root_category_id
);

CREATE INDEX idx_category_performance_level
ON mart_category_performance (
    category_level
);

CREATE INDEX idx_category_performance_views
ON mart_category_performance (
    view_events
);

CREATE INDEX idx_category_performance_conversion
ON mart_category_performance (
    visitor_view_to_purchase_pct
);

SELECT
    COUNT(*) AS represented_categories,
    COUNT(DISTINCT root_category_id) AS represented_root_categories,
    MIN(category_level) AS minimum_level,
    MAX(category_level) AS maximum_level,
    SUM(total_events) AS category_enriched_events
FROM mart_category_performance;

SELECT
    (SELECT COUNT(*) FROM fact_events)
        AS all_events,

    (SELECT COUNT(*)
     FROM fact_events
     WHERE category_id IS NOT NULL)
        AS category_enriched_events,

    (SELECT SUM(total_events)
     FROM mart_category_performance)
        AS mart_category_events;
        
SELECT COUNT(*) AS categories_without_hierarchy
FROM mart_category_performance
WHERE root_category_id IS NULL;

SELECT
    ROUND(SUM(marketplace_view_share_pct), 2)
        AS total_view_share_pct,

    ROUND(SUM(marketplace_cart_share_pct), 2)
        AS total_cart_share_pct,

    ROUND(SUM(marketplace_transaction_event_share_pct), 2)
        AS total_transaction_event_share_pct
FROM mart_category_performance;

DROP TABLE IF EXISTS mart_root_category_performance;

CREATE TABLE mart_root_category_performance AS
WITH enriched_events AS (
    SELECT
        d.root_category_id,
        f.event_type,
        f.visitor_id,
        f.session_id,
        f.item_id,
        f.transaction_id,
        f.available_at_event
    FROM fact_events f

    INNER JOIN dim_categories d
        ON f.category_id = d.category_id

    WHERE f.category_id IS NOT NULL
      AND d.root_category_id IS NOT NULL
),

root_metrics AS (
    SELECT
        root_category_id,

        COUNT(*) AS total_events,

        SUM(event_type = 'view') AS view_events,
        SUM(event_type = 'addtocart') AS cart_events,
        SUM(event_type = 'transaction') AS transaction_events,

        COUNT(DISTINCT visitor_id) AS unique_visitors,
        COUNT(DISTINCT session_id) AS unique_sessions,
        COUNT(DISTINCT item_id) AS distinct_products,

        COUNT(DISTINCT CASE
            WHEN event_type = 'view'
            THEN visitor_id
        END) AS viewing_visitors,

        COUNT(DISTINCT CASE
            WHEN event_type = 'addtocart'
            THEN visitor_id
        END) AS cart_visitors,

        COUNT(DISTINCT CASE
            WHEN event_type = 'transaction'
            THEN visitor_id
        END) AS purchasing_visitors,

        COUNT(DISTINCT CASE
            WHEN event_type = 'view'
            THEN session_id
        END) AS viewing_sessions,

        COUNT(DISTINCT CASE
            WHEN event_type = 'addtocart'
            THEN session_id
        END) AS cart_sessions,

        COUNT(DISTINCT CASE
            WHEN event_type = 'transaction'
            THEN session_id
        END) AS purchasing_sessions,

        COUNT(DISTINCT CASE
            WHEN event_type = 'transaction'
            THEN transaction_id
        END) AS distinct_transactions,

        COUNT(available_at_event)
            AS events_with_availability_metadata,

        SUM(available_at_event = 1)
            AS events_available,

        SUM(available_at_event = 0)
            AS events_unavailable

    FROM enriched_events

    GROUP BY root_category_id
),

market_totals AS (
    SELECT
        SUM(view_events) AS all_root_views,
        SUM(cart_events) AS all_root_carts,
        SUM(transaction_events) AS all_root_transaction_events
    FROM root_metrics
)

SELECT
    r.root_category_id,

    CONCAT(
        'Root Category ',
        r.root_category_id
    ) AS root_category_label,

    r.total_events,

    r.view_events,
    r.cart_events,
    r.transaction_events,

    r.unique_visitors,
    r.unique_sessions,
    r.distinct_products,

    r.viewing_visitors,
    r.cart_visitors,
    r.purchasing_visitors,

    r.viewing_sessions,
    r.cart_sessions,
    r.purchasing_sessions,

    r.distinct_transactions,

    r.events_with_availability_metadata,
    r.events_available,
    r.events_unavailable,

    ROUND(
        100.0 * r.cart_visitors
        / NULLIF(r.viewing_visitors, 0),
        2
    ) AS visitor_view_to_cart_pct,

    ROUND(
        100.0 * r.purchasing_visitors
        / NULLIF(r.cart_visitors, 0),
        2
    ) AS visitor_cart_to_purchase_pct,

    ROUND(
        100.0 * r.purchasing_visitors
        / NULLIF(r.viewing_visitors, 0),
        2
    ) AS visitor_view_to_purchase_pct,

    ROUND(
        100.0 * r.cart_sessions
        / NULLIF(r.viewing_sessions, 0),
        2
    ) AS session_view_to_cart_pct,

    ROUND(
        100.0 * r.purchasing_sessions
        / NULLIF(r.cart_sessions, 0),
        2
    ) AS session_cart_to_purchase_pct,

    ROUND(
        100.0 * r.purchasing_sessions
        / NULLIF(r.viewing_sessions, 0),
        2
    ) AS session_view_to_purchase_pct,

    ROUND(
        100.0 * r.events_available
        / NULLIF(r.events_with_availability_metadata, 0),
        2
    ) AS availability_rate_pct,

    ROUND(
        100.0 * r.events_with_availability_metadata
        / NULLIF(r.total_events, 0),
        2
    ) AS availability_metadata_coverage_pct,

    ROUND(
        100.0 * r.view_events
        / NULLIF(m.all_root_views, 0),
        2
    ) AS marketplace_view_share_pct,

    ROUND(
        100.0 * r.cart_events
        / NULLIF(m.all_root_carts, 0),
        2
    ) AS marketplace_cart_share_pct,

    ROUND(
        100.0 * r.transaction_events
        / NULLIF(m.all_root_transaction_events, 0),
        2
    ) AS marketplace_transaction_share_pct

FROM root_metrics r

CROSS JOIN market_totals m;

ALTER TABLE mart_root_category_performance
ADD PRIMARY KEY (root_category_id);

CREATE INDEX idx_root_category_views
ON mart_root_category_performance (
    view_events
);

CREATE INDEX idx_root_category_conversion
ON mart_root_category_performance (
    visitor_view_to_purchase_pct
);

SELECT
    COUNT(*) AS root_categories,
    SUM(total_events) AS represented_events
FROM mart_root_category_performance;

SELECT
    root_category_id,
    root_category_label,
    view_events,
    cart_events,
    transaction_events,
    unique_visitors,
    visitor_view_to_cart_pct,
    visitor_cart_to_purchase_pct,
    visitor_view_to_purchase_pct,
    availability_rate_pct,
    marketplace_view_share_pct
FROM mart_root_category_performance
ORDER BY view_events DESC
LIMIT 10;

SELECT
    category_id,
    root_category_id,
    category_level,
    view_events,
    cart_events,
    transaction_events,
    unique_visitors,
    visitor_view_to_cart_pct,
    visitor_cart_to_purchase_pct,
    visitor_view_to_purchase_pct,
    availability_rate_pct
FROM mart_category_performance
ORDER BY view_events DESC
LIMIT 20;

WITH benchmark AS (
    SELECT
        100.0
        * SUM(purchasing_visitors)
        / NULLIF(SUM(viewing_visitors), 0)
            AS benchmark_view_to_purchase_pct
    FROM mart_category_performance
)

SELECT
    c.category_id,
    c.root_category_id,
    c.category_level,
    c.viewing_visitors,
    c.cart_visitors,
    c.purchasing_visitors,
    c.visitor_view_to_cart_pct,
    c.visitor_cart_to_purchase_pct,
    c.visitor_view_to_purchase_pct,
    c.availability_rate_pct,
    c.marketplace_view_share_pct
FROM mart_category_performance c

CROSS JOIN benchmark b

WHERE c.viewing_visitors >= 1000
  AND c.cart_visitors >= 20
  AND c.visitor_view_to_purchase_pct
      < b.benchmark_view_to_purchase_pct

ORDER BY
    c.marketplace_view_share_pct DESC,
    c.visitor_view_to_purchase_pct ASC

LIMIT 20;

SELECT
    category_id,
    root_category_id,
    category_level,
    viewing_visitors,
    cart_visitors,
    purchasing_visitors,
    visitor_view_to_cart_pct,
    visitor_cart_to_purchase_pct,
    visitor_view_to_purchase_pct,
    availability_rate_pct,
    marketplace_view_share_pct
FROM mart_category_performance

WHERE viewing_visitors >= 1000
  AND cart_visitors >= 50

ORDER BY
    visitor_view_to_purchase_pct DESC,
    viewing_visitors DESC

LIMIT 20;

SELECT
    root_category_id,
    root_category_label,
    availability_rate_pct,
    visitor_view_to_cart_pct,
    visitor_cart_to_purchase_pct,
    visitor_view_to_purchase_pct,
    viewing_visitors
FROM mart_root_category_performance
WHERE events_with_availability_metadata > 0
ORDER BY availability_rate_pct ASC;

SELECT
    category_id,
    root_category_id,
    viewing_visitors,
    view_events,
    availability_rate_pct,
    visitor_view_to_cart_pct,
    visitor_view_to_purchase_pct
FROM mart_category_performance

WHERE viewing_visitors >= 1000
  AND availability_metadata_coverage_pct >= 70
  AND availability_rate_pct < 90

ORDER BY
    view_events DESC,
    availability_rate_pct ASC

LIMIT 20;

ALTER TABLE mart_category_performance
ADD COLUMN performance_segment VARCHAR(50) NULL;

SET SQL_SAFE_UPDATES = 0;

WITH ranked_metrics AS (
    SELECT
        category_id,
        viewing_visitors,
        visitor_view_to_purchase_pct,

        ROW_NUMBER() OVER (
            ORDER BY viewing_visitors
        ) AS traffic_rank,

        ROW_NUMBER() OVER (
            ORDER BY visitor_view_to_purchase_pct
        ) AS conversion_rank,

        COUNT(*) OVER () AS category_count

    FROM mart_category_performance

    WHERE viewing_visitors >= 100
      AND visitor_view_to_purchase_pct IS NOT NULL
),

median_values AS (
    SELECT
        AVG(CASE
            WHEN traffic_rank IN (
                FLOOR((category_count + 1) / 2),
                FLOOR((category_count + 2) / 2)
            )
            THEN viewing_visitors
        END) AS median_viewing_visitors,

        AVG(CASE
            WHEN conversion_rank IN (
                FLOOR((category_count + 1) / 2),
                FLOOR((category_count + 2) / 2)
            )
            THEN visitor_view_to_purchase_pct
        END) AS median_conversion_pct

    FROM ranked_metrics
)

UPDATE mart_category_performance c

CROSS JOIN median_values m

SET c.performance_segment =
    CASE
        WHEN c.viewing_visitors < 100
            THEN 'Insufficient volume'

        WHEN c.viewing_visitors
                >= m.median_viewing_visitors
         AND c.visitor_view_to_purchase_pct
                >= m.median_conversion_pct
            THEN 'High traffic / High conversion'

        WHEN c.viewing_visitors
                >= m.median_viewing_visitors
         AND c.visitor_view_to_purchase_pct
                < m.median_conversion_pct
            THEN 'High traffic / Low conversion'

        WHEN c.viewing_visitors
                < m.median_viewing_visitors
         AND c.visitor_view_to_purchase_pct
                >= m.median_conversion_pct
            THEN 'Low traffic / High conversion'

        ELSE 'Low traffic / Low conversion'
    END;
    
SET SQL_SAFE_UPDATES = 1;

SELECT
    performance_segment,
    COUNT(*) AS category_count,
    SUM(view_events) AS total_views,
    SUM(transaction_events) AS total_transaction_events
FROM mart_category_performance
GROUP BY performance_segment
ORDER BY category_count DESC;

SELECT
    category_id,
    root_category_id,
    category_level,
    viewing_visitors,
    view_events,
    cart_visitors,
    purchasing_visitors,
    visitor_view_to_cart_pct,
    visitor_cart_to_purchase_pct,
    visitor_view_to_purchase_pct,
    availability_rate_pct,
    performance_segment
FROM mart_category_performance

WHERE performance_segment = 'High traffic / Low conversion'

ORDER BY viewing_visitors DESC

LIMIT 20;

SELECT
    COUNT(*) AS represented_categories,
    COUNT(DISTINCT root_category_id) AS root_categories,
    SUM(total_events) AS represented_events
FROM mart_category_performance;

SELECT *
FROM mart_root_category_performance
ORDER BY view_events DESC
LIMIT 10;

SELECT
    performance_segment,
    COUNT(*) AS category_count
FROM mart_category_performance
GROUP BY performance_segment;

SELECT
    category_id,
    root_category_id,
    viewing_visitors,
    visitor_view_to_cart_pct,
    visitor_cart_to_purchase_pct,
    visitor_view_to_purchase_pct,
    availability_rate_pct
FROM mart_category_performance
WHERE performance_segment = 'High traffic / Low conversion'
ORDER BY viewing_visitors DESC
LIMIT 15;

SELECT
    ROUND(SUM(marketplace_view_share_pct), 2)
        AS view_share_check,
    ROUND(SUM(marketplace_cart_share_pct), 2)
        AS cart_share_check,
    ROUND(SUM(marketplace_transaction_event_share_pct), 2)
        AS transaction_share_check
FROM mart_category_performance;

USE retailrocket_analytics;

DROP TABLE IF EXISTS mart_product_performance;

CREATE TABLE mart_product_performance AS
WITH product_events AS (
    SELECT
        f.item_id,

        COUNT(*) AS total_events,

        SUM(f.event_type = 'view') AS view_events,
        SUM(f.event_type = 'addtocart') AS cart_events,
        SUM(f.event_type = 'transaction') AS transaction_events,

        COUNT(DISTINCT f.visitor_id) AS unique_visitors,
        COUNT(DISTINCT f.session_id) AS unique_sessions,

        COUNT(DISTINCT CASE
            WHEN f.event_type = 'view'
            THEN f.visitor_id
        END) AS viewing_visitors,

        COUNT(DISTINCT CASE
            WHEN f.event_type = 'addtocart'
            THEN f.visitor_id
        END) AS cart_visitors,

        COUNT(DISTINCT CASE
            WHEN f.event_type = 'transaction'
            THEN f.visitor_id
        END) AS purchasing_visitors,

        COUNT(DISTINCT CASE
            WHEN f.event_type = 'view'
            THEN f.session_id
        END) AS viewing_sessions,

        COUNT(DISTINCT CASE
            WHEN f.event_type = 'addtocart'
            THEN f.session_id
        END) AS cart_sessions,

        COUNT(DISTINCT CASE
            WHEN f.event_type = 'transaction'
            THEN f.session_id
        END) AS purchasing_sessions,

        COUNT(DISTINCT CASE
            WHEN f.event_type = 'transaction'
            THEN f.transaction_id
        END) AS distinct_transactions,

        COUNT(f.category_id) AS events_with_category,

        COUNT(f.available_at_event)
            AS events_with_availability_metadata,

        SUM(f.available_at_event = 1)
            AS events_available,

        SUM(f.available_at_event = 0)
            AS events_unavailable,

        MIN(f.event_timestamp) AS first_event_at,
        MAX(f.event_timestamp) AS last_event_at

    FROM fact_events f
    GROUP BY f.item_id
),

market_totals AS (
    SELECT
        SUM(view_events) AS all_product_views,
        SUM(cart_events) AS all_product_carts,
        SUM(transaction_events) AS all_product_transactions
    FROM product_events
)

SELECT
    p.item_id,

    d.latest_category_id AS category_id,
    c.root_category_id,
    c.category_level,

    p.total_events,
    p.view_events,
    p.cart_events,
    p.transaction_events,

    p.unique_visitors,
    p.unique_sessions,

    p.viewing_visitors,
    p.cart_visitors,
    p.purchasing_visitors,

    p.viewing_sessions,
    p.cart_sessions,
    p.purchasing_sessions,

    p.distinct_transactions,

    p.events_with_category,
    p.events_with_availability_metadata,
    p.events_available,
    p.events_unavailable,

    p.first_event_at,
    p.last_event_at,

    ROUND(
        100.0 * p.cart_visitors
        / NULLIF(p.viewing_visitors, 0),
        2
    ) AS visitor_view_to_cart_pct,

    ROUND(
        100.0 * p.purchasing_visitors
        / NULLIF(p.cart_visitors, 0),
        2
    ) AS visitor_cart_to_purchase_pct,

    ROUND(
        100.0 * p.purchasing_visitors
        / NULLIF(p.viewing_visitors, 0),
        2
    ) AS visitor_view_to_purchase_pct,

    ROUND(
        100.0 * p.cart_sessions
        / NULLIF(p.viewing_sessions, 0),
        2
    ) AS session_view_to_cart_pct,

    ROUND(
        100.0 * p.purchasing_sessions
        / NULLIF(p.cart_sessions, 0),
        2
    ) AS session_cart_to_purchase_pct,

    ROUND(
        100.0 * p.purchasing_sessions
        / NULLIF(p.viewing_sessions, 0),
        2
    ) AS session_view_to_purchase_pct,

    ROUND(
        100.0 * p.cart_events
        / NULLIF(p.view_events, 0),
        2
    ) AS event_view_to_cart_pct,

    ROUND(
        100.0 * p.transaction_events
        / NULLIF(p.cart_events, 0),
        2
    ) AS event_cart_to_transaction_pct,

    ROUND(
        100.0 * p.transaction_events
        / NULLIF(p.view_events, 0),
        2
    ) AS event_view_to_transaction_pct,

    ROUND(
        100.0 * p.events_available
        / NULLIF(p.events_with_availability_metadata, 0),
        2
    ) AS availability_rate_pct,

    ROUND(
        100.0 * p.events_with_availability_metadata
        / NULLIF(p.total_events, 0),
        2
    ) AS availability_metadata_coverage_pct,

    ROUND(
        100.0 * p.events_with_category
        / NULLIF(p.total_events, 0),
        2
    ) AS category_metadata_coverage_pct,

    ROUND(
        100.0 * p.view_events
        / NULLIF(m.all_product_views, 0),
        5
    ) AS marketplace_view_share_pct,

    ROUND(
        100.0 * p.cart_events
        / NULLIF(m.all_product_carts, 0),
        5
    ) AS marketplace_cart_share_pct,

    ROUND(
        100.0 * p.transaction_events
        / NULLIF(m.all_product_transactions, 0),
        5
    ) AS marketplace_transaction_share_pct

FROM product_events p

LEFT JOIN dim_products d
    ON p.item_id = d.item_id

LEFT JOIN dim_categories c
    ON d.latest_category_id = c.category_id

CROSS JOIN market_totals m;

ALTER TABLE mart_product_performance
ADD PRIMARY KEY (item_id);

CREATE INDEX idx_product_performance_category
ON mart_product_performance (
    category_id
);

CREATE INDEX idx_product_performance_root
ON mart_product_performance (
    root_category_id
);

CREATE INDEX idx_product_performance_views
ON mart_product_performance (
    view_events
);

CREATE INDEX idx_product_performance_conversion
ON mart_product_performance (
    visitor_view_to_purchase_pct
);

SELECT
    COUNT(*) AS represented_products,
    SUM(total_events) AS represented_events,
    SUM(view_events) AS represented_views,
    SUM(cart_events) AS represented_carts,
    SUM(transaction_events) AS represented_transactions
FROM mart_product_performance;

SELECT
    (SELECT COUNT(DISTINCT item_id)
     FROM fact_events) AS fact_products,

    (SELECT COUNT(*)
     FROM mart_product_performance) AS mart_products,

    (SELECT COUNT(*)
     FROM fact_events) AS fact_events,

    (SELECT SUM(total_events)
     FROM mart_product_performance) AS mart_events;
     
SELECT
    ROUND(SUM(marketplace_view_share_pct), 2)
        AS view_share_check,

    ROUND(SUM(marketplace_cart_share_pct), 2)
        AS cart_share_check,

    ROUND(SUM(marketplace_transaction_share_pct), 2)
        AS transaction_share_check
FROM mart_product_performance;

SELECT
    item_id,
    category_id,
    root_category_id,
    view_events,
    cart_events,
    transaction_events,
    viewing_visitors,
    visitor_view_to_cart_pct,
    visitor_cart_to_purchase_pct,
    visitor_view_to_purchase_pct,
    availability_rate_pct,
    marketplace_view_share_pct
FROM mart_product_performance
ORDER BY view_events DESC
LIMIT 20;

SELECT
    item_id,
    category_id,
    root_category_id,
    viewing_visitors,
    view_events,
    cart_visitors,
    cart_events,
    purchasing_visitors,
    availability_rate_pct,
    availability_metadata_coverage_pct,
    marketplace_view_share_pct
FROM mart_product_performance

WHERE viewing_visitors >= 100
  AND purchasing_visitors = 0

ORDER BY
    viewing_visitors DESC,
    view_events DESC

LIMIT 30;

SELECT
    item_id,
    category_id,
    root_category_id,
    viewing_visitors,
    cart_visitors,
    purchasing_visitors,
    visitor_view_to_cart_pct,
    visitor_cart_to_purchase_pct,
    visitor_view_to_purchase_pct,
    availability_rate_pct
FROM mart_product_performance

WHERE viewing_visitors >= 250
  AND cart_visitors >= 5
  AND visitor_view_to_cart_pct < 2

ORDER BY viewing_visitors DESC
LIMIT 30;

SELECT
    item_id,
    category_id,
    root_category_id,
    viewing_visitors,
    cart_visitors,
    purchasing_visitors,
    visitor_view_to_cart_pct,
    visitor_cart_to_purchase_pct,
    visitor_view_to_purchase_pct,
    availability_rate_pct
FROM mart_product_performance

WHERE cart_visitors >= 30
  AND visitor_cart_to_purchase_pct < 20

ORDER BY cart_visitors DESC
LIMIT 30;

SELECT
    p.item_id,
    p.category_id,
    p.root_category_id,

    p.viewing_visitors,
    p.purchasing_visitors,

    p.visitor_view_to_purchase_pct
        AS product_conversion_pct,

    c.visitor_view_to_purchase_pct
        AS category_conversion_pct,

    ROUND(
        p.visitor_view_to_purchase_pct
        - c.visitor_view_to_purchase_pct,
        2
    ) AS conversion_lift_vs_category_pp,

    p.availability_rate_pct

FROM mart_product_performance p

INNER JOIN mart_category_performance c
    ON p.category_id = c.category_id

WHERE p.viewing_visitors >= 100
  AND p.visitor_view_to_purchase_pct IS NOT NULL

ORDER BY
    conversion_lift_vs_category_pp DESC,
    p.viewing_visitors DESC

LIMIT 30;

SELECT
    p.item_id,
    p.category_id,
    p.root_category_id,

    p.viewing_visitors,
    p.cart_visitors,
    p.purchasing_visitors,

    p.visitor_view_to_cart_pct,
    p.visitor_cart_to_purchase_pct,

    p.visitor_view_to_purchase_pct
        AS product_conversion_pct,

    c.visitor_view_to_purchase_pct
        AS category_conversion_pct,

    ROUND(
        p.visitor_view_to_purchase_pct
        - c.visitor_view_to_purchase_pct,
        2
    ) AS conversion_gap_vs_category_pp,

    p.availability_rate_pct

FROM mart_product_performance p

INNER JOIN mart_category_performance c
    ON p.category_id = c.category_id

WHERE p.viewing_visitors >= 250
  AND p.visitor_view_to_purchase_pct
      < c.visitor_view_to_purchase_pct

ORDER BY
    p.viewing_visitors DESC,
    conversion_gap_vs_category_pp ASC

LIMIT 30;

ALTER TABLE mart_product_performance
ADD COLUMN product_segment VARCHAR(60) NULL;

SET SQL_SAFE_UPDATES = 0;

WITH ranked_metrics AS (
    SELECT
        item_id,
        viewing_visitors,
        visitor_view_to_purchase_pct,

        ROW_NUMBER() OVER (
            ORDER BY viewing_visitors
        ) AS traffic_rank,

        ROW_NUMBER() OVER (
            ORDER BY visitor_view_to_purchase_pct
        ) AS conversion_rank,

        COUNT(*) OVER () AS product_count

    FROM mart_product_performance

    WHERE viewing_visitors >= 25
      AND visitor_view_to_purchase_pct IS NOT NULL
),

median_values AS (
    SELECT
        AVG(CASE
            WHEN traffic_rank IN (
                FLOOR((product_count + 1) / 2),
                FLOOR((product_count + 2) / 2)
            )
            THEN viewing_visitors
        END) AS median_viewing_visitors,

        AVG(CASE
            WHEN conversion_rank IN (
                FLOOR((product_count + 1) / 2),
                FLOOR((product_count + 2) / 2)
            )
            THEN visitor_view_to_purchase_pct
        END) AS median_conversion_pct

    FROM ranked_metrics
)

UPDATE mart_product_performance p

CROSS JOIN median_values m

SET p.product_segment =
    CASE
        WHEN p.viewing_visitors < 25
            THEN 'Insufficient volume'

        WHEN p.purchasing_visitors = 0
         AND p.viewing_visitors
                >= m.median_viewing_visitors
            THEN 'High traffic / No purchases'

        WHEN p.viewing_visitors
                >= m.median_viewing_visitors
         AND p.visitor_view_to_purchase_pct
                >= m.median_conversion_pct
            THEN 'High traffic / High conversion'

        WHEN p.viewing_visitors
                >= m.median_viewing_visitors
         AND p.visitor_view_to_purchase_pct
                < m.median_conversion_pct
            THEN 'High traffic / Low conversion'

        WHEN p.viewing_visitors
                < m.median_viewing_visitors
         AND p.visitor_view_to_purchase_pct
                >= m.median_conversion_pct
            THEN 'Low traffic / High conversion'

        ELSE 'Low traffic / Low conversion'
    END;
    
SET SQL_SAFE_UPDATES = 1;

SELECT
    product_segment,
    COUNT(*) AS product_count,
    SUM(view_events) AS total_views,
    SUM(transaction_events) AS transaction_events
FROM mart_product_performance
GROUP BY product_segment
ORDER BY product_count DESC;

ALTER TABLE mart_product_performance
ADD COLUMN expected_purchasers_at_category_rate DECIMAL(12,2) NULL,
ADD COLUMN estimated_purchaser_gap DECIMAL(12,2) NULL;

SET SQL_SAFE_UPDATES = 0;

UPDATE mart_product_performance p

INNER JOIN mart_category_performance c
    ON p.category_id = c.category_id

SET
    p.expected_purchasers_at_category_rate =
        p.viewing_visitors
        * c.visitor_view_to_purchase_pct
        / 100.0,

    p.estimated_purchaser_gap =
        GREATEST(
            p.viewing_visitors
            * c.visitor_view_to_purchase_pct
            / 100.0
            - p.purchasing_visitors,
            0
        );
        
SET SQL_SAFE_UPDATES = 1;

SELECT
    item_id,
    category_id,
    root_category_id,

    viewing_visitors,
    purchasing_visitors,

    visitor_view_to_purchase_pct,

    expected_purchasers_at_category_rate,
    estimated_purchaser_gap,

    availability_rate_pct,
    product_segment

FROM mart_product_performance

WHERE viewing_visitors >= 100

ORDER BY estimated_purchaser_gap DESC

LIMIT 30;

SELECT
    COUNT(*) AS represented_products,
    SUM(total_events) AS represented_events
FROM mart_product_performance;

SELECT
    product_segment,
    COUNT(*) AS product_count,
    SUM(view_events) AS total_views,
    SUM(transaction_events) AS transactions
FROM mart_product_performance
GROUP BY product_segment;

SELECT
    item_id,
    category_id,
    viewing_visitors,
    purchasing_visitors,
    visitor_view_to_cart_pct,
    visitor_cart_to_purchase_pct,
    visitor_view_to_purchase_pct,
    availability_rate_pct,
    estimated_purchaser_gap
FROM mart_product_performance
WHERE viewing_visitors >= 100
ORDER BY estimated_purchaser_gap DESC
LIMIT 20;

SELECT
    item_id,
    category_id,
    viewing_visitors,
    cart_visitors,
    purchasing_visitors,
    availability_rate_pct
FROM mart_product_performance
WHERE viewing_visitors >= 100
  AND purchasing_visitors = 0
ORDER BY viewing_visitors DESC
LIMIT 20;

SELECT
    item_id,
    category_id,
    viewing_visitors,
    cart_visitors,
    purchasing_visitors,
    availability_rate_pct
FROM mart_product_performance
WHERE viewing_visitors >= 100
  AND purchasing_visitors = 0
ORDER BY viewing_visitors DESC
LIMIT 20;

SELECT
    100.0 * SUM(view_events)
        / (
            SELECT SUM(event_type = 'view')
            FROM fact_events
        ) AS exact_view_share_pct,

    100.0 * SUM(cart_events)
        / (
            SELECT SUM(event_type = 'addtocart')
            FROM fact_events
        ) AS exact_cart_share_pct,

    100.0 * SUM(transaction_events)
        / (
            SELECT SUM(event_type = 'transaction')
            FROM fact_events
        ) AS exact_transaction_share_pct

FROM mart_product_performance;

SET SQL_SAFE_UPDATES = 0;

DROP TEMPORARY TABLE IF EXISTS tmp_product_benchmarks;

CREATE TEMPORARY TABLE tmp_product_benchmarks AS
WITH eligible_products AS (
    SELECT
        item_id,
        viewing_visitors,
        visitor_view_to_purchase_pct,

        ROW_NUMBER() OVER (
            ORDER BY viewing_visitors
        ) AS traffic_rank,

        COUNT(*) OVER () AS traffic_count

    FROM mart_product_performance

    WHERE viewing_visitors >= 25
),

purchasing_products AS (
    SELECT
        item_id,
        visitor_view_to_purchase_pct,

        ROW_NUMBER() OVER (
            ORDER BY visitor_view_to_purchase_pct
        ) AS conversion_rank,

        COUNT(*) OVER () AS conversion_count

    FROM mart_product_performance

    WHERE viewing_visitors >= 25
      AND purchasing_visitors > 0
      AND visitor_view_to_purchase_pct IS NOT NULL
),

traffic_median AS (
    SELECT
        AVG(viewing_visitors) AS median_viewing_visitors
    FROM eligible_products
    WHERE traffic_rank IN (
        FLOOR((traffic_count + 1) / 2),
        FLOOR((traffic_count + 2) / 2)
    )
),

conversion_median AS (
    SELECT
        AVG(visitor_view_to_purchase_pct)
            AS median_positive_conversion_pct
    FROM purchasing_products
    WHERE conversion_rank IN (
        FLOOR((conversion_count + 1) / 2),
        FLOOR((conversion_count + 2) / 2)
    )
)

SELECT
    t.median_viewing_visitors,
    c.median_positive_conversion_pct
FROM traffic_median t
CROSS JOIN conversion_median c;

SELECT *
FROM tmp_product_benchmarks;

UPDATE mart_product_performance p
CROSS JOIN tmp_product_benchmarks b

SET p.product_segment =
    CASE
        WHEN p.viewing_visitors < 25
            THEN 'Insufficient volume'

        WHEN p.purchasing_visitors = 0
         AND p.viewing_visitors >= b.median_viewing_visitors
            THEN 'High traffic / No purchases'

        WHEN p.purchasing_visitors = 0
         AND p.viewing_visitors < b.median_viewing_visitors
            THEN 'Low traffic / No purchases'

        WHEN p.viewing_visitors >= b.median_viewing_visitors
         AND p.visitor_view_to_purchase_pct
                >= b.median_positive_conversion_pct
            THEN 'High traffic / High conversion'

        WHEN p.viewing_visitors >= b.median_viewing_visitors
         AND p.visitor_view_to_purchase_pct
                < b.median_positive_conversion_pct
            THEN 'High traffic / Low conversion'

        WHEN p.viewing_visitors < b.median_viewing_visitors
         AND p.visitor_view_to_purchase_pct
                >= b.median_positive_conversion_pct
            THEN 'Low traffic / High conversion'

        ELSE 'Low traffic / Low conversion'
    END;
    
SET SQL_SAFE_UPDATES = 1;

SELECT
    product_segment,
    COUNT(*) AS product_count,
    SUM(view_events) AS total_views,
    SUM(cart_events) AS total_cart_events,
    SUM(transaction_events) AS total_transaction_events
FROM mart_product_performance
GROUP BY product_segment
ORDER BY product_count DESC;

DROP TABLE IF EXISTS mart_visitor_daily_activity;

CREATE TABLE mart_visitor_daily_activity AS
SELECT
    visitor_id,
    event_date,

    COUNT(*) AS total_events,

    SUM(event_type = 'view') AS view_events,

    SUM(event_type = 'addtocart') AS cart_events,

    SUM(event_type = 'transaction') AS transaction_events,

    COUNT(DISTINCT session_id) AS sessions,

    COUNT(DISTINCT item_id) AS distinct_items,

    COUNT(DISTINCT CASE
        WHEN event_type = 'transaction'
        THEN transaction_id
    END) AS distinct_transactions,

    MAX(event_type = 'addtocart') AS carted_flag,

    MAX(event_type = 'transaction') AS purchased_flag

FROM fact_events

GROUP BY
    visitor_id,
    event_date;
    
ALTER TABLE mart_visitor_daily_activity
ADD PRIMARY KEY (
    visitor_id,
    event_date
);

CREATE INDEX idx_visitor_daily_date
ON mart_visitor_daily_activity (
    event_date
);

CREATE INDEX idx_visitor_daily_purchase
ON mart_visitor_daily_activity (
    purchased_flag
);

SELECT
    COUNT(*) AS visitor_day_rows,
    COUNT(DISTINCT visitor_id) AS represented_visitors,
    MIN(event_date) AS first_date,
    MAX(event_date) AS last_date,
    SUM(total_events) AS represented_events
FROM mart_visitor_daily_activity;

DROP TABLE IF EXISTS mart_visitor_cohorts;

CREATE TABLE mart_visitor_cohorts AS
SELECT
    visitor_id,
    MIN(event_date) AS first_activity_date,

    DATE_SUB(
        MIN(event_date),
        INTERVAL WEEKDAY(MIN(event_date)) DAY
    ) AS acquisition_week,

    DATE_FORMAT(
        DATE_SUB(
            MIN(event_date),
            INTERVAL WEEKDAY(MIN(event_date)) DAY
        ),
        '%Y-%m-%d'
    ) AS acquisition_week_label,

    MIN(CASE
        WHEN purchased_flag = 1
        THEN event_date
    END) AS first_purchase_date,

    MAX(purchased_flag) AS ever_purchased_flag

FROM mart_visitor_daily_activity

GROUP BY visitor_id;

ALTER TABLE mart_visitor_cohorts
ADD PRIMARY KEY (visitor_id);

CREATE INDEX idx_visitor_cohorts_week
ON mart_visitor_cohorts (
    acquisition_week
);

CREATE INDEX idx_visitor_cohorts_purchase
ON mart_visitor_cohorts (
    ever_purchased_flag
);

SELECT
    COUNT(*) AS represented_visitors,
    MIN(acquisition_week) AS first_acquisition_week,
    MAX(acquisition_week) AS last_acquisition_week,
    SUM(ever_purchased_flag) AS purchasing_visitors
FROM mart_visitor_cohorts;

DROP TABLE IF EXISTS mart_visitor_weekly_activity;

CREATE TABLE mart_visitor_weekly_activity AS
SELECT
    a.visitor_id,
    c.acquisition_week,

    DATE_SUB(
        a.event_date,
        INTERVAL WEEKDAY(a.event_date) DAY
    ) AS activity_week,

    TIMESTAMPDIFF(
        WEEK,
        c.acquisition_week,
        DATE_SUB(
            a.event_date,
            INTERVAL WEEKDAY(a.event_date) DAY
        )
    ) AS weeks_since_acquisition,

    SUM(a.total_events) AS total_events,
    SUM(a.view_events) AS view_events,
    SUM(a.cart_events) AS cart_events,
    SUM(a.transaction_events) AS transaction_events,
    SUM(a.sessions) AS sessions,
    SUM(a.distinct_transactions) AS transactions,

    MAX(a.carted_flag) AS carted_flag,
    MAX(a.purchased_flag) AS purchased_flag

FROM mart_visitor_daily_activity a

INNER JOIN mart_visitor_cohorts c
    ON a.visitor_id = c.visitor_id

GROUP BY
    a.visitor_id,
    c.acquisition_week,
    activity_week,
    weeks_since_acquisition;
    
ALTER TABLE mart_visitor_weekly_activity
ADD PRIMARY KEY (
    visitor_id,
    activity_week
);

CREATE INDEX idx_weekly_activity_cohort
ON mart_visitor_weekly_activity (
    acquisition_week,
    weeks_since_acquisition
);

CREATE INDEX idx_weekly_activity_purchase
ON mart_visitor_weekly_activity (
    purchased_flag
);

SELECT
    COUNT(*) AS visitor_week_rows,
    COUNT(DISTINCT visitor_id) AS represented_visitors,
    MIN(weeks_since_acquisition) AS minimum_week,
    MAX(weeks_since_acquisition) AS maximum_week,
    SUM(total_events) AS represented_events
FROM mart_visitor_weekly_activity;

DROP TABLE IF EXISTS mart_weekly_retention;

CREATE TABLE mart_weekly_retention AS
WITH cohort_sizes AS (
    SELECT
        acquisition_week,
        COUNT(*) AS cohort_size
    FROM mart_visitor_cohorts
    GROUP BY acquisition_week
),

retained_visitors AS (
    SELECT
        acquisition_week,
        weeks_since_acquisition,
        COUNT(DISTINCT visitor_id) AS retained_visitors
    FROM mart_visitor_weekly_activity
    GROUP BY
        acquisition_week,
        weeks_since_acquisition
)

SELECT
    r.acquisition_week,
    DATE_FORMAT(
        r.acquisition_week,
        '%Y-%m-%d'
    ) AS acquisition_week_label,

    r.weeks_since_acquisition,
    c.cohort_size,
    r.retained_visitors,

    ROUND(
        100.0 * r.retained_visitors
        / NULLIF(c.cohort_size, 0),
        2
    ) AS retention_rate_pct

FROM retained_visitors r

INNER JOIN cohort_sizes c
    ON r.acquisition_week = c.acquisition_week;
    
ALTER TABLE mart_weekly_retention
ADD PRIMARY KEY (
    acquisition_week,
    weeks_since_acquisition
);

SELECT
    acquisition_week,
    cohort_size,
    MAX(CASE
        WHEN weeks_since_acquisition = 0
        THEN retained_visitors
    END) AS week_0_visitors,
    MAX(CASE
        WHEN weeks_since_acquisition = 0
        THEN retention_rate_pct
    END) AS week_0_retention_pct
FROM mart_weekly_retention
GROUP BY
    acquisition_week,
    cohort_size
ORDER BY acquisition_week;

SELECT
    weeks_since_acquisition,

    SUM(retained_visitors) AS retained_visitors,

    SUM(cohort_size) AS eligible_cohort_population,

    ROUND(
        100.0 * SUM(retained_visitors)
        / NULLIF(SUM(cohort_size), 0),
        2
    ) AS weighted_retention_rate_pct

FROM mart_weekly_retention

GROUP BY weeks_since_acquisition

ORDER BY weeks_since_acquisition;

DROP TABLE IF EXISTS mart_weekly_retention_adjusted;

CREATE TABLE mart_weekly_retention_adjusted AS
WITH dataset_end AS (
    SELECT MAX(event_date) AS final_event_date
    FROM fact_events
),

eligible_retention AS (
    SELECT
        r.*
    FROM mart_weekly_retention r
    CROSS JOIN dataset_end d

    WHERE DATE_ADD(
        r.acquisition_week,
        INTERVAL r.weeks_since_acquisition WEEK
    ) <= d.final_event_date
)

SELECT
    weeks_since_acquisition,
    COUNT(DISTINCT acquisition_week) AS eligible_cohorts,
    SUM(retained_visitors) AS retained_visitors,
    SUM(cohort_size) AS eligible_visitors,

    ROUND(
        100.0 * SUM(retained_visitors)
        / NULLIF(SUM(cohort_size), 0),
        2
    ) AS adjusted_retention_rate_pct

FROM eligible_retention

GROUP BY weeks_since_acquisition;

ALTER TABLE mart_weekly_retention_adjusted
ADD PRIMARY KEY (weeks_since_acquisition);

SELECT *
FROM mart_weekly_retention_adjusted
ORDER BY weeks_since_acquisition;

DROP TABLE IF EXISTS mart_purchase_retention;

CREATE TABLE mart_purchase_retention AS
WITH purchaser_cohorts AS (
    SELECT
        visitor_id,
        DATE_SUB(
            first_purchase_date,
            INTERVAL WEEKDAY(first_purchase_date) DAY
        ) AS first_purchase_week
    FROM mart_visitor_cohorts
    WHERE ever_purchased_flag = 1
),

purchase_weeks AS (
    SELECT
        a.visitor_id,
        p.first_purchase_week,

        DATE_SUB(
            a.event_date,
            INTERVAL WEEKDAY(a.event_date) DAY
        ) AS purchase_activity_week,

        TIMESTAMPDIFF(
            WEEK,
            p.first_purchase_week,
            DATE_SUB(
                a.event_date,
                INTERVAL WEEKDAY(a.event_date) DAY
            )
        ) AS weeks_since_first_purchase

    FROM mart_visitor_daily_activity a

    INNER JOIN purchaser_cohorts p
        ON a.visitor_id = p.visitor_id

    WHERE a.purchased_flag = 1

    GROUP BY
        a.visitor_id,
        p.first_purchase_week,
        purchase_activity_week,
        weeks_since_first_purchase
),

purchaser_cohort_sizes AS (
    SELECT
        first_purchase_week,
        COUNT(*) AS purchaser_cohort_size
    FROM purchaser_cohorts
    GROUP BY first_purchase_week
),

repeat_purchasers AS (
    SELECT
        first_purchase_week,
        weeks_since_first_purchase,
        COUNT(DISTINCT visitor_id) AS purchasing_visitors
    FROM purchase_weeks
    GROUP BY
        first_purchase_week,
        weeks_since_first_purchase
)

SELECT
    r.first_purchase_week,
    r.weeks_since_first_purchase,
    c.purchaser_cohort_size,
    r.purchasing_visitors,

    ROUND(
        100.0 * r.purchasing_visitors
        / NULLIF(c.purchaser_cohort_size, 0),
        2
    ) AS purchase_retention_rate_pct

FROM repeat_purchasers r

INNER JOIN purchaser_cohort_sizes c
    ON r.first_purchase_week = c.first_purchase_week;
    
ALTER TABLE mart_purchase_retention
ADD PRIMARY KEY (
    first_purchase_week,
    weeks_since_first_purchase
);

SELECT
    weeks_since_first_purchase,
    SUM(purchasing_visitors) AS purchasing_visitors,
    SUM(purchaser_cohort_size) AS purchaser_population,

    ROUND(
        100.0 * SUM(purchasing_visitors)
        / NULLIF(SUM(purchaser_cohort_size), 0),
        2
    ) AS weighted_purchase_retention_pct

FROM mart_purchase_retention

GROUP BY weeks_since_first_purchase

ORDER BY weeks_since_first_purchase;

SELECT
    COUNT(*) AS represented_visitors,
    MIN(acquisition_week) AS first_cohort,
    MAX(acquisition_week) AS last_cohort,
    SUM(ever_purchased_flag) AS purchasing_visitors
FROM mart_visitor_cohorts;

SELECT *
FROM mart_weekly_retention_adjusted
ORDER BY weeks_since_acquisition;

SELECT
    acquisition_week,
    cohort_size,
    retention_rate_pct
FROM mart_weekly_retention
WHERE weeks_since_acquisition = 1
ORDER BY acquisition_week;

SELECT
    weeks_since_first_purchase,
    SUM(purchasing_visitors) AS purchasing_visitors,
    SUM(purchaser_cohort_size) AS purchaser_population,
    ROUND(
        100.0 * SUM(purchasing_visitors)
        / NULLIF(SUM(purchaser_cohort_size), 0),
        2
    ) AS purchase_retention_pct
FROM mart_purchase_retention
GROUP BY weeks_since_first_purchase
ORDER BY weeks_since_first_purchase;