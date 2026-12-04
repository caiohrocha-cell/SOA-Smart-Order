package com.smartorder.client;

import com.smartorder.model.Product;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.ParameterizedTypeReference;
import org.springframework.stereotype.Component;
import org.springframework.web.client.HttpClientErrorException;
import org.springframework.web.client.RestClient;

import java.util.List;
import java.util.Map;

@Component
public class ServiceClient {

    private final RestClient client;
    private final String inventoryUrl;
    private final String notificationUrl;

    public ServiceClient(
            RestClient.Builder builder,
            @Value("${smartorder.inventory.url:http://localhost:5000}") String inventoryUrl,
            @Value("${smartorder.notification.url:http://localhost:3001}") String notificationUrl
    ) {
        this.client = builder.build();
        this.inventoryUrl = inventoryUrl;
        this.notificationUrl = notificationUrl;
    }

    public List<Product> listarProdutos() {
        return client.get()
                .uri(inventoryUrl + "/api/estoque")
                .retrieve()
                .body(new ParameterizedTypeReference<>() {});
    }

    public boolean reservarEstoque(
            Long orderId,
            Long productId,
            Integer quantidade
    ) {
        try {
            Map<String, Object> resposta = client.post()
                    .uri(inventoryUrl + "/api/estoque/reservas")
                    .body(Map.of(
                            "orderId", orderId,
                            "items", List.of(
                                    Map.of(
                                            "produtoId", productId,
                                            "quantidade", quantidade
                                    )
                            )
                    ))
                    .retrieve()
                    .body(new ParameterizedTypeReference<>() {});

            return resposta != null &&
                    Boolean.TRUE.equals(resposta.get("sucesso"));

        } catch (HttpClientErrorException e) {
            return false;
        }
    }

    public void notificar(Long orderId, String status) {
        try {
            client.post()
                    .uri(notificationUrl + "/api/notificacoes")
                    .body(Map.of(
                            "orderId", orderId,
                            "status", status
                    ))
                    .retrieve()
                    .toBodilessEntity();
        } catch (Exception e) {
            System.err.println("Aviso: falha ao notificar notification-service: " + e.getMessage());
        }
    }
}
