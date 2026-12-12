-- ============================================================
-- 01_create_and_load_tables.sql
-- Project: E-commerce business analysis (Olist, Brazil)
-- Purpose: create the 9 tables and load the CSV files into them
-- Run this in pgAdmin's Query Tool while connected to the "olist" database
-- ============================================================

-- Lines starting with "--" are COMMENTS. PostgreSQL ignores them.
-- They are notes for humans.

-- ------------------------------------------------------------
-- STEP 0: start fresh (safe to re-run this whole file)
-- "DROP TABLE IF EXISTS" deletes a table only if it is already there.
-- ------------------------------------------------------------
DROP TABLE IF EXISTS order_reviews, order_payments, order_items, orders,
                     products, sellers, customers, geolocation,
                     category_translation CASCADE;

-- ------------------------------------------------------------
-- STEP 1: CREATE the empty tables
-- Each line inside the brackets = one column: name + data type.
--   TEXT       = words / codes
--   INT        = whole numbers (1, 2, 3)
--   NUMERIC    = numbers with decimals (58.90)
--   TIMESTAMP  = date + time (2017-10-02 10:56:33)
--   PRIMARY KEY = the column that uniquely identifies each row
-- Zip codes are TEXT (not INT) so "01037" keeps its leading zero.
-- ------------------------------------------------------------

CREATE TABLE customers (
    customer_id              TEXT PRIMARY KEY,
    customer_unique_id       TEXT,      -- same real person across many orders
    customer_zip_code_prefix TEXT,
    customer_city            TEXT,
    customer_state           TEXT
);

CREATE TABLE sellers (
    seller_id              TEXT PRIMARY KEY,
    seller_zip_code_prefix TEXT,
    seller_city            TEXT,
    seller_state           TEXT
);

CREATE TABLE products (
    product_id                 TEXT PRIMARY KEY,
    product_category_name      TEXT,
    product_name_length        INT,   -- original file misspells this as "lenght"
    product_description_length INT,
    product_photos_qty         INT,
    product_weight_g           INT,
    product_length_cm          INT,
    product_height_cm          INT,
    product_width_cm           INT
);

CREATE TABLE orders (
    order_id                      TEXT PRIMARY KEY,
    customer_id                   TEXT,
    order_status                  TEXT,
    order_purchase_timestamp      TIMESTAMP,
    order_approved_at             TIMESTAMP,
    order_delivered_carrier_date  TIMESTAMP,
    order_delivered_customer_date TIMESTAMP,
    order_estimated_delivery_date TIMESTAMP
);

CREATE TABLE order_items (
    order_id            TEXT,
    order_item_id       INT,          -- 1st, 2nd, 3rd item inside the same order
    product_id          TEXT,
    seller_id           TEXT,
    shipping_limit_date TIMESTAMP,
    price               NUMERIC(10,2),
    freight_value       NUMERIC(10,2),
    PRIMARY KEY (order_id, order_item_id)   -- the PAIR is unique
);

CREATE TABLE order_payments (
    order_id             TEXT,
    payment_sequential   INT,
    payment_type         TEXT,
    payment_installments INT,
    payment_value        NUMERIC(10,2),
    PRIMARY KEY (order_id, payment_sequential)
);

CREATE TABLE order_reviews (
    review_id               TEXT,     -- not unique in this dataset, so no primary key
    order_id                TEXT,
    review_score            INT,
    review_comment_title    TEXT,
    review_comment_message  TEXT,
    review_creation_date    TIMESTAMP,
    review_answer_timestamp TIMESTAMP
);

CREATE TABLE geolocation (
    geolocation_zip_code_prefix TEXT,
    geolocation_lat             NUMERIC,
    geolocation_lng             NUMERIC,
    geolocation_city            TEXT,
    geolocation_state           TEXT
);

CREATE TABLE category_translation (
    product_category_name         TEXT PRIMARY KEY,
    product_category_name_english TEXT
);

-- ------------------------------------------------------------
-- STEP 2: LOAD the CSV files into the tables
-- COPY = "read this file and put every row into this table"
--   FORMAT csv  -> the file is comma-separated
--   HEADER true -> skip the first line (it holds column names)
-- ------------------------------------------------------------

COPY customers      FROM 'F:/E-commerce business analysis/Data/olist_customers_dataset.csv'       WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
COPY sellers        FROM 'F:/E-commerce business analysis/Data/olist_sellers_dataset.csv'         WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
COPY products       FROM 'F:/E-commerce business analysis/Data/olist_products_dataset.csv'        WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
COPY orders         FROM 'F:/E-commerce business analysis/Data/olist_orders_dataset.csv'          WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
COPY order_items    FROM 'F:/E-commerce business analysis/Data/olist_order_items_dataset.csv'     WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
COPY order_payments FROM 'F:/E-commerce business analysis/Data/olist_order_payments_dataset.csv'  WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
COPY order_reviews  FROM 'F:/E-commerce business analysis/Data/olist_order_reviews_dataset.csv'   WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
COPY geolocation    FROM 'F:/E-commerce business analysis/Data/olist_geolocation_dataset.csv'     WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
COPY category_translation FROM 'F:/E-commerce business analysis/Data/product_category_name_translation.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');

-- ------------------------------------------------------------
-- STEP 3: CHECK — count the rows in every table
-- You should see roughly:
--   customers 99,441 | orders 99,441 | order_items 112,650
--   order_payments 103,886 | order_reviews 99,224 | products 32,951
--   sellers 3,095 | geolocation 1,000,163 | category_translation 71
-- ------------------------------------------------------------
SELECT 'customers' AS table_name, COUNT(*) AS row_count FROM customers
UNION ALL SELECT 'orders',               COUNT(*) FROM orders
UNION ALL SELECT 'order_items',          COUNT(*) FROM order_items
UNION ALL SELECT 'order_payments',       COUNT(*) FROM order_payments
UNION ALL SELECT 'order_reviews',        COUNT(*) FROM order_reviews
UNION ALL SELECT 'products',             COUNT(*) FROM products
UNION ALL SELECT 'sellers',              COUNT(*) FROM sellers
UNION ALL SELECT 'geolocation',          COUNT(*) FROM geolocation
UNION ALL SELECT 'category_translation', COUNT(*) FROM category_translation;
