"""Run every test on its own tenant and agency, so pytest never wipes the `make demo` data.

DB tests share the local Postgres with `make demo`, and the hackathon fixtures clear the
configured tenant's users, jobs and profile. Env vars beat `.env`, so these IDs win.
"""

from __future__ import annotations

import os
from datetime import UTC, datetime
from typing import Any

import pytest

os.environ["HOPE_TENANT_ID"] = "00000000-0000-4000-8000-00000000e570"
os.environ["HOPE_AGENCY_ID"] = "00000000-0000-4000-8000-0000000ae570"


# The scripted discovery pages and pasted forms in the tests give fixed 2027 deadlines.
SCRIPTED_ON = datetime(2026, 11, 7, 15, tzinfo=UTC)


@pytest.fixture(autouse=True)
def scripted_deadlines_stay_open(monkeypatch: pytest.MonkeyPatch) -> None:
    """Discovery and the requirements reader drop past deadlines: clock starts at SCRIPTED_ON."""
    from hope_discovery import agent, requirements

    shift = datetime.now(UTC) - SCRIPTED_ON

    class Clock(datetime):
        @classmethod
        def now(cls, tz: Any = None) -> datetime:
            return datetime.now(tz) - shift

    for module in (agent, requirements):
        monkeypatch.setattr(module, "datetime", Clock)
