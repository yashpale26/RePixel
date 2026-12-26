import asyncio
import os
from pathlib import Path
from dotenv import load_dotenv
from fastapi import APIRouter, HTTPException
from pydantic import BaseModel
import requests
from services.ai_service import explain_denoising_metrics

ENV_PATH = Path(__file__).resolve().parent.parent / ".env"
load_dotenv(dotenv_path=ENV_PATH, override=True)

router = APIRouter()


class ExplainRequest(BaseModel):
    metrics: dict | None = None
    noise_type: str = "none"
    noise_level: float = 0.0
    model_version: str = "dcae_v1"


class ChatTurn(BaseModel):
    role: str = "user"
    text: str = ""


class ChatRequest(BaseModel):
    question: str
    context: str = ""
    history: list[ChatTurn] = []
    mode: str = "assistant"


def _openrouter_keys() -> list[str]:
    candidates = (
        os.getenv("OPENROUTER_API_KEY_1", ""),
        os.getenv("OPENROUTER_API_KEY_2", ""),
        os.getenv("OPENROUTER_API_KEY", ""),
    )
    keys: list[str] = []
    for raw in candidates:
        cleaned = raw.strip().strip('"').strip("'")
        if cleaned and cleaned not in keys:
            keys.append(cleaned)
    return keys


@router.post("/explain-metrics")
def explain_metrics(req: ExplainRequest):
    explanation = explain_denoising_metrics(
        metrics=req.metrics or {},
        noise_type=req.noise_type,
        noise_level=req.noise_level,
        model_version=req.model_version,
    )
    return {"explanation": explanation}


def _call_openrouter_chat(messages: list[dict], model_name: str, keys: list[str]) -> str:
    last_error = "OpenRouter request failed."
    for api_key in keys:
        try:
            resp = requests.post(
                "https://openrouter.ai/api/v1/chat/completions",
                headers={
                    "Authorization": f"Bearer {api_key}",
                    "Content-Type": "application/json",
                },
                json={
                    "model": model_name,
                    "messages": messages,
                },
                timeout=30,
            )
            if resp.status_code == 200:
                data = resp.json()
                reply = (
                    data.get("choices", [{}])[0]
                    .get("message", {})
                    .get("content", "")
                    .strip()
                )
                return reply or "No response generated."
            last_error = f"OpenRouter {resp.status_code}: {resp.text}"
            if resp.status_code in (401, 402, 403, 429):
                continue
        except requests.RequestException as exc:
            last_error = f"OpenRouter network error: {exc}"
            continue
    raise HTTPException(status_code=502, detail=last_error)


@router.post("/chat")
async def chat_endpoint(req: ChatRequest):
    question = (req.question or "").strip()
    if not question:
        raise HTTPException(status_code=400, detail="question is required")

    keys = _openrouter_keys()
    if not keys:
        raise HTTPException(
            status_code=500,
            detail=f"No OpenRouter API key found in {ENV_PATH} (checked OPENROUTER_API_KEY_1, OPENROUTER_API_KEY_2, OPENROUTER_API_KEY)",
        )

    messages: list[dict] = [
        {
            "role": "system",
            "content": (
                "You are RePixel AI Assistant. Answer the user's question directly and naturally. "
                "Do NOT mention model=dcae_v1, noise_type=none, noise_level=0.0, or metrics={} "
                "unless the user explicitly asks about their runs or metrics. "
                "Use the provided Firestore context only when relevant to the question."
            ),
        }
    ]

    for turn in req.history[-6:]:
        text = (turn.text or "").strip()
        if not text:
            continue
        role = "assistant" if turn.role == "assistant" else "user"
        messages.append({"role": role, "content": text})

    user_content = question
    if (req.context or "").strip():
        user_content += (
            f"\n\n[User Firestore Context - use only if relevant]\n{req.context.strip()}"
        )
    messages.append({"role": "user", "content": user_content})

    model_name = (os.getenv("OPENROUTER_MODEL") or "openrouter/free").strip()
    reply = await asyncio.to_thread(_call_openrouter_chat, messages, model_name, keys)
    return {"reply": reply}