import os
import requests
from flask import Flask, jsonify, request, render_template
app = Flask(__name__)
PRODUCT_URL = os.getenv('PRODUCT_URL', 'http://product:5000')
ORDER_URL = os.getenv('ORDER_URL', 'http://order:5000')
@app.get('/health')
def health():
    return jsonify(status='ok')
@app.get('/')
def home():
    return render_template('index.html')
@app.get('/api/products')
def products():
    try:
        response = requests.get(f'{PRODUCT_URL}/products', timeout=5)
        return jsonify(response.json()), response.status_code
    except (requests.RequestException, ValueError):
        return jsonify(error='Product service unavailable'), 502
@app.post('/api/orders')
def orders():
    try:
        response = requests.post(f'{ORDER_URL}/orders', json=request.get_json(silent=True), timeout=5)
        return jsonify(response.json()), response.status_code
    except (requests.RequestException, ValueError):
        return jsonify(error='Order service unavailable'), 502
