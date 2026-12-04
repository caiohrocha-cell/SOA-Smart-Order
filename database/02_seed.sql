-- =============================================================================
-- SmartOrder SOA - Carga Inicial (Seed)
-- Coerente com os produtos originalmente definidos no inventory-service.
-- =============================================================================

INSERT INTO inventory.products (id, nome, preco, quantidade)
VALUES
    (1, 'Hambúrguer', 25.00, 15),
    (2, 'Pizza', 40.00, 10),
    (3, 'Refrigerante', 8.00, 30)
ON CONFLICT (id) DO NOTHING;

-- Sincroniza a sequence após inserção com IDs explícitos
SELECT setval(
    pg_get_serial_sequence('inventory.products', 'id'),
    COALESCE((SELECT MAX(id) FROM inventory.products), 1),
    true
);
