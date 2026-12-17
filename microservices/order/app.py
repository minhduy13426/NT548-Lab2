from flask import Flask, jsonify, request
app = Flask(__name__)
@app.get('/health')
def health():
    return jsonify(status='ok')
@app.post('/orders')
def create_order():
    data = request.get_json(silent=True)
    if not isinstance(data, dict) or type(data.get('product_id')) is not int or data['product_id'] <= 0 or type(data.get('quantity')) is not int or data['quantity'] <= 0:
        return jsonify(error='Positive integer product_id and quantity required'), 400
    return jsonify(product_id=data['product_id'], quantity=data['quantity'], status='accepted'), 201
