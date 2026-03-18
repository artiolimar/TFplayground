import tensorflow as tf

# ---------------------------
#  Multi-worker strategy
# ---------------------------
strategy = tf.distribute.MultiWorkerMirroredStrategy()

print("[TF] Num replicas in sync:", strategy.num_replicas_in_sync)
print("[TF] Available CPUs:", tf.config.list_physical_devices("CPU"))

# ---------------------------
#  Build dataset
# ---------------------------

# Same tiny example: y = 2x + 1
x = tf.constant([[1.0], [2.0], [3.0], [4.0]], dtype=tf.float32)
y = 2.0 * x + 1.0

# Use a tf.data dataset (TF will shard it automatically across workers)
global_batch_size = 4
dataset = tf.data.Dataset.from_tensor_slices((x, y))
dataset = dataset.repeat().batch(global_batch_size)

# ---------------------------
#  Build and compile model
# ---------------------------
with strategy.scope():
    model = tf.keras.Sequential([
        tf.keras.layers.Dense(1, input_shape=(1,))
    ])

    model.compile(
        optimizer=tf.keras.optimizers.SGD(learning_rate=0.1),
        loss="mse",
    )

# ---------------------------
#  Train
# ---------------------------
# Let only the chief worker show logs
verbose = 1 if tf.distribute.has_strategy() else 0

model.fit(
    dataset,
    epochs=5,
    steps_per_epoch=10,
    verbose=verbose
)

# ---------------------------
# Predict only on chief
# ---------------------------
try:
    # TensorFlow 2.12+ has this utility
    from tensorflow.python.distribute.multi_worker_util import is_chief
    chief = is_chief()
except Exception:
    # Fallback: usually worker 0 is chief
    chief = True

if chief:
    preds = model.predict(x, verbose=0)
    print("[TF] Final predictions:", preds.reshape(-1))
