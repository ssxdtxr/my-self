# «Книжный квест» для iOS. Требуются Xcode 15.4, XcodeGen, SwiftLint, SwiftFormat (см. docs/ios.md).
SIMULATOR ?= iPhone 15
OS ?= 17.5
DESTINATION = platform=iOS Simulator,name=$(SIMULATOR),OS=$(OS)
DERIVED = build/DerivedData

.PHONY: generate simulator lint format build test check integration run screenshots ipa clean

generate:
	xcodegen generate --quiet

# Создаёт симулятор, если его ещё нет (на чистом Mac есть только рантайм iOS).
simulator:
	@xcrun simctl list devices available | grep -q '    $(SIMULATOR) (' || \
	  xcrun simctl create '$(SIMULATOR)' com.apple.CoreSimulator.SimDeviceType.$(subst $(eval) ,-,$(SIMULATOR)) \
	  com.apple.CoreSimulator.SimRuntime.iOS-$(subst .,-,$(OS))

lint:
	swiftformat --lint .
	swiftlint lint --strict --quiet

format:
	swiftformat .
	swiftlint lint --fix --quiet

build: generate simulator
	xcodebuild build -project ReadingQuest.xcodeproj -scheme ReadingQuest \
	  -destination '$(DESTINATION)' -derivedDataPath $(DERIVED) -quiet

test: generate simulator
	xcodebuild test -project ReadingQuest.xcodeproj -scheme ReadingQuest \
	  -destination '$(DESTINATION)' -derivedDataPath $(DERIVED) -quiet

check: lint test

# The HTTP client against a real server: starts server/ on a free port with a database in memory.
PORT ?= 18765
integration: generate simulator
	@mkdir -p build/integration
	@PORT=$(PORT) DATABASE=:memory: node --disable-warning=ExperimentalWarning ../server/src/main.ts \
	  > build/integration/server.log 2>&1 & echo $$! > build/integration/server.pid
	@sleep 1
	@trap 'kill $$(cat build/integration/server.pid)' EXIT; \
	TEST_RUNNER_RQ_SERVER_URL=http://127.0.0.1:$(PORT) xcodebuild test -project ReadingQuest.xcodeproj \
	  -scheme ReadingQuest -destination '$(DESTINATION)' -derivedDataPath $(DERIVED) -quiet \
	  -only-testing:ReadingQuestTests/ServerIntegrationTests

# UI-тесты с сохранением скриншотов экранов в build/screenshots (для сверки с досками).
screenshots: generate simulator
	rm -rf build/screenshots
	TEST_RUNNER_RQ_SCREENSHOTS=$(CURDIR)/build/screenshots xcodebuild test -project ReadingQuest.xcodeproj \
	  -scheme ReadingQuest -destination '$(DESTINATION)' -derivedDataPath $(DERIVED) -quiet \
	  -only-testing:ReadingQuestUITests
	@ls build/screenshots

# Собрать, установить и запустить в симуляторе; аргументы мока: make run ARGS="-scenario empty"
run: build
	xcrun simctl boot '$(SIMULATOR)' 2>/dev/null || true
	open -a Simulator
	xcrun simctl install booted $(DERIVED)/Build/Products/Debug-iphonesimulator/ReadingQuest.app
	xcrun simctl launch --terminate-running-process booted app.readingquest.ios $(ARGS)

# Неподписанный ReadingQuest.ipa для SideStore (он подписывает сам). Номер сборки: make ipa BUILD=42
BUILD ?= 1
ipa: generate
	xcodebuild build -project ReadingQuest.xcodeproj -scheme ReadingQuest -configuration Release \
	  -destination 'generic/platform=iOS' -derivedDataPath $(DERIVED) -quiet \
	  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY= \
	  CURRENT_PROJECT_VERSION=$(BUILD) MARKETING_VERSION=0.1.$(BUILD)
	rm -rf build/ipa && mkdir -p build/ipa/Payload
	cp -R $(DERIVED)/Build/Products/Release-iphoneos/ReadingQuest.app build/ipa/Payload/
	cd build/ipa && zip -qry ReadingQuest.ipa Payload
	@echo build/ipa/ReadingQuest.ipa

clean:
	rm -rf build ReadingQuest.xcodeproj
