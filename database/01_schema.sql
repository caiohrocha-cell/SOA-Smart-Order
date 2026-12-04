-- =============================================================================
-- SmartOrder SOA - PostgreSQL Schema
-- Um SCHEMA separado por serviço para manter o desacoplamento SOA.
-- =============================================================================

CREATE SCHEMA IF NOT EXISTS inventory;
CREATE SCHEMA IF NOT EXISTS orders;
CREATE SCHEMA IF NOT EXISTS notifications;

-- =============================================================================
-- 1. SCHEMA: inventory (inventory-service - Python / Flask)
-- =============================================================================

CREATE OR REPLACE FUNCTION inventory.set_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TABLE IF NOT EXISTS inventory.products (
    id          BIGSERIAL PRIMARY KEY,
    nome        VARCHAR(120) NOT NULL UNIQUE,
    preco       NUMERIC(10, 2) NOT NULL CHECK (preco >= 0),
    quantidade  INTEGER NOT NULL DEFAULT 0 CHECK (quantidade >= 0),
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS inventory.stock_reservations (
    id          BIGSERIAL PRIMARY KEY,
    order_id    BIGINT NOT NULL CHECK (order_id > 0),
    product_id  BIGINT NOT NULL REFERENCES inventory.products(id) ON DELETE RESTRICT,
    quantidade  INTEGER NOT NULL CHECK (quantidade > 0),
    status      VARCHAR(20) NOT NULL DEFAULT 'RESERVADO'
                CHECK (status IN ('RESERVADO', 'CONFIRMADO', 'LIBERADO')),
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT uq_stock_reservations_order_product UNIQUE (order_id, product_id)
);

CREATE INDEX IF NOT EXISTS idx_inventory_products_nome
    ON inventory.products (nome);

CREATE INDEX IF NOT EXISTS idx_inventory_reservations_order_id
    ON inventory.stock_reservations (order_id);

CREATE INDEX IF NOT EXISTS idx_inventory_reservations_product_id
    ON inventory.stock_reservations (product_id);

DROP TRIGGER IF EXISTS trg_inventory_products_updated_at ON inventory.products;
CREATE TRIGGER trg_inventory_products_updated_at
    BEFORE UPDATE ON inventory.products
    FOR EACH ROW
    EXECUTE FUNCTION inventory.set_updated_at();

DROP TRIGGER IF EXISTS trg_inventory_reservations_updated_at ON inventory.stock_reservations;
CREATE TRIGGER trg_inventory_reservations_updated_at
    BEFORE UPDATE ON inventory.stock_reservations
    FOR EACH ROW
    EXECUTE FUNCTION inventory.set_updated_at();

-- =============================================================================
-- 2. SCHEMA: orders (order-service - Java / Spring Boot)
-- =============================================================================

CREATE OR REPLACE FUNCTION orders.set_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TABLE IF NOT EXISTS orders.orders (
    id          BIGSERIAL PRIMARY KEY,
    product_id  BIGINT NOT NULL CHECK (product_id > 0),
    quantidade  INTEGER NOT NULL CHECK (quantidade > 0),
    total       NUMERIC(10, 2) NOT NULL CHECK (total >= 0),
    status      VARCHAR(30) NOT NULL DEFAULT 'CONFIRMADO'
                CHECK (status IN ('PENDENTE', 'CONFIRMADO', 'EM_PREPARO', 'PRONTO', 'ENTREGUE', 'CANCELADO')),
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS orders.order_status_history (
    id          BIGSERIAL PRIMARY KEY,
    order_id    BIGINT NOT NULL REFERENCES orders.orders(id) ON DELETE CASCADE,
    status      VARCHAR(30) NOT NULL
                CHECK (status IN ('PENDENTE', 'CONFIRMADO', 'EM_PREPARO', 'PRONTO', 'ENTREGUE', 'CANCELADO')),
    changed_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_orders_status
    ON orders.orders (status);

CREATE INDEX IF NOT EXISTS idx_orders_product_id
    ON orders.orders (product_id);

CREATE INDEX IF NOT EXISTS idx_orders_created_at
    ON orders.orders (created_at DESC);

CREATE INDEX IF NOT EXISTS idx_order_status_history_order_id
    ON orders.order_status_history (order_id);

DROP TRIGGER IF EXISTS trg_orders_updated_at ON orders.orders;
CREATE TRIGGER trg_orders_updated_at
    BEFORE UPDATE ON orders.orders
    FOR EACH ROW
    EXECUTE FUNCTION orders.set_updated_at();

-- =============================================================================
-- 3. SCHEMA: notifications (notification-service - Node.js / Express)
-- =============================================================================

CREATE OR REPLACE FUNCTION notifications.set_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TABLE IF NOT EXISTS notifications.notifications (
    id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    order_id    BIGINT NOT NULL CHECK (order_id > 0),
    status      VARCHAR(30) NOT NULL,
    mensagem    TEXT NOT NULL DEFAULT 'Notificacao processada',
    metadata    JSONB NOT NULL DEFAULT '{}'::jsonb,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_notifications_order_id
    ON notifications.notifications (order_id);

CREATE INDEX IF NOT EXISTS idx_notifications_created_at
    ON notifications.notifications (created_at DESC);

DROP TRIGGER IF EXISTS trg_notifications_updated_at ON notifications.notifications;
CREATE TRIGGER trg_notifications_updated_at
    BEFORE UPDATE ON notifications.notifications
    FOR EACH ROW
    EXECUTE FUNCTION notifications.set_updated_at();
