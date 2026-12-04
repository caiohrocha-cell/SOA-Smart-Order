require("dotenv").config();

const express = require("express");
const cors = require("cors");
const { checkHealth } = require("./config/db");
const notificationController = require("./controllers/NotificationController");

const app = express();
app.use(cors());
app.use(express.json());

app.get("/health", async (req, res) => {
    try {
        await checkHealth();
        res.status(200).json({
            service: "notification-service",
            status: "UP",
            database: "UP",
        });
    } catch (err) {
        res.status(503).json({
            service: "notification-service",
            status: "DOWN",
            database: "DOWN",
            erro: err.message,
        });
    }
});

app.get(
    "/api/notificacoes",
    (req, res) => notificationController.listar(req, res)
);

app.post(
    "/api/notificacoes",
    (req, res) => notificationController.notificar(req, res)
);

const PORT = process.env.PORT || 3001;

app.listen(PORT, () => {
    console.log(`Notification Service rodando na porta ${PORT}`);
});
