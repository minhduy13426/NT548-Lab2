from app import app

def test_health():
    assert app.test_client().get('/health').json == {'status': 'ok'}

def test_products():
    response = app.test_client().get('/products')
    assert response.status_code == 200
    assert len(response.json) == 2
