BINARY_NAME=bun
ALIAS_NAME=coffee-bun
BIN_DIR=bin
INSTALL_DIR=$(HOME)/.local/bin

.PHONY: all build install test e2e validate coverage lint formula clean

all: build

build:
	@mkdir -p $(BIN_DIR)
	@rm -f $(BIN_DIR)/$(BINARY_NAME) $(BIN_DIR)/$(ALIAS_NAME)
	up build -O2 -o $(BIN_DIR)/$(BINARY_NAME) src/main.up
	@which codesign >/dev/null 2>&1 && codesign -s - -f $(BIN_DIR)/$(BINARY_NAME) 2>/dev/null || true
	@ln -sf $(BINARY_NAME) $(BIN_DIR)/$(ALIAS_NAME)
	@echo "Binaries built at $(BIN_DIR)/$(BINARY_NAME) and $(BIN_DIR)/$(ALIAS_NAME)"

install: build
	@mkdir -p $(INSTALL_DIR)
	@rm -f $(INSTALL_DIR)/$(BINARY_NAME) $(INSTALL_DIR)/$(ALIAS_NAME)
	install -m 755 $(BIN_DIR)/$(BINARY_NAME) $(INSTALL_DIR)/$(BINARY_NAME)
	@which codesign >/dev/null 2>&1 && codesign -s - -f $(INSTALL_DIR)/$(BINARY_NAME) 2>/dev/null || true
	@ln -sf $(INSTALL_DIR)/$(BINARY_NAME) $(INSTALL_DIR)/$(ALIAS_NAME)
	@echo "Installed $(BINARY_NAME) and $(ALIAS_NAME) to $(INSTALL_DIR)"

test:
	up test tests/

e2e: build
	bash tests/e2e_functional_test.sh

validate: build
	./$(BIN_DIR)/$(BINARY_NAME) validate --no-color

coverage:
	up test --coverage --no-cache tests/

lint:
	up lint src/ tests/

formula: build
	./$(BIN_DIR)/$(BINARY_NAME) brew formula --no-color --write Formula/coffee-bun.rb

clean:
	rm -rf $(BIN_DIR)
