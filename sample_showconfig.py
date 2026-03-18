import os
import json
tf_config = json.loads(os.environ['TF_CONFIG'])
print(tf_config)
