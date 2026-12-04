package com.smartorder.controller;

import com.smartorder.model.Order;
import com.smartorder.model.Product;
import com.smartorder.service.OrderService;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.math.BigDecimal;
import java.util.List;
import java.util.Map;

@CrossOrigin(origins = "*")
@RestController
@RequestMapping("/api")
public class OrderController {

    private final OrderService service;

    public OrderController(OrderService service) {
        this.service = service;
    }

    @GetMapping("/health")
    public ResponseEntity<Map<String, String>> health() {
        try {
            service.checkHealth();
            return ResponseEntity.ok(Map.of(
                    "service", "order-service",
                    "status", "UP",
                    "database", "UP"
            ));
        } catch (Exception ex) {
            return ResponseEntity.status(HttpStatus.SERVICE_UNAVAILABLE)
                    .body(Map.of(
                            "service", "order-service",
                            "status", "DOWN",
                            "database", "DOWN",
                            "erro", ex.getMessage()
                    ));
        }
    }

    @GetMapping("/produtos")
    public List<Product> listarProdutos() {
        return service.listarProdutos();
    }

    @PostMapping("/produtos")
    @ResponseStatus(HttpStatus.CREATED)
    public Product criarProduto(@RequestBody ProdutoRequest request) {
        return service.criarProduto(
                request.nome(),
                request.preco(),
                request.quantidade()
        );
    }

    @RequestMapping(value = "/produtos/{id}/estoque", method = {RequestMethod.PATCH, RequestMethod.PUT})
    public Product atualizarEstoque(
            @PathVariable Long id,
            @RequestBody EstoqueRequest request
    ) {
        return service.atualizarEstoque(id, request.quantidade());
    }

    @PostMapping("/pedidos")
    @ResponseStatus(HttpStatus.CREATED)
    public Order criarPedido(@RequestBody PedidoRequest pedido) {
        return service.criarPedido(
                pedido.productId(),
                pedido.quantidade()
        );
    }

    @GetMapping("/pedidos")
    public List<Order> listarPedidos() {
        return service.listarPedidos();
    }

    @GetMapping("/pedidos/{id}")
    public Order buscarPedido(@PathVariable Long id) {
        return service.buscarPedido(id);
    }

    @PatchMapping("/pedidos/{id}/status")
    public Order atualizarStatus(
            @PathVariable Long id,
            @RequestBody StatusRequest request
    ) {
        return service.atualizarStatus(id, request.status());
    }

    @ExceptionHandler(IllegalArgumentException.class)
    public ResponseEntity<Map<String, String>> handleBadRequest(IllegalArgumentException ex) {
        return ResponseEntity.status(HttpStatus.BAD_REQUEST)
                .body(Map.of("erro", ex.getMessage()));
    }

    @ExceptionHandler(OrderService.NotFoundException.class)
    public ResponseEntity<Map<String, String>> handleNotFound(OrderService.NotFoundException ex) {
        return ResponseEntity.status(HttpStatus.NOT_FOUND)
                .body(Map.of("erro", ex.getMessage()));
    }

    @ExceptionHandler(OrderService.InsufficientStockException.class)
    public ResponseEntity<Map<String, String>> handleConflict(OrderService.InsufficientStockException ex) {
        return ResponseEntity.status(HttpStatus.CONFLICT)
                .body(Map.of("erro", ex.getMessage()));
    }

    public record PedidoRequest(Long productId, Integer quantidade) {}

    public record StatusRequest(String status) {}

    public record ProdutoRequest(String nome, BigDecimal preco, Integer quantidade) {}

    public record EstoqueRequest(Integer quantidade) {}
}
