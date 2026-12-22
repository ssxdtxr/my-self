# «Книжный квест» для iOS. Требуются Xcode 15.4, XcodeGen, SwiftLint, SwiftFormat (см. docs/ios.md).
SIMULATOR ?= iPhone 15
OS ?= 17.5
DESTINATION = platform=iOS Simulator,name=$(SIMULATOR),OS=$(OS)
DERIVED = build/DerivedData

.PHONY: generate simulator lint format build test check icons fixtures run screenshots clean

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

# UI-тесты с сохранением скриншотов экранов в build/screenshots (для сверки с досками).
screenshots: generate simulator
	rm -rf build/screenshots
	TEST_RUNNER_RQ_SCREENSHOTS=$(CURDIR)/build/screenshots xcodebuild test -project ReadingQuest.xcodeproj \
	  -scheme ReadingQuest -destination '$(DESTINATION)' -derivedDataPath $(DERIVED) -quiet \
	  -only-testing:ReadingQuestUITests
	@ls build/screenshots

# Перегенерировать иконки из src/shared/ui/quest-icons (нужен npm install в корне репозитория).
icons:
	cd .. && node ios/scripts/export-icons.mjs

# Перегенерировать эталонные сводки веб-мока для тестов паритета правил.
fixtures:
	cd .. && node ios/scripts/export-mock-fixtures.mjs

# Собрать, установить и запустить в симуляторе; аргументы мока: make run ARGS="-scenario empty"
run: build
	xcrun simctl boot '$(SIMULATOR)' 2>/dev/null || true
	open -a Simulator
	xcrun simctl install booted $(DERIVED)/Build/Products/Debug-iphonesimulator/ReadingQuest.app
	xcrun simctl launch --terminate-running-process booted app.readingquest.ios $(ARGS)

clean:
	rm -rf build ReadingQuest.xcodeproj
