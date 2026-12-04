# -*- coding: utf-8 -*-
import psycopg2
from psycopg2.extras import RealDictCursor
from app.db import get_connection


class Inventory:
    @staticmethod
    def _serialize_product(row):
        return {
            "id": int(row["id"]),
            "nome": row["nome"],
            "preco": float(row["preco"]),
            "quantidade": int(row["quantidade"]),
        }

    def get_all(self):
        with get_connection() as conn:
            with conn.cursor(cursor_factory=RealDictCursor) as cur:
                cur.execute(
                    """
                    SELECT id, nome, preco, quantidade
                    FROM inventory.products
                    ORDER BY id ASC
                    """
                )
                rows = cur.fetchall()
                return [self._serialize_product(row) for row in rows]

    def get_product(self, product_id):
        with get_connection() as conn:
            with conn.cursor(cursor_factory=RealDictCursor) as cur:
                cur.execute(
                    """
                    SELECT id, nome, preco, quantidade
                    FROM inventory.products
                    WHERE id = %s
                    """,
                    (product_id,),
                )
                row = cur.fetchone()
                return self._serialize_product(row) if row else None

    def create_product(self, nome, preco, quantidade):
        try:
            with get_connection() as conn:
                with conn.cursor(cursor_factory=RealDictCursor) as cur:
                    cur.execute(
                        """
                        INSERT INTO inventory.products (nome, preco, quantidade)
                        VALUES (%s, %s, %s)
                        RETURNING id, nome, preco, quantidade
                        """,
                        (nome, preco, quantidade),
                    )
                    row = cur.fetchone()
                    return self._serialize_product(row), None
        except psycopg2.errors.UniqueViolation:
            return None, f"Já existe um produto com o nome '{nome}'."

    def update_quantity(self, product_id, quantidade):
        with get_connection() as conn:
            with conn.cursor(cursor_factory=RealDictCursor) as cur:
                cur.execute(
                    """
                    SELECT id
                    FROM inventory.products
                    WHERE id = %s
                    FOR UPDATE
                    """,
                    (product_id,),
                )
                if cur.fetchone() is None:
                    return None

                cur.execute(
                    """
                    UPDATE inventory.products
                    SET quantidade = %s
                    WHERE id = %s
                    RETURNING id, nome, preco, quantidade
                    """,
                    (quantidade, product_id),
                )
                row = cur.fetchone()
                return self._serialize_product(row) if row else None

    def reserve(self, items, order_id=None):
        aggregated = {}
        for item in items:
            product_id = item["produtoId"]
            qty = item["quantidade"]
            if qty <= 0:
                return False, "A quantidade deve ser positiva."
            aggregated[product_id] = aggregated.get(product_id, 0) + qty

        sorted_ids = sorted(aggregated.keys())

        with get_connection() as conn:
            with conn.cursor(cursor_factory=RealDictCursor) as cur:
                # Lock determinístico em ordem crescente de ID para evitar deadlocks
                cur.execute(
                    """
                    SELECT id, nome, preco, quantidade
                    FROM inventory.products
                    WHERE id = ANY(%s)
                    ORDER BY id ASC
                    FOR UPDATE
                    """,
                    (sorted_ids,),
                )
                locked_rows = cur.fetchall()
                products_by_id = {int(row["id"]): row for row in locked_rows}

                for product_id in sorted_ids:
                    product = products_by_id.get(product_id)
                    if product is None:
                        return False, f"Produto {product_id} não encontrado."

                    requested_qty = aggregated[product_id]
                    if int(product["quantidade"]) < requested_qty:
                        return False, f"Estoque insuficiente: {product['nome']}."

                for product_id in sorted_ids:
                    requested_qty = aggregated[product_id]
                    cur.execute(
                        """
                        UPDATE inventory.products
                        SET quantidade = quantidade - %s
                        WHERE id = %s
                        """,
                        (requested_qty, product_id),
                    )

                    if order_id is not None:
                        cur.execute(
                            """
                            INSERT INTO inventory.stock_reservations
                                (order_id, product_id, quantidade, status)
                            VALUES (%s, %s, %s, 'RESERVADO')
                            ON CONFLICT (order_id, product_id)
                            DO UPDATE SET
                                quantidade = inventory.stock_reservations.quantidade + EXCLUDED.quantidade,
                                status = 'RESERVADO'
                            """,
                            (order_id, product_id, requested_qty),
                        )

        return True, "Estoque reservado com sucesso."


inventory = Inventory()
