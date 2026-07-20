# Personal Cloud AI (PyTorch)

Microservice Python pour la reconnaissance d'elements d'image avec PyTorch (ResNet50).

## Endpoints

- `GET /health`
- `POST /analyze`

Payload `POST /analyze`:

```json
{
  "imageBase64": "<base64>",
  "filename": "photo.jpg",
  "description": "",
  "locationName": "",
  "candidateKeywords": ["plage", "coucher de soleil"]
}
```

## Lancer en local

```bash
cd GG-AI
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
uvicorn app.main:app --host 0.0.0.0 --port 8100
```

## Lancer avec Docker

```bash
docker build -t GG-AI ./GG-AI
docker run --rm -p 8100:8100 GG-AI
```

## Connexion avec l'API Nest

Configurer:

```bash
PHOTO_AI_SERVICE_URL=http://localhost:8100
PHOTO_AI_TIMEOUT_MS=5000
PHOTO_AI_AUTO_ANALYZE_ON_SEARCH=true
PHOTO_AI_SEARCH_ANALYZE_LIMIT=8
```

Quand `PHOTO_AI_SERVICE_URL` est vide, l'API Nest utilise un fallback local (sans modele PyTorch).

