const notificationService = require("../services/NotificationService");

class NotificationController {
    async notificar(req, res) {
        try {
            const { orderId, status } = req.body;
            const parsedOrderId = Number(orderId);

            if (
                !Number.isInteger(parsedOrderId) ||
                parsedOrderId <= 0 ||
                typeof status !== "string" ||
                status.trim().length === 0
            ) {
                return res.status(400).json({
                    erro: "Dados da notificacao invalidos",
                });
            }

            const resultado = await notificationService.enviarNotificacao(
                parsedOrderId,
                status.trim()
            );

            return res.status(200).json(resultado);
        } catch (err) {
            console.error("Erro ao processar notificacao:", err.message);
            return res.status(500).json({
                erro: "Erro interno ao registrar notificacao",
            });
        }
    }

    async listar(req, res) {
        try {
            const notificacoes = await notificationService.listarNotificacoes();
            return res.status(200).json(notificacoes);
        } catch (err) {
            console.error("Erro ao listar notificacoes:", err.message);
            return res.status(500).json({
                erro: "Erro interno ao listar notificacoes",
            });
        }
    }
}

module.exports = new NotificationController();
