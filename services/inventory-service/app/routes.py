from flask import Blueprint, jsonify, request
from app.db import check_health
from app.inventory import inventory

inventory_bp = Blueprint("inventory", __name__)


@inventory_bp.route("/health", methods=["GET"])
def health():
    try:
        check_health()
        return jsonify({
            "service": "inventory-service",
            "status": "UP",
            "database": "UP",
        }), 200
    except Exception as exc:
        return jsonify({
            "service": "inventory-service",
            "status": "DOWN",
            "database": "DOWN",
            "erro": str(exc),
        }), 503


@inventory_bp.route("/api/estoque", methods=["GET"])
def get_inventory():
    return jsonify(inventory.get_all()), 200


@inventory_bp.route("/api/estoque/<int:produto_id>", methods=["GET"])
def get_product(produto_id):
    product = inventory.get_product(produto_id)

    if product is None:
        return jsonify({"erro": "Produto não encontrado."}), 404

    return jsonify(product), 200


@inventory_bp.route("/api/estoque/reservas", methods=["POST"])
def reserve_stock():
    data = request.get_json(silent=True)

    if not isinstance(data, dict):
        return jsonify({"erro": "JSON inválido."}), 400

    order_id = data.get("orderId")
    items = data.get("items")

    if (
        not isinstance(order_id, int)
        or isinstance(order_id, bool)
        or order_id <= 0
        or not isinstance(items, list)
        or not items
    ):
        return jsonify({"erro": "Dados da reserva inválidos."}), 400

    for item in items:
        if not isinstance(item, dict):
            return jsonify({"erro": "Item inválido."}), 400

        product_id = item.get("produtoId")
        quantity = item.get("quantidade")

        if (
            not isinstance(product_id, int)
            or isinstance(product_id, bool)
            or not isinstance(quantity, int)
            or isinstance(quantity, bool)
        ):
            return jsonify({"erro": "Produto ou quantidade inválidos."}), 400

    success, message = inventory.reserve(items, order_id=order_id)

    if not success:
        return jsonify({
            "sucesso": False,
            "orderId": order_id,
            "mensagem": message,
        }), 409

    return jsonify({
        "sucesso": True,
        "orderId": order_id,
        "mensagem": message,
    }), 200
