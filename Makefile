# =============================================================================
# Arduino CLI Build System for ESP32 Bluepad32 RC Car
# =============================================================================

# Project config
SKETCH       := firmware
BUILD_DIR    := build
FQBN         := esp32-bluepad32:esp32:esp32doit-devkit-v1
PORT         := /dev/cu.URT0
UPLOAD_SPEED := 921600

# Board options (comma-separated, no spaces)
BOARD_OPTS   := UploadSpeed=$(UPLOAD_SPEED)

# arduino-cli binary
CLI          := arduino-cli

# Serial monitor baud rate
MONITOR_BAUD := 115200

# =============================================================================
# Targets
# =============================================================================

.PHONY: all compile upload upload-ota monitor clean libs boards help setup

all: help

# --- Build -------------------------------------------------------------------

compile:
	@echo "==> Compiling $(SKETCH) for $(FQBN)..."
	$(CLI) compile \
		--fqbn "$(FQBN):$(BOARD_OPTS)" \
		--build-path "$(BUILD_DIR)" \
		--warnings default \
		"$(SKETCH)"
	@echo "==> Build complete."

# --- Upload ------------------------------------------------------------------

upload: compile
	@echo "==> Uploading to $(PORT)..."
	$(CLI) upload \
		--fqbn "$(FQBN):$(BOARD_OPTS)" \
		--port "$(PORT)" \
		--input-dir "$(BUILD_DIR)"
	@echo "==> Upload complete."

upload-ota: compile
	@echo "==> Upload via OTA (implement IP if needed)..."
	$(CLI) upload \
		--fqbn "$(FQBN):$(BOARD_OPTS)" \
		--port "ota" \
		--input-dir "$(BUILD_DIR)"

# --- Serial Monitor ----------------------------------------------------------

monitor:
	$(CLI) monitor --port "$(PORT)" --config baudrate=$(MONITOR_BAUD)

monitor-raw:
	@echo "Opening raw serial on $(PORT) at $(MONITOR_BAUD)..."
	@command -v screen >/dev/null && screen "$(PORT)" $(MONITOR_BAUD) || \
	 command -v minicom >/dev/null && minicom -D "$(PORT)" -b $(MONITOR_BAUD) || \
	 echo "Install screen or minicom for raw serial."

# --- Library Management ------------------------------------------------------

libs:
	@$(CLI) lib list

libs-search:
	@read -p "Search query: " q; \
	$(CLI) lib search "$$q"

libs-install:
	@read -p "Library name: " lib; \
	$(CLI) lib install "$$lib"

libs-remove:
	@$(CLI) lib list | awk 'NR>2 {print NR-2": "$$1}' ; \
	read -p "Number to remove: " n; \
	lib=$$($(CLI) lib list | awk 'NR>2 && NR-2=='$$n' {print $$1}'); \
	if [ -n "$$lib" ]; then \
		$(CLI) lib uninstall "$$lib" && echo "Removed $$lib"; \
	else \
		echo "Invalid selection."; \
	fi

libs-update:
	$(CLI) lib update --check

# --- Board Management --------------------------------------------------------

boards:
	@$(CLI) board listall | grep -i "esp32\|bluepad"

boards-search:
	@read -p "Search query: " q; \
	$(CLI) board listall "$$q"

boards-installed:
	$(CLI) board listall

# --- Setup (install board + required libs) -----------------------------------

setup:
	@echo "==> Adding ESP32 Bluepad32 board manager URL..."
	$(CLI) config init 2>/dev/null || true
	$(CLI) config add board_manager.additional_urls \
		https://raw.githubusercontent.com/ricardoquesada/esp32-arduino-lib-builder/master/bluepad32_files/package_esp32_bluepad32_index.json
	$(CLI) config add board_manager.additional_urls \
		https://raw.githubusercontent.com/espressif/arduino-esp32/gh-pages/package_esp32_dev_index.json
	@echo "==> Updating board index..."
	$(CLI) core update-index
	@echo "==> Installing ESP32 Bluepad32 core..."
	$(CLI) core install esp32-bluepad32:esp32
	@echo "==> Installing required libraries..."
	$(CLI) lib install "Bluepad32" "ESP32Servo"
	@echo "==> Setup complete."

# --- Utility -----------------------------------------------------------------

clean:
	rm -rf "$(BUILD_DIR)"
	@echo "==> Clean."

size:
	$(CLI) compile \
		--fqbn "$(FQBN):$(BOARD_OPTS)" \
		--build-path "$(BUILD_DIR)" \
		--optimize-for-size \
		--board-options "DebugLevel=none" \
		"$(SKETCH)" 2>&1 | grep -E "RAM|Flash|Sketch"

dist-info:
	@echo "FQBN:        $(FQBN)"
	@echo "Port:        $(PORT)"
	@echo "Sketch:      $(SKETCH)"
	@echo "Build dir:   $(BUILD_DIR)"
	@echo "Upload speed: $(UPLOAD_SPEED)"

# --- Help --------------------------------------------------------------------

help:
	@echo "Arduino CLI Build System"
	@echo ""
	@echo "Targets:"
	@echo "  make compile       Compile the sketch"
	@echo "  make upload        Compile and upload via USB"
	@echo "  make upload-ota    Compile and upload via OTA"
	@echo "  make monitor       Open serial monitor (115200)"
	@echo "  make monitor-raw   Open raw serial (screen/minicom)"
	@echo ""
	@echo "  make libs          List installed libraries"
	@echo "  make libs-search   Search for a library"
	@echo "  make libs-install  Install a library"
	@echo "  make libs-remove   Remove a library (interactive)"
	@echo "  make libs-update   Check for library updates"
	@echo ""
	@echo "  make boards        List ESP32/Bluepad32 boards"
	@echo "  make boards-search Search boards by name"
	@echo "  make boards-installed  List all installed boards"
	@echo ""
	@echo "  make setup         Install board core + required libs"
	@echo "  make clean         Remove build artifacts"
	@echo "  make size          Show sketch size info"
	@echo "  make dist-info     Show project configuration"
	@echo "  make help          This help"
	@echo ""
	@echo "Config:"
	@echo "  FQBN:   $(FQBN)"
	@echo "  PORT:   $(PORT)"
	@echo "  BAUD:   $(MONITOR_BAUD)"
