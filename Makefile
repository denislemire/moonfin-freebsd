.include "multimedia/moonfin/Makefile.inc"

all:
	sh .circleci/run.sh

fetch:
	@mkdir -p .cache
	@cd .cache && if ! test -f ${ARCHIVE}; then \
	    curl --proto '=https' -fLsS --retry 3 -o ${ARCHIVE}.part ${MASTER_SITES}${ARCHIVE} && \
	    mv ${ARCHIVE}.part ${ARCHIVE}; fi
	@cd .cache && grep '^SHA256 ' ../multimedia/moonfin/distinfo | sha256sum -c -

test:
	sh multimedia/moonfin/files/test.sh /usr/local/bin/moonfin

.PHONY: all fetch test
