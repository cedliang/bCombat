"""Read one dedicated worker's metadata and JSON observations in emission order."""

import json


def rows(path):
    lines = path.read_text().splitlines()
    return json.loads(lines[0]), [json.loads(x.split("[BCR] ", 1)[1]) for x in lines if "[BCR] " in x]
