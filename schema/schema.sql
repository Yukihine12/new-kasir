-- ==========================================
-- 1. ENUM TYPES (Untuk konsistensi data)
-- ==========================================
CREATE TYPE user_role AS ENUM ('owner', 'kasir');
CREATE TYPE order_status_type AS ENUM ('pending', 'diproses', 'selesai', 'dibatalkan');
CREATE TYPE payment_method_type AS ENUM ('cash', 'qris', 'transfer', 'debit', 'kredit');
CREATE TYPE payment_status_type AS ENUM ('pending', 'paid', 'failed', 'refunded');

-- ==========================================
-- 2. TABLES
-- ==========================================

-- Tabel Users (Akun owner/kasir)
CREATE TABLE users (
    user_id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(150) UNIQUE NOT NULL,
    password_hash TEXT NOT NULL,
    role user_role NOT NULL DEFAULT 'kasir',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Tabel Products (Master menu dan harga)
CREATE TABLE products (
    product_id SERIAL PRIMARY KEY,
    product_name VARCHAR(150) NOT NULL,
    category VARCHAR(100) NOT NULL,
    price NUMERIC(12, 2) NOT NULL CHECK (price >= 0),
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Tabel Orders (Header pesanan)
-- Relasi: Satu user dapat membuat banyak order (users 1 -> N orders)
CREATE TABLE orders (
    order_id SERIAL PRIMARY KEY,
    queue_number VARCHAR(20) NOT NULL,
    order_time TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    total_amount NUMERIC(12, 2) NOT NULL DEFAULT 0 CHECK (total_amount >= 0),
    order_status order_status_type NOT NULL DEFAULT 'pending',
    created_by INT NOT NULL REFERENCES users(user_id) ON DELETE RESTRICT
);

-- Tabel Order Details (Item dalam pesanan)
-- Relasi: Satu order memiliki banyak order_details (orders 1 -> N order_details)
-- Relasi: Satu product dapat muncul pada banyak order_details (products 1 -> N order_details)
CREATE TABLE order_details (
    detail_id SERIAL PRIMARY KEY,
    order_id INT NOT NULL REFERENCES orders(order_id) ON DELETE CASCADE,
    product_id INT NOT NULL REFERENCES products(product_id) ON DELETE RESTRICT,
    product_name_snapshot VARCHAR(150) NOT NULL,
    quantity INT NOT NULL CHECK (quantity > 0),
    unit_price NUMERIC(12, 2) NOT NULL CHECK (unit_price >= 0),
    subtotal NUMERIC(12, 2) NOT NULL CHECK (subtotal >= 0)
);

-- Tabel Payments (Catatan pembayaran - 1 order hanya 1 pembayaran)
-- Relasi: Satu order memiliki tepat satu catatan pembayaran (orders 1 -> 1 payments)
CREATE TABLE payments (
    payment_id SERIAL PRIMARY KEY,
    order_id INT NOT NULL UNIQUE REFERENCES orders(order_id) ON DELETE CASCADE,
    payment_method payment_method_type NOT NULL,
    amount_paid NUMERIC(12, 2) NOT NULL CHECK (amount_paid > 0),
    payment_status payment_status_type NOT NULL DEFAULT 'pending',
    paid_at TIMESTAMPTZ DEFAULT NOW(),
    verified_by INT REFERENCES users(user_id) ON DELETE SET NULL
);

-- Tabel Order Status History (Riwayat perubahan status pesanan)
-- Relasi: Satu order memiliki banyak catatan perubahan status (orders 1 -> N order_status_history)
CREATE TABLE order_status_history (
    history_id SERIAL PRIMARY KEY,
    order_id INT NOT NULL REFERENCES orders(order_id) ON DELETE CASCADE,
    previous_status order_status_type, -- Nullable untuk status awal saat order baru dibuat
    new_status order_status_type NOT NULL,
    changed_by INT NOT NULL REFERENCES users(user_id) ON DELETE RESTRICT,
    changed_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ==========================================
-- 3. INDEXES (Optimasi query JOIN & Filter)
-- ==========================================
CREATE INDEX idx_orders_created_by ON orders(created_by);
CREATE INDEX idx_orders_order_time ON orders(order_time);
CREATE INDEX idx_order_details_order_id ON order_details(order_id);
CREATE INDEX idx_order_details_product_id ON order_details(product_id);
CREATE INDEX idx_order_status_history_order_id ON order_status_history(order_id);