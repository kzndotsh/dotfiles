---
paths:
  - "**/*.py"
  - "**/pyproject.toml"
---

# Python

- Python 3.12 from mise; manage deps and venvs with `uv` (`uv add`, `uv run`). No bare `pip install`.
- mise exports `UV_PYTHON`, which beats `VIRTUAL_ENV`: for an ad-hoc venv use `uv pip install --python <venv>/bin/python`, or `uv run` inside a project.
- Lint and format with `ruff check --fix` and `ruff format`.
- Type hints on public functions. Use `pathlib`, `httpx` over `requests` for new async code, `rich`/`typer` for CLIs.
- One-off scripts: if the global mise Python already has the libs, run it directly; otherwise a PEP 723 header (`# /// script`) plus `uv run script.py`.
