from app import app

def test_health():
    assert app.test_client().get('/health').status_code == 200

def test_valid_order():
    response = app.test_client().post('/orders', json={'product_id': 1, 'quantity': 2})
    assert response.status_code == 201
    assert response.json['quantity'] == 2

def test_invalid_order():
    assert app.test_client().post('/orders', json={'product_id': 1, 'quantity': 0}).status_code == 400
