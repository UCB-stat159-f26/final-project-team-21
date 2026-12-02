# Makefile for the Stat 159 final project (Team 21)
#
#   make env    create the conda environment, or update it if it exists
#   make data   download the raw BPD datasets into data/raw/
#   make all    run every notebook (analysis notebooks first, then main)
#   make test   run the testthat unit tests for the functions in utils/

ENV_NAME := bpd-final
CONDA    ?= conda

# Analysis notebooks run in name order, so prefix them with numbers
# (01_eda.ipynb, 02_..., ...). main.ipynb runs last.
ANALYSIS_NB := $(sort $(wildcard notebooks/*.ipynb))
NBEXEC      := jupyter nbconvert --to notebook --execute --inplace

.PHONY: all env data test

all:
	@for nb in $(ANALYSIS_NB) main.ipynb; do \
		if [ -f "$$nb" ]; then \
			echo "==> Running $$nb"; \
			$(NBEXEC) "$$nb" || exit 1; \
		fi; \
	done

env:
	@if $(CONDA) env list | grep -qE "^$(ENV_NAME)[[:space:]]"; then \
		echo "==> Updating existing environment $(ENV_NAME)"; \
		$(CONDA) env update -n $(ENV_NAME) -f environment.yml --prune; \
	else \
		echo "==> Creating environment $(ENV_NAME)"; \
		$(CONDA) env create -f environment.yml; \
	fi

data:
	Rscript utils/download_data.R

test:
	@if ls tests/test*.R >/dev/null 2>&1; then \
		Rscript -e 'testthat::test_dir("tests", stop_on_failure = TRUE)'; \
	else \
		echo "No tests yet in tests/"; \
	fi
