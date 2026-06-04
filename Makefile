.PHONY: setup bot digest test
PY=tooling/.venv/bin/python
export PYTHONPATH=tooling/src

setup:        ## create venv + install deps + .env
	python3 -m venv tooling/.venv
	tooling/.venv/bin/pip install -r tooling/requirements.txt
	[ -f tooling/.env ] || cp tooling/.env.example tooling/.env
	@echo "Now edit tooling/.env"

bot:          ## run the Discord ingest bot in the foreground
	$(PY) -m etcontext.discord_bot

digest:       ## run one digest pass now (needs gh + claude logged in)
	$(PY) -m etcontext.digest

test:         ## sanity-check the SoT files parse (mirrors CI)
	$(PY) -c "import yaml; yaml.safe_load(open('contracts/api/openapi.yaml')); print('openapi ok')"
	$(PY) -c "import json; json.load(open('contracts/design/tokens.json')); print('tokens ok')"
