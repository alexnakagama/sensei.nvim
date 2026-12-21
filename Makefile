NVIM ?= nvim
MINI_DIR := deps/mini.nvim

.PHONY: deps test test-file lint fmt verify

deps: $(MINI_DIR)

$(MINI_DIR):
	git clone --depth 1 --filter=blob:none https://github.com/echasnovski/mini.nvim $(MINI_DIR)

test: deps
	$(NVIM) --headless --noplugin -u tests/minimal_init.lua -c "lua MiniTest.run()"

test-file: deps
	$(NVIM) --headless --noplugin -u tests/minimal_init.lua -c "lua MiniTest.run_file('$(FILE)')"

lint:
	stylua --check .
	selene .

fmt:
	stylua .

verify: lint test
