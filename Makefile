LABEL   := com.eim.mempressure-bar
APP     := $(HOME)/Applications/MemPressureBar.app
BINARY  := $(APP)/Contents/MacOS/MemPressureBar
PLIST   := $(HOME)/Library/LaunchAgents/$(LABEL).plist
LOG     := $(HOME)/Library/Logs/mempressure-bar.log
UID     := $(shell id -u)

.PHONY: build install uninstall restart logs

build:
	swift build -c release

install: build
	mkdir -p $(APP)/Contents/MacOS
	cp .build/release/MemPressureBar $(APP)/Contents/MacOS/
	cp Resources/Info.plist $(APP)/Contents/
	sed -e 's|__PROGRAM__|$(BINARY)|' -e 's|__LOG__|$(LOG)|' \
		Resources/$(LABEL).plist > $(PLIST)
	launchctl bootout gui/$(UID)/$(LABEL) 2>/dev/null || true
	launchctl bootstrap gui/$(UID) $(PLIST)

uninstall:
	launchctl bootout gui/$(UID)/$(LABEL) 2>/dev/null || true
	rm -f $(PLIST)
	rm -rf $(APP)

restart: install

logs:
	tail -f $(LOG)
