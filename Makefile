RUN=uv run
VERSION = $(shell git tag | tail -1)

.PHONY: test unit-tests integration-tests docs clean install dev lint format type-check security-check help

help: ## Show this help message
	@echo "Available targets:"
	@awk 'BEGIN {FS = ":.*?## "} /^[a-zA-Z_-]+:.*?## / {printf "\033[36m%-20s\033[0m %s\n", $$1, $$2}' $(MAKEFILE_LIST)

install: ## Install the package in development mode
	uv sync

dev: ## Install all dependencies including dev tools
	uv sync --all-extras

test: unit-tests integration-tests ## Run all tests

unit-tests: ## Run unit tests
	$(RUN) pytest tests/unit/ -v

integration-tests: ## Run integration tests
	$(RUN) pytest tests/integration/ -v

test-with-coverage: ## Run tests with coverage report
	$(RUN) pytest tests/ --cov=kgx --cov-report=term-missing --cov-report=html --cov-report=xml

lint: ## Run linting checks
	$(RUN) ruff check .

format: ## Format code
	$(RUN) black .
	$(RUN) ruff check --fix .

type-check: ## Run type checking
	$(RUN) mypy kgx

security-check: ## Run security checks
	$(RUN) pip-audit

quality-check: lint type-check security-check ## Run all quality checks

docs: ## Build documentation
	cd docs && $(RUN) make html

docs-serve: ## Serve documentation locally
	cd docs && $(RUN) python -m http.server 8000 --directory _build/html

clean: ## Clean up build artifacts and caches
	rm -rf build/
	rm -rf dist/
	rm -rf *.egg-info/
	rm -rf .pytest_cache/
	rm -rf .mypy_cache/
	rm -rf .ruff_cache/
	rm -rf htmlcov/
	find . -type d -name __pycache__ -exec rm -rf {} +
	find . -type f -name "*.pyc" -delete

# Clean up intermediate schema files
schema-clean: ## Clean up intermediate schema files
	@echo "Cleaning up intermediate schema files..."
	rm -f kgx/schema/kgx_merged.yaml kgx/schema/kgx_final.yaml kgx/schema/derived_kgx_schema.yaml
	rm -f kgx/schema/transformations/full_transform.transform.yaml

# Merge imported schemas (biolink-model) into a single file
schema-merge: schema-clean ## Merge schemas
	@echo "Merging schemas..."
	$(RUN) gen-linkml --mergeimports --format yaml kgx/schema/kgx.yaml -o kgx/schema/kgx_merged.yaml

# Generate transformation specification
schema-transform: schema-merge ## Generate transformation specification
	@echo "Generating transformation specification..."
	$(RUN) python kgx/schema/scripts/generate_transform.py kgx/schema/kgx_merged.yaml kgx/schema/transformations/full_transform.transform.yaml

# Apply transformation to create final schema
schema-apply: schema-transform ## Apply transformation
	@echo "Applying transformation..."
	$(RUN) linkml-map derive-schema -T kgx/schema/transformations/full_transform.transform.yaml -o kgx/schema/kgx_complete.yaml kgx/schema/kgx_merged.yaml

# Complete schema build process
schema: schema-apply ## Build complete schema
	@echo "Schema build complete. Final schema is at kgx/schema/kgx_complete.yaml"

# Docker targets
docker-build: ## Build Docker image
	docker build -t kgx:latest .

docker-neo4j-test: ## Start Neo4j containers for testing
	docker run -d --rm --name kgx-neo4j-integration-test -p 7474:7474 -p 7687:7687 --env NEO4J_AUTH=neo4j/test neo4j:5.25
	docker run -d --rm --name kgx-neo4j-unit-test -p 8484:7474 -p 8888:7687 --env NEO4J_AUTH=neo4j/test neo4j:5.25

docker-neo4j-stop: ## Stop Neo4j containers
	docker stop kgx-neo4j-integration-test kgx-neo4j-unit-test || true

# Build and publish targets
build: clean ## Build package
	uv build

publish-test: build ## Publish to test PyPI
	uv publish --repository testpypi

publish: build ## Publish to PyPI
	uv publish
