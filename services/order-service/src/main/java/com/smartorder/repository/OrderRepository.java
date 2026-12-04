package com.smartorder.repository;

import com.smartorder.model.Order;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.RowMapper;
import org.springframework.stereotype.Repository;

import java.math.BigDecimal;
import java.util.List;
import java.util.Optional;

@Repository
public class OrderRepository {

    private final JdbcTemplate jdbcTemplate;

    private static final RowMapper<Order> ORDER_ROW_MAPPER = (rs, rowNum) -> new Order(
            rs.getLong("id"),
            rs.getLong("product_id"),
            rs.getInt("quantidade"),
            rs.getBigDecimal("total"),
            rs.getString("status")
    );

    public OrderRepository(JdbcTemplate jdbcTemplate) {
        this.jdbcTemplate = jdbcTemplate;
    }

    public void checkHealth() {
        jdbcTemplate.queryForObject("SELECT 1", Integer.class);
    }

    public Order criar(Long productId, Integer quantidade, BigDecimal total, String status) {
        Order salvo = jdbcTemplate.queryForObject(
                """
                INSERT INTO orders.orders (product_id, quantidade, total, status)
                VALUES (?, ?, ?, ?)
                RETURNING id, product_id, quantidade, total, status
                """,
                ORDER_ROW_MAPPER,
                productId,
                quantidade,
                total,
                status
        );

        if (salvo != null) {
            registrarHistorico(salvo.id(), salvo.status());
        }

        return salvo;
    }

    public List<Order> listar() {
        return jdbcTemplate.query(
                """
                SELECT id, product_id, quantidade, total, status
                FROM orders.orders
                ORDER BY id DESC
                """,
                ORDER_ROW_MAPPER
        );
    }

    public Optional<Order> buscar(Long id) {
        List<Order> rows = jdbcTemplate.query(
                """
                SELECT id, product_id, quantidade, total, status
                FROM orders.orders
                WHERE id = ?
                """,
                ORDER_ROW_MAPPER,
                id
        );
        return rows.stream().findFirst();
    }

    public Optional<Order> buscarParaAtualizacao(Long id) {
        List<Order> rows = jdbcTemplate.query(
                """
                SELECT id, product_id, quantidade, total, status
                FROM orders.orders
                WHERE id = ?
                FOR UPDATE
                """,
                ORDER_ROW_MAPPER,
                id
        );
        return rows.stream().findFirst();
    }

    public Order atualizarStatus(Long id, String status) {
        Order atualizado = jdbcTemplate.queryForObject(
                """
                UPDATE orders.orders
                SET status = ?
                WHERE id = ?
                RETURNING id, product_id, quantidade, total, status
                """,
                ORDER_ROW_MAPPER,
                status,
                id
        );

        if (atualizado != null) {
            registrarHistorico(atualizado.id(), atualizado.status());
        }

        return atualizado;
    }

    private void registrarHistorico(Long orderId, String status) {
        jdbcTemplate.update(
                """
                INSERT INTO orders.order_status_history (order_id, status)
                VALUES (?, ?)
                """,
                orderId,
                status
        );
    }
}
