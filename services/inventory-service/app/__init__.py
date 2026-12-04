from dotenv import load_dotenv
from flask import Flask
from flask_cors import CORS
from app.routes import inventory_bp


def create_app():
    load_dotenv()
    app = Flask(__name__)
    app.json.ensure_ascii = False
    CORS(app)
    app.register_blueprint(inventory_bp)
    return app
