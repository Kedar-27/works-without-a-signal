.PHONY: run test build open

run:   ## Build, install and launch on an iPhone simulator
	@scripts/run.sh

test:  ## Run the tests on an iPhone simulator
	@scripts/test.sh

build: ## Build only
	@xcodebuild -project FieldVisits.xcodeproj -scheme FieldVisits \
		-destination "id=$$(scripts/pick-simulator.sh)" -derivedDataPath build/DerivedData -quiet build

open:  ## Open the project in Xcode
	@open FieldVisits.xcodeproj
