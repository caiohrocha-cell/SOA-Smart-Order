package com.smartorder.model;


import java.math.BigDecimal;


public record Product(
        Long id,
        String nome,
        BigDecimal preco,
        Integer quantidade
) {}