import os
import subprocess
from botocore.session import get_session
from botocore.config import Config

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
