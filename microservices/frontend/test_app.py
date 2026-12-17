from unittest.mock import patch, Mock
from app import app

def test_home():
    assert app.test_client().get('/').status_code == 200

def test_health():
    assert app.test_client().get('/health').status_code == 200

@patch('app.requests.get')
def test_product_proxy(mock_get):
    mock_get.return_value = Mock(status_code=200, json=lambda: [{'id': 1}])
    assert app.test_client().get('/api/products').json == [{'id': 1}]

@patch('app.requests.post')
def test_order_proxy(mock_post):
    mock_post.return_value = Mock(status_code=201, json=lambda: {'status': 'accepted'})
    assert app.test_client().post('/api/orders', json={'product_id': 1, 'quantity': 1}).status_code == 201
