import argparse
import json
from pathlib import Path
import numpy as np
from sklearn.model_selection import train_test_split
import tensorflow as tf

from data_engineering.noise_generator import apply_noise
from data_engineering.preprocessing import load_resized_rgb_array
from ml.autoencoder import build_dcae

SUPPORTED_NOISE_TYPES = ("gaussian", "salt_and_pepper", "speckle")


def load_clean_paths(dataset_dir: Path) -> list[Path]:
    exts = {".jpg", ".jpeg", ".png"}
    paths = sorted([p for p in dataset_dir.rglob("*") if p.suffix.lower() in exts])
    if len(paths) < 4:
        raise ValueError(
            f"Need at least 4 images in {dataset_dir}; found {len(paths)}."
        )
    return paths


def augment_clean_image(img: np.ndarray, rng: np.random.Generator) -> np.ndarray:
    out = img
    if rng.random() < 0.5:
        out = np.fliplr(out)
    if rng.random() < 0.5:
        out = np.flipud(out)
    k = int(rng.integers(0, 4))
    if k:
        out = np.rot90(out, k)
    return np.ascontiguousarray(out, dtype=np.float32)


def make_pairs(
        paths: list[Path],
        noise_type: str,
        min_level: float,
        max_level: float,
        seed: int,
        augment: bool,
        repeats: int,
) -> tuple[np.ndarray, np.ndarray, list[dict]]:
    rng = np.random.default_rng(seed)
    base_clean = [load_resized_rgb_array(p) for p in paths]

    x_list = []
    y_list = []
    manifest = []

    low = float(np.clip(min_level, 0.0, 1.0))
    high = float(np.clip(max_level, low, 1.0))
    loop_count = repeats if augment else 1

    for r in range(loop_count):
        for i, clean_img in enumerate(base_clean):
            target = augment_clean_image(clean_img, rng) if augment else clean_img
            chosen_type = (
                str(rng.choice(SUPPORTED_NOISE_TYPES))
                if noise_type == "mixed"
                else noise_type
            )
            chosen_level = float(rng.uniform(low, high)) if high > low else low
            noisy_img = apply_noise(
                target,
                noise_type=chosen_type,
                noise_level=chosen_level,
                seed=seed + (r * 10000) + i + 1,
            )
            x_list.append(noisy_img)
            y_list.append(target)
            if r == 0:
                manifest.append(
                    {
                        "file": paths[i].name,
                        "noise_type": chosen_type,
                        "noise_level": round(chosen_level, 4),
                    }
                )

    return np.stack(x_list, axis=0), np.stack(y_list, axis=0), manifest


def make_charbonnier_ssim_loss(
        charb_weight: float = 0.45,
        ssim_weight: float = 0.55,
        eps: float = 1e-3,
):
    def loss_fn(y_true: tf.Tensor, y_pred: tf.Tensor) -> tf.Tensor:
        y_true = tf.cast(y_true, tf.float32)
        y_pred = tf.cast(y_pred, tf.float32)
        diff = y_true - y_pred
        charb = tf.reduce_mean(tf.sqrt(tf.square(diff) + eps * eps))
        ssim_loss = 1.0 - tf.reduce_mean(tf.image.ssim(y_true, y_pred, max_val=1.0))
        return (charb_weight * charb) + (ssim_weight * ssim_loss)

    return loss_fn


