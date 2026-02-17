from __future__ import annotations

import base64
import io
import re
from functools import lru_cache
from typing import List

import torch
from fastapi import FastAPI, HTTPException
from PIL import Image
from pydantic import BaseModel, Field
from torchvision import models


app = FastAPI(title="Personal Cloud Photo AI", version="0.1.0")


class AnalyzeRequest(BaseModel):
    imageBase64: str = Field(..., min_length=10)
    filename: str = ""
    description: str = ""
    locationName: str = ""
    candidateKeywords: List[str] = Field(default_factory=list)


class KeywordScore(BaseModel):
    label: str
    score: float


class AnalyzeResponse(BaseModel):
    keywords: List[KeywordScore]
    caption: str
    source: str = "pytorch-resnet50"


@lru_cache(maxsize=1)
def load_model_bundle():
    weights = models.ResNet50_Weights.DEFAULT
    model = models.resnet50(weights=weights)
    model.eval()
    preprocess = weights.transforms()
    categories = list(weights.meta.get("categories", []))
    return model, preprocess, categories


def normalize_text(value: str) -> str:
    cleaned = re.sub(r"[^a-z0-9]+", " ", (value or "").strip().lower())
    return re.sub(r"\s+", " ", cleaned).strip()


def decode_image(image_base64: str) -> Image.Image:
    try:
        raw = base64.b64decode(image_base64, validate=True)
    except Exception as exc:  # pragma: no cover - defensive parsing
        raise HTTPException(status_code=400, detail="Invalid base64 image payload") from exc

    try:
        image = Image.open(io.BytesIO(raw))
        return image.convert("RGB")
    except Exception as exc:  # pragma: no cover - defensive parsing
        raise HTTPException(status_code=400, detail="Invalid image payload") from exc


def merge_keywords(
    predicted: List[KeywordScore], candidate_keywords: List[str]
) -> List[KeywordScore]:
    unique: dict[str, KeywordScore] = {}

    for item in predicted:
        key = normalize_text(item.label)
        if not key:
            continue
        previous = unique.get(key)
        if previous is None or item.score > previous.score:
            unique[key] = item

    normalized_candidates = [normalize_text(value) for value in candidate_keywords if normalize_text(value)]
    for candidate in normalized_candidates:
        for item in list(unique.values()):
            label_norm = normalize_text(item.label)
            if candidate in label_norm or label_norm in candidate:
                boosted = min(0.99, item.score + 0.18)
                previous = unique.get(candidate)
                candidate_item = KeywordScore(label=candidate, score=boosted)
                if previous is None or candidate_item.score > previous.score:
                    unique[candidate] = candidate_item

    values = sorted(unique.values(), key=lambda item: item.score, reverse=True)
    return values[:20]


def build_caption(
    filename: str,
    description: str,
    location_name: str,
    keywords: List[KeywordScore],
) -> str:
    if description.strip():
        trimmed = description.strip()
        return trimmed if len(trimmed) <= 200 else f"{trimmed[:197]}..."

    labels = ", ".join(item.label for item in keywords[:3])
    short_name = re.sub(r"\.[a-z0-9]+$", "", filename, flags=re.IGNORECASE).replace("_", " ").replace("-", " ").strip()
    base = short_name or "image"
    if location_name.strip():
        return f"{base} - {labels} - {location_name.strip()}" if labels else f"{base} - {location_name.strip()}"
    return f"{base} - {labels}" if labels else base


@app.get("/health")
def health():
    return {"status": "ok"}


@app.post("/analyze", response_model=AnalyzeResponse)
def analyze(payload: AnalyzeRequest):
    image = decode_image(payload.imageBase64)
    model, preprocess, categories = load_model_bundle()

    tensor = preprocess(image).unsqueeze(0)
    with torch.no_grad():
        logits = model(tensor)
        probabilities = torch.nn.functional.softmax(logits[0], dim=0)

    top_k = min(8, probabilities.shape[0])
    top_scores, top_indices = torch.topk(probabilities, top_k)

    predicted: List[KeywordScore] = []
    for score, index in zip(top_scores.tolist(), top_indices.tolist()):
        label = categories[index] if index < len(categories) else f"class_{index}"
        predicted.append(KeywordScore(label=str(label), score=float(round(score, 4))))

    keywords = merge_keywords(predicted, payload.candidateKeywords)
    caption = build_caption(payload.filename, payload.description, payload.locationName, keywords)
    return AnalyzeResponse(keywords=keywords, caption=caption)

