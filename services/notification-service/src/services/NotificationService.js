const { pool } = require("../config/db");

class NotificationService {
    async enviarNotificacao(orderId, status) {
        const mensagem = "Notificacao processada";
        const metadata = { canal: "API_HTTP" };

        const result = await pool.query(
            `
            INSERT INTO notifications.notifications (order_id, status, mensagem, metadata)
            VALUES ($1, $2, $3, $4::jsonb)
            RETURNING id, order_id AS "orderId", status, mensagem, created_at AS "timestamp"
            `,
            [Number(orderId), String(status).trim(), mensagem, JSON.stringify(metadata)]
        );

        const row = result.rows[0];
        const registro = {
            id: row.id,
            orderId: Number(row.orderId),
            status: row.status,
            mensagem: row.mensagem,
            timestamp: new Date(row.timestamp).toISOString(),
        };

        console.log("--------------------------------");
        console.log("NOVA NOTIFICACAO");
        console.log("Pedido:", registro.orderId);
        console.log("Status:", registro.status);
        console.log("--------------------------------");

        return {
            sucesso: true,
            mensagem,
            registro,
        };
    }

    async listarNotificacoes() {
        const result = await pool.query(
            `
            SELECT id, order_id AS "orderId", status, mensagem, created_at AS "timestamp"
            FROM notifications.notifications
            ORDER BY created_at DESC
            LIMIT 50
            `
        );

        return result.rows.map((row) => ({
            id: row.id,
            orderId: Number(row.orderId),
            status: row.status,
            mensagem: row.mensagem,
            timestamp: new Date(row.timestamp).toISOString(),
        }));
    }
}

module.exports = new NotificationService();
