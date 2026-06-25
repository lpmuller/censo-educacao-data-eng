.PHONY: install test run transform checks

install:
	python -m venv .venv
	. .venv/bin/activate && pip install -r requirements.txt

test:
	PYTHONPATH=src pytest

run:
	PYTHONPATH=src python -m censo_pipeline.pipeline

transform:
	PYTHONPATH=src python -m censo_pipeline.pipeline --skip-ingest

checks:
	PYTHONPATH=src python -m censo_pipeline.checks
