package com.smartorder.service;

import com.smartorder.client.ServiceClient;
import com.smartorder.model.Order;
import com.smartorder.model.Product;
import com.smartorder.repository.OrderRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.util.List;
import java.util.Set;

@Service
public class OrderService {

    private static final Set<String> VALID_STATUSES = Set.of(
            "PENDENTE",
            "CONFIRMADO",
            "EM_PREPARO",
            "PRONTO",
            "ENTREGUE",
            "CANCELADO"
    );

    private final OrderRepository repository;
    private final ServiceClient client;

    public OrderService(OrderRepository repository, ServiceClient client) {
        this.repository = repository;
        this.client = client;
    }

    public void checkHealth() {
        repository.checkHealth();
    }

    public List<Product> listarProdutos() {
        return client.listarProdutos();
    }

    public Product criarProduto(String nome, BigDecimal preco, Integer quantidade) {
        if (nome == null || nome.isBlank()) {
            throw new IllegalArgumentException("Nome do produto é obrigatório");
        }
        if (preco == null || preco.compareTo(BigDecimal.ZERO) < 0) {
            throw new IllegalArgumentException("Preço inválido");
        }
        if (quantidade == null || quantidade < 0) {
            throw new IllegalArgumentException("Quantidade inválida");
        }
        return client.criarProduto(nome.trim(), preco, quantidade);
    }

    public Product atualizarEstoque(Long productId, Integer quantidade) {
        if (productId == null || productId <= 0) {
            throw new IllegalArgumentException("Produto inválido");
        }
        if (quantidade == null || quantidade < 0) {
            throw new IllegalArgumentException("Quantidade inválida");
        }
        return client.atualizarEstoque(productId, quantidade);
    }

    @Transactional
    public Order criarPedido(Long productId, Integer quantidade) {
        if (productId == null || productId <= 0) {
            throw new IllegalArgumentException("Produto inválido");
        }
        if (quantidade == null || quantidade <= 0) {
            throw new IllegalArgumentException("Quantidade inválida");
        }

        List<Product> produtos = client.listarProdutos();

        Product produto = produtos.stream()
                .filter(p -> p.id().equals(productId))
                .findFirst()
                .orElseThrow(() -> new NotFoundException("Produto não encontrado"));

        BigDecimal total = produto.preco().multiply(BigDecimal.valueOf(quantidade));
        Order pedidoPendente = repository.criar(productId, quantidade, total, "PENDENTE");

        boolean reservado = client.reservarEstoque(
                pedidoPendente.id(),
                productId,
                quantidade
        );

        if (!reservado) {
            throw new InsufficientStockException("Estoque insuficiente");
        }

        Order salvo = repository.atualizarStatus(pedidoPendente.id(), "CONFIRMADO");

        client.notificar(salvo.id(), salvo.status());

        return salvo;
    }

    public List<Order> listarPedidos() {
        return repository.listar();
    }

    public Order buscarPedido(Long id) {
        return repository.buscar(id)
                .orElseThrow(() -> new NotFoundException("Pedido não encontrado"));
    }

    @Transactional
    public Order atualizarStatus(Long id, String status) {
        if (status == null || status.isBlank()) {
            throw new IllegalArgumentException("Status inválido");
        }

        String normalizedStatus = status.trim().toUpperCase();
        if (!VALID_STATUSES.contains(normalizedStatus)) {
            throw new IllegalArgumentException("Status não permitido: " + normalizedStatus);
        }

        repository.buscarParaAtualizacao(id)
                .orElseThrow(() -> new NotFoundException("Pedido não encontrado"));

        Order salvo = repository.atualizarStatus(id, normalizedStatus);
        client.notificar(salvo.id(), salvo.status());
        return salvo;
    }

    public static class NotFoundException extends RuntimeException {
        public NotFoundException(String message) {
            super(message);
        }
    }

    public static class InsufficientStockException extends RuntimeException {
        public InsufficientStockException(String message) {
            super(message);
        }
    }
}
