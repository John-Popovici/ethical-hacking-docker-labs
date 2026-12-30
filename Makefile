.PHONY: build-base pull-base build-all run-week1 run-week2 run-week3 run-week4 run-week5 run-week6 run-week7 run-week8 run-week9 run-week10 run-week11 run-week12 stop-all clean-all down-all status solve-week1 solve-week2 solve-week3 solve-week4 solve-week5 solve-week6 solve-week7 solve-week8 solve-week9 solve-week10 solve-week11 solve-week12 solve-all netmaps

# The attacker image every lab uses. By default it is the prebuilt image on
# GHCR, so `./start.sh` just pulls it — no local build step needed. To build
# it locally instead (offline, or to customise the tools), run `make build-base`.
BASE_IMAGE ?= ghcr.io/michael-borck/ethical-base:latest

# Container engine: Docker by default; set CONTAINER_ENGINE=podman to use Podman.
ENGINE ?= $(if $(CONTAINER_ENGINE),$(CONTAINER_ENGINE),$(shell command -v docker >/dev/null 2>&1 && echo docker || echo podman))
ifeq ($(ENGINE),podman)
COMPOSE := $(shell podman compose version >/dev/null 2>&1 && echo "podman compose" || echo "podman-compose")
else
COMPOSE := docker compose
endif

# Build the shared base image locally, tagged as BASE_IMAGE so compose picks it up
build-base:
	$(ENGINE) build -f base.Dockerfile -t $(BASE_IMAGE) .

# Pull the latest prebuilt base image from GHCR
pull-base:
	$(ENGINE) pull $(BASE_IMAGE)

# Start a week's lab (stops any other running lab first)
run-week1:
	@./scripts/lab up 1
run-week2:
	@./scripts/lab up 2
run-week3:
	@./scripts/lab up 3
run-week4:
	@./scripts/lab up 4
run-week5:
	@./scripts/lab up 5
run-week6:
	@./scripts/lab up 6
run-week7:
	@./scripts/lab up 7
run-week8:
	@./scripts/lab up 8
run-week9:
	@./scripts/lab up 9
run-week10:
	@./scripts/lab up 10
run-week11:
	@./scripts/lab up 11
run-week12:
	@./scripts/lab up 12

# Build base, then build any per-lab target images declared in compose files
build-all:
	$(MAKE) build-base
	@for week in $$(seq 1 12); do \
		dir="labs/week$$week"; \
		if [ -f "$$dir/docker-compose.yml" ] || [ -f "$$dir/docker-compose.yaml" ]; then \
			echo "==> Building $$dir"; \
			(cd "$$dir" && $(COMPOSE) build); \
		fi; \
	done

# Run the automated solver/answer extractor for a week
solve-week1 solve-week2 solve-week3 solve-week4 solve-week5 solve-week6 \
solve-week7 solve-week8 solve-week9 solve-week10 solve-week11 solve-week12:
	@week="$(patsubst solve-week%,%,$@)"; ./scripts/solve-labs "$$week"
solve-all:
	@./scripts/solve-labs all

# Stop every week (silently skips the docs-only week and weeks already down)
stop-all:
	@for week in $$(seq 1 12); do \
		dir="labs/week$$week"; \
		if [ -f "$$dir/docker-compose.yml" ] || [ -f "$$dir/docker-compose.yaml" ]; then \
			(cd "$$dir" && $(COMPOSE) down --remove-orphans 2>/dev/null || true); \
		fi; \
	done

# Show which weeks are available
status:
	@./scripts/lab status

# Clean unused images
clean-all:
	$(ENGINE) system prune -f

# Down all + clean
down-all: stop-all clean-all

netmaps: ## Regenerate network-map SVGs (docs/diagrams/)
	python3 tools/gen-netmap.py
