.PHONY: help dev dev-api dev-web provision

help:
	@echo "Reelwise — Catalyst-powered video recommendations"
	@echo ""
	@echo "  make dev        - Backend + frontend in one process, http://localhost:8002"
	@echo "  make dev-api    - API only (no static frontend), http://localhost:8002"
	@echo "  make dev-web    - Static frontend only, http://localhost:5174 (set frontend/config.js API base)"
	@echo "  make provision  - Create/refresh the Catalyst demo project, flags and SDK key"

dev:
	cd backend && SERVE_STATIC=1 uv run --with-requirements requirements.txt uvicorn app:app --reload --port 8002

dev-api:
	cd backend && uv run --with-requirements requirements.txt uvicorn app:app --reload --port 8002

dev-web:
	cd frontend && python3 -m http.server 5174

provision:
	uv run --with httpx python scripts/provision_demo.py --write-env
