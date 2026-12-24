"""Shared fixtures for Python binding tests."""

import os
from pathlib import Path

import pytest


@pytest.fixture(scope="session")
def test_data_dir() -> Path:
    """Path to the workspace-level shared test data directory."""
    # Set this variable to test an installed wheel, which is outside the workspace.
    override = os.environ.get("BERNARD_LEDIT_TEST_DATA")
    if override:
        return Path(override)
    return Path(__file__).resolve().parents[4] / "tests" / "data"
