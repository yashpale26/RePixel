import os
import requests


def explain_denoising_metrics(metrics: dict, noise_type: str, noise_level: float, model_version: str) -> str:
    keys = [
        k for k in (
            os.getenv("OPENROUTER_API_KEY_1", "").strip(),
            os.getenv("OPENROUTER_API_KEY_2", "").strip(),
        ) if k
    ]
    model_name = os.getenv("OPENROUTER_MODEL", "openrouter/free").strip()

    prompt = (
        f"Explain these image denoising results concisely for a student: "
        f"model={model_version}, noise_type={noise_type}, noise_level={noise_level}, metrics={metrics}."
    )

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
                    "messages": [{"role": "user", "content": prompt}],
                },
                timeout=15,
            )
            if resp.status_code == 200:
                data = resp.json()
                return data["choices"][0]["message"]["content"].strip()
            if resp.status_code in (401, 402, 403, 429):
                continue
        except requests.RequestException:
            continue

    return (
        "MSE measures average squared pixel error (lower is better), "
        "PSNR measures signal fidelity in dB (higher is better), and "
        "SSIM measures perceptual structural similarity from 0 to 1."
    )