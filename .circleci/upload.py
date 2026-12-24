import os
import sys
import json
import subprocess
from botocore.session import get_session
from botocore.config import Config

def op(*args):
    return subprocess.check_output(["op", *args], text=True).strip()

matches = []
for vault in json.load(sys.stdin):
    items = json.loads(op("item", "list", "--vault", vault["id"], "--format=json"))
    for item in items:
        title = item["title"].lower()
        if ("package" in title or "pkg" in title) and ("freebsd" in title or "ehws" in title):
            matches.append((vault["id"], item["id"]))
if len(matches) != 1:
    sys.exit(f"Expected one FreeBSD package publisher, found {len(matches)}")
vault, item = matches[0]
for key, field in [("AWS_ACCESS_KEY_ID", "s3AccessKey"), ("AWS_SECRET_ACCESS_KEY", "s3SecretKey")]:
    os.environ[key] = op("read", f"op://{vault}/{item}/{field}")
del os.environ["OP_SERVICE_ACCOUNT_TOKEN"]

client = get_session().create_client(
    "s3", region_name="us-east-1", endpoint_url=os.environ["EHWS_S3_ENDPOINT"],
    config=Config(signature_version="s3v4", s3={"addressing_style": "path"},
                  request_checksum_calculation="when_required"))
url = client.generate_presigned_url("put_object", Params={
    "Bucket": os.environ["EHWS_S3_BUCKET"],
    "Key": "FreeBSD:16:amd64/latest/builds/308f7bd0ed3cc448ca3a84331a0428e8ff145a56f38e7f515bae655c27d90f76/electron45-45.8.1_1.pkg"
}, ExpiresIn=900)
subprocess.run(["openssl", "cms", "-encrypt", "-aes256", "-outform", "DER",
                "-out", "upload.cms", ".circleci/upload.crt"], input=url.encode(), check=True)
