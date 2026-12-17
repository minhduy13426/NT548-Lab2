from flask import Flask, jsonify
app = Flask(__name__)
PRODUCTS = [{'id': 1, 'name': 'Keyboard', 'price': 25}, {'id': 2, 'name': 'Mouse', 'price': 15}]
@app.get('/health')
def health():
    return jsonify(status='ok')
@app.get('/products')
def products():
    return jsonify(PRODUCTS)
