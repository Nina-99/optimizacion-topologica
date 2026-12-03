"""Rutas del proyecto para desarrollo y para el ejecutable PyInstaller."""

from __future__ import annotations

import sys
from pathlib import Path


def is_frozen() -> bool:
    return bool(getattr(sys, "frozen", False))


def project_root() -> Path:
    """Raíz del repo en desarrollo; carpeta del .exe en modo frozen."""
    if is_frozen():
        return Path(sys.executable).resolve().parent
    return Path(__file__).resolve().parents[2]


def data_dir() -> Path:
    """Carpeta data/, leyendo desde _MEIPASS cuando está empaquetada."""
    if is_frozen():
        return Path(getattr(sys, "_MEIPASS", project_root())) / "data"
    return project_root() / "data"


def data_path(*parts: str) -> Path:
    return data_dir().joinpath(*parts)
