"""Check the public Cloud Run web/API pair without credentials or patient data."""

import argparse
import re
from urllib.error import HTTPError
from urllib.request import Request, urlopen


def origin(value, service):
    if not re.fullmatch(rf"https://{service}-[a-z0-9.-]+\.run\.app", value):
        raise argparse.ArgumentTypeError(f"Expected the HTTPS origin of {service}")
    return value


def check(url, expected, method="GET", headers=None):
    try:
        response = urlopen(Request(url, headers=headers or {}, method=method), timeout=120)
    except HTTPError as error:
        response = error
    with response:
        if response.url != url or response.status != expected:
            raise SystemExit(f"{method} {url} expected {expected}, got {response.status} at {response.url}")
        print(method, url, response.status)
        return response.headers, response.read()


def verify(web, api):
    _, page = check(web + "/", 200)
    if b"flutter_bootstrap.js" not in page:
        raise SystemExit("Missing Flutter bootstrap")
    check(web + "/flutter_bootstrap.js", 200)
    headers, bundle = check(web + "/main.dart.js", 200)
    if "javascript" not in headers.get("Content-Type", "") or api.encode() not in bundle:
        raise SystemExit("Expected a JavaScript release compiled for the Cloud Run API")
    check(web + "/vercel.json", 404)
    for path, status in [("/health/live", 200), ("/health/ready", 200), ("/metrics", 404)]:
        check(api + path, status)
    headers, _ = check(api + "/api/v1/auth/me", 401, headers={"Origin": web})
    if headers.get("Access-Control-Allow-Origin") != web:
        raise SystemExit("Browser cannot read the session response")
    login = api + "/api/v1/auth/login"
    preflight = {
        "Origin": web,
        "Access-Control-Request-Method": "POST",
        "Access-Control-Request-Headers": "authorization,content-type",
    }
    headers, _ = check(login, 204, "OPTIONS", preflight)
    if headers.get("Access-Control-Allow-Origin") != web:
        raise SystemExit("Unexpected login origin")
    headers, _ = check(login, 403, "OPTIONS", {**preflight, "Origin": "https://unrelated.invalid"})
    if headers.get("Access-Control-Allow-Origin"):
        raise SystemExit("Unexpected cross-origin access")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("web", type=lambda value: origin(value, "vitalink-web"))
    parser.add_argument("api", type=lambda value: origin(value, "vitalink-api"))
    args = parser.parse_args()
    verify(args.web, args.api)
