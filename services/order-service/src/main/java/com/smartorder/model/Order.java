package com.smartorder.model;


import java.math.BigDecimal;


public record Order(
        Long id,
        Long productId,
        Integer quantidade,
        BigDecimal total,
        String status
) {}