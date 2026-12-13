"""The Celery broker comes from the configuration in a fresh process (API or worker)."""

from __future__ import annotations

import os
import subprocess
import sys


def test_a_fresh_process_uses_the_configured_broker() -> None:
    code = (
        "from pandit_server import jobs;"
        "print(jobs.celery_app.conf.broker_url);"
        "print(jobs.celery_app.conf.result_backend)"
    )
    env = {**os.environ, "VALKEY_URL": "redis://broker.invalid:6390/3"}
    out = subprocess.run(
        [sys.executable, "-c", code], env=env, capture_output=True, text=True, check=True
    ).stdout.split()
    assert out == ["redis://broker.invalid:6390/3"] * 2
