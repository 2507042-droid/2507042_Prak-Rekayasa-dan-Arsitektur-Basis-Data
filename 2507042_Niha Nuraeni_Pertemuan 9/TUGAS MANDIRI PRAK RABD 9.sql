-- ==========================================================
-- TUGAS MANDIRI: LAPORAN REKAP PENJUALAN PER KATEGORI & WILAYAH
-- ==========================================================

-- 1. Skrip DDL Dataset Simulasi Proyek (Lewati jika tabel proyek sudah tersedia)
DROP MATERIALIZED VIEW IF EXISTS mv_laporan_penjualan_wilayah;
DROP VIEW IF EXISTS v_laporan_penjualan_wilayah;
DROP TABLE IF EXISTS order_items, orders, products, customers CASCADE;

CREATE TABLE customers (
    customer_id SERIAL PRIMARY KEY,
    customer_name VARCHAR(100) NOT NULL,
    region VARCHAR(50) NOT NULL
);

CREATE TABLE products (
    product_id SERIAL PRIMARY KEY,
    product_name VARCHAR(100) NOT NULL,
    category VARCHAR(50) NOT NULL,
    unit_price NUMERIC(12,2) NOT NULL
);

CREATE TABLE orders (
    order_id SERIAL PRIMARY KEY,
    customer_id INT REFERENCES customers(customer_id),
    order_date DATE NOT NULL,
    status VARCHAR(20) NOT NULL
);

CREATE TABLE order_items (
    item_id SERIAL PRIMARY KEY,
    order_id INT REFERENCES orders(order_id),
    product_id INT REFERENCES products(product_id),
    quantity INT NOT NULL,
    subtotal NUMERIC(12,2) NOT NULL
);

-- Generate data dummy volume menengah (2.000 pelanggan, 200 produk, 20.000 order, 80.000 item)
INSERT INTO customers (customer_name, region)
SELECT 'Pelanggan ' || i,
       CASE (i % 4) WHEN 0 THEN 'Jawa Barat' WHEN 1 THEN 'DKI Jakarta' WHEN 2 THEN 'Jawa Tengah' ELSE 'Jawa Timur' END
FROM generate_series(1, 2000) AS i;

INSERT INTO products (product_name, category, unit_price)
SELECT 'Produk ' || i,
       CASE (i % 3) WHEN 0 THEN 'Elektronik' WHEN 1 THEN 'Pakaian' ELSE 'Konsumsi' END,
       25000 + ((i % 20) * 5000)
FROM generate_series(1, 200) AS i;

INSERT INTO orders (customer_id, order_date, status)
SELECT (i % 2000) + 1, CURRENT_DATE - (i % 365), 'Completed'
FROM generate_series(1, 20000) AS i;

INSERT INTO order_items (order_id, product_id, quantity, subtotal)
SELECT (i % 20000) + 1, (i % 200) + 1, (i % 5) + 1, ((i % 5) + 1) * 50000
FROM generate_series(1, 80000) AS i;

ANALYZE customers;
ANALYZE products;
ANALYZE orders;
ANALYZE order_items;

-- 2. DDL Standard View (Baseline Kinerja Proyek)
CREATE VIEW v_laporan_penjualan_wilayah AS
SELECT
    c.region,
    p.category,
    COUNT(DISTINCT o.order_id) AS total_pesanan,
    SUM(oi.quantity) AS total_unit_terjual,
    SUM(oi.subtotal) AS total_omzet
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
JOIN order_items oi ON o.order_id = oi.order_id
JOIN products p ON oi.product_id = p.product_id
WHERE o.status = 'Completed'
GROUP BY c.region, p.category;

-- Eksekusi Baseline
EXPLAIN ANALYZE
SELECT * FROM v_laporan_penjualan_wilayah WHERE region = 'Jawa Barat';

-- 3. DDL Materialized View (Versi Optimasi)
CREATE MATERIALIZED VIEW mv_laporan_penjualan_wilayah AS
SELECT
    c.region,
    p.category,
    COUNT(DISTINCT o.order_id) AS total_pesanan,
    SUM(oi.quantity) AS total_unit_terjual,
    SUM(oi.subtotal) AS total_omzet
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
JOIN order_items oi ON o.order_id = oi.order_id
JOIN products p ON oi.product_id = p.product_id
WHERE o.status = 'Completed'
GROUP BY c.region, p.category;

CREATE INDEX idx_mv_penjualan_region ON mv_laporan_penjualan_wilayah(region);
ANALYZE mv_laporan_penjualan_wilayah;

-- Eksekusi Setelah Optimasi
EXPLAIN ANALYZE
SELECT * FROM mv_laporan_penjualan_wilayah WHERE region = 'Jawa Barat';