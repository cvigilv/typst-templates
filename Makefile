.PHONY: help manuscript paper

OUT         ?= ..
TITLE       ?= Untitled Manuscript
SHORT_TITLE ?= $(TITLE)
DATE        ?= $(shell date "+%B %d, %Y")
COLUMNS     ?= 2
ME          ?= me.json
CLEANUP     ?= 1
FORCE       ?= 0

help:
	@echo "Usage:"
	@echo "  make manuscript [OUT=..] [TITLE=\"...\"] [COLUMNS=1|2] [CLEANUP=1|0]"
	@echo ""
	@echo "Targets:"
	@echo "  manuscript (paper)  Initialize a new paper from manuscript/template.typ and me.json,"
	@echo "                      prefilled with today's date, then remove this template repo."
	@echo ""
	@echo "Examples:"
	@echo "  git clone <repo> typst-templates && make -C typst-templates manuscript"
	@echo "  git clone <repo> paper && make -C paper manuscript OUT=."
	@echo "  make manuscript OUT=../paper TITLE=\"My Study\" COLUMNS=1"

paper: manuscript

manuscript:
	@set -eu; \
	REPO_DIR="$$(cd "$(CURDIR)" && pwd -P)"; \
	mkdir -p "$(OUT)"; \
	DEST_DIR="$$(cd "$(OUT)" && pwd -P)"; \
	if [ "$(CLEANUP)" = "1" ]; then \
		case "$$DEST_DIR" in \
			"$$REPO_DIR"/*) \
				echo "Error: OUT ($$DEST_DIR) is inside the template repo ($$REPO_DIR)." >&2; \
				echo "Use OUT=. (in-place) or a directory outside the repo (e.g. OUT=../paper)." >&2; \
				exit 1 ;; \
		esac; \
	fi; \
	if [ -e "$$DEST_DIR/main.typ" ] && [ "$(FORCE)" != "1" ]; then \
		echo "Error: $$DEST_DIR/main.typ already exists. Pass FORCE=1 to overwrite." >&2; \
		exit 1; \
	fi; \
	cp "$$REPO_DIR/manuscript/template.typ" "$$DEST_DIR/template.typ"; \
	cp "$$REPO_DIR/$(ME)" "$$DEST_DIR/authors.json"; \
	if [ ! -e "$$DEST_DIR/references.bib" ] || [ "$(FORCE)" = "1" ]; then \
		printf '%% Add BibTeX entries here and cite them with @key in main.typ.\n' > "$$DEST_DIR/references.bib"; \
	fi; \
	{ \
		printf '#import "template.typ": manuscript, algorithm, kw, cmt, full-page-figure, full-page-table\n\n'; \
		printf '#show: manuscript.with(\n'; \
		printf '  title: "%s",\n' "$(TITLE)"; \
		printf '  short-title: "%s",\n' "$(SHORT_TITLE)"; \
		printf '  date: "%s",\n' "$(DATE)"; \
		printf '  keywords: (),\n'; \
		printf '  authors: json("authors.json"),\n'; \
		printf '  columns: %s,\n' "$(COLUMNS)"; \
		printf '  numbered-headings: false,\n'; \
		printf '  abstract: [\n'; \
		printf '    Write your abstract here.\n'; \
		printf '  ],\n'; \
		printf ')\n\n'; \
		printf '= Introduction\n\n'; \
		printf 'Start writing here.\n\n'; \
		printf '= Materials and Methods\n\n'; \
		printf '= Results\n\n'; \
		printf '= Discussion\n\n'; \
		printf '#bibliography("references.bib")\n'; \
	} > "$$DEST_DIR/main.typ"; \
	if [ "$(CLEANUP)" = "1" ]; then \
		if [ "$$DEST_DIR" = "$$REPO_DIR" ]; then \
			rm -rf "$$REPO_DIR/.git" "$$REPO_DIR/LICENSE" "$$REPO_DIR/README.md" "$$REPO_DIR/Makefile" "$$REPO_DIR/me.json" "$$REPO_DIR/manuscript"; \
		else \
			rm -rf "$$REPO_DIR"; \
		fi; \
	fi; \
	echo "Initialized manuscript in $$DEST_DIR (date: $(DATE))."; \
	echo "Compile with: typst compile main.typ"
