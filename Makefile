.PHONY: check check-strict download-tools tlc validate-manifest

check:
	./scripts/check.sh

check-strict: download-tools
	REQUIRE_TLC=1 TLA2TOOLS_JAR=.tools/tla2tools.jar ./scripts/check.sh

download-tools:
	./scripts/download_tla2tools.sh

tlc:
	TLA2TOOLS_JAR=.tools/tla2tools.jar ./scripts/check_tlc.sh

tlc-coverage:
	TLC_COVERAGE=1 TLA2TOOLS_JAR=.tools/tla2tools.jar ./scripts/check_tlc.sh

validate-manifest:
	./scripts/validate_manifest.sh
