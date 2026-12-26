import tensorflow as tf
from tensorflow.keras import layers, models


class ResidualScaleLayer(layers.Layer):
    def __init__(self, scale: float = 0.5, **kwargs):
        super().__init__(**kwargs)
        self.scale = float(scale)

    def call(self, x: tf.Tensor) -> tf.Tensor:
        return x * self.scale

    def compute_output_shape(self, input_shape):
        return input_shape

    def get_config(self):
        cfg = super().get_config()
        cfg["scale"] = self.scale
        return cfg


class ResidualSubtractClipLayer(layers.Layer):
    def call(self, inputs):
        noisy_in, residual = inputs
        return tf.clip_by_value(noisy_in - residual, 0.0, 1.0)

    def compute_output_shape(self, input_shape):
        if isinstance(input_shape, (list, tuple)) and len(input_shape) == 2:
            return input_shape[0]
        return input_shape


def _res_block(x: tf.Tensor, filters: int) -> tf.Tensor:
    shortcut = x
    if x.shape[-1] != filters:
        shortcut = layers.Conv2D(filters, 1, padding="same")(shortcut)

    h = layers.Conv2D(filters, 3, padding="same", use_bias=False)(x)
    h = layers.BatchNormalization()(h)
    h = layers.Activation("swish")(h)
    h = layers.Conv2D(filters, 3, padding="same", use_bias=False)(h)
    h = layers.BatchNormalization()(h)

    out = layers.Add()([shortcut, h])
    return layers.Activation("swish")(out)


def build_dcae(
        input_shape: tuple[int, int, int] = (128, 128, 3),
        latent_dim: int = 64,
        predict_residual: bool = True,
) -> models.Model:
    inputs = layers.Input(shape=input_shape, name="noisy_input")

    # Encoder
    e1 = _res_block(inputs, 32)
    p1 = layers.MaxPooling2D(2, padding="same")(e1)  # 64x64

    e2 = _res_block(p1, 64)
    p2 = layers.MaxPooling2D(2, padding="same")(e2)  # 32x32

    e3 = _res_block(p2, 128)
    p3 = layers.MaxPooling2D(2, padding="same")(e3)  # 16x16

    # Bottleneck
    b = layers.Conv2D(latent_dim, 3, padding="same", activation="swish", name="latent_conv")(p3)
    b = _res_block(b, 128)

    # Decoder with skip connections
    u3 = layers.UpSampling2D(2, interpolation="bilinear")(b)
    d3 = layers.Concatenate()([u3, e3])
    d3 = _res_block(d3, 128)

    u2 = layers.UpSampling2D(2, interpolation="bilinear")(d3)
    d2 = layers.Concatenate()([u2, e2])
    d2 = _res_block(d2, 64)

    u1 = layers.UpSampling2D(2, interpolation="bilinear")(d2)
    d1 = layers.Concatenate()([u1, e1])
    d1 = _res_block(d1, 32)

    raw_head = layers.Conv2D(3, 3, padding="same", activation="tanh", name="head_out")(d1)

    if predict_residual:
        residual = ResidualScaleLayer(scale=0.5, name="residual_scale")(raw_head)
        outputs = ResidualSubtractClipLayer(name="denoised_output")([inputs, residual])
    else:
        outputs = layers.Activation("sigmoid", name="denoised_output")(raw_head)

    return models.Model(inputs=inputs, outputs=outputs, name=f"dcae_res_lat_{latent_dim}")


def compile_dcae(model: models.Model, lr: float = 1e-3) -> models.Model:
    model.compile(
        optimizer=tf.keras.optimizers.Adam(learning_rate=lr),
        loss="mse",
        metrics=[tf.keras.metrics.RootMeanSquaredError(name="rmse")],
    )
    return model