def main() -> None:
    parser = argparse.ArgumentParser(description="Train upgraded RePixel Residual DCAE.")
    parser.add_argument("--dataset-dir", type=Path, required=True)
    parser.add_argument("--latent-dim", type=int, default=64)
    parser.add_argument("--noise-type", type=str, default="mixed", choices=["mixed", *SUPPORTED_NOISE_TYPES])
    parser.add_argument("--min-noise-level", type=float, default=0.05)
    parser.add_argument("--max-noise-level", type=float, default=0.35)
    parser.add_argument("--aug-repeats", type=int, default=2)
    parser.add_argument("--charb-weight", type=float, default=0.45)
    parser.add_argument("--ssim-weight", type=float, default=0.55)
    parser.add_argument("--learning-rate", type=float, default=8e-4)
    parser.add_argument("--epochs", type=int, default=40)
    parser.add_argument("--batch-size", type=int, default=12)
    parser.add_argument("--no-residual", action="store_true")
    parser.add_argument("--output-model", type=Path, default=Path("models/dcae_v2.keras"))
    args = parser.parse_args()

    paths = load_clean_paths(args.dataset_dir)
    train_p, temp_p = train_test_split(paths, test_size=0.25, random_state=42)
    val_p, test_p = train_test_split(temp_p, test_size=0.50, random_state=42)

    x_train, y_train, _ = make_pairs(
        train_p, args.noise_type, args.min_noise_level, args.max_noise_level,
        seed=100, augment=True, repeats=args.aug_repeats,
    )
    x_val, y_val, _ = make_pairs(
        val_p, args.noise_type, args.min_noise_level, args.max_noise_level,
        seed=500, augment=False, repeats=1,
    )
    x_test, y_test, test_manifest = make_pairs(
        test_p, args.noise_type, args.min_noise_level, args.max_noise_level,
        seed=900, augment=False, repeats=1,
    )

    train_ds = (
        tf.data.Dataset.from_tensor_slices((x_train, y_train))
        .shuffle(buffer_size=min(len(x_train), 1024), seed=42)
        .batch(args.batch_size)
        .prefetch(tf.data.AUTOTUNE)
    )
    val_ds = (
        tf.data.Dataset.from_tensor_slices((x_val, y_val))
        .batch(args.batch_size)
        .prefetch(tf.data.AUTOTUNE)
    )

    model = build_dcae(
        input_shape=(128, 128, 3),
        latent_dim=args.latent_dim,
        predict_residual=not args.no_residual,
    )
    model.compile(
        optimizer=tf.keras.optimizers.Adam(learning_rate=args.learning_rate),
        loss=make_charbonnier_ssim_loss(args.charb_weight, args.ssim_weight),
        metrics=[tf.keras.metrics.RootMeanSquaredError(name="rmse")],
    )

    callbacks = [
        tf.keras.callbacks.ReduceLROnPlateau(
            monitor="val_loss", factor=0.5, patience=4, min_lr=1e-5, verbose=1
        ),
        tf.keras.callbacks.EarlyStopping(
            monitor="val_loss", patience=10, restore_best_weights=True, verbose=1
        ),
    ]

    history = model.fit(train_ds, validation_data=val_ds, epochs=args.epochs, callbacks=callbacks)
    test_loss, test_rmse = model.evaluate(x_test, y_test, batch_size=args.batch_size, verbose=0)

    args.output_model.parent.mkdir(parents=True, exist_ok=True)
    model.save(args.output_model)

    config_path = args.output_model.parent / "model_config.json"
    config_payload = {
        "model_version": args.output_model.stem,
        "weights_file": args.output_model.name,
        "latent_dim": args.latent_dim,
        "predict_residual": not args.no_residual,
        "input_size": [128, 128, 3],
        "training": {
            "noise_type": args.noise_type,
            "min_noise_level": args.min_noise_level,
            "max_noise_level": args.max_noise_level,
            "aug_repeats": args.aug_repeats,
            "loss": "charbonnier_ssim",
            "epochs_ran": len(history.history.get("loss", [])),
            "test_loss": round(float(test_loss), 6),
            "test_rmse": round(float(test_rmse), 6),
            "test_samples": len(test_manifest),
        },
    }
    config_path.write_text(json.dumps(config_payload, indent=2), encoding="utf-8")
    print(f"Saved {args.output_model} | test_loss={test_loss:.6f} | test_rmse={test_rmse:.6f}")


if __name__ == "__main__":
    main()