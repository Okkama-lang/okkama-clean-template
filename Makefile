OKKAMA ?= okkama
PORT ?= 8080

.PHONY: build cli web worker cron cron-demo test test-interpreter
build:
	mkdir -p target
	$(OKKAMA) build src/cmd/cli.ok -o target/cli.spb
	$(OKKAMA) build src/cmd/web.ok -o target/web.spb
	$(OKKAMA) build src/cmd/worker.ok -o target/worker.spb
	$(OKKAMA) build src/cmd/cron.ok -o target/cron.spb

cli:
	$(OKKAMA) run src/cmd/cli.ok

web:
	$(OKKAMA) run src/cmd/web.ok $(PORT)

worker:
	$(OKKAMA) run src/cmd/worker.ok

cron:
	$(OKKAMA) run src/cmd/cron.ok "$(URL)"

cron-demo:
	$(OKKAMA) run src/cmd/cron.ok --demo

test:
	$(OKKAMA) run -t tests/template.ok

test-interpreter:
	SPARROW_CORE_INTERPRET=1 $(OKKAMA) run -t tests/template.ok
