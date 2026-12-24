.include "Makefile.inc"

MAINTAINER=	denis@lemire.name
COMMENT=	Moonfin web client for FreeBSD Electron
WWW=		https://moonfin.io/

LICENSE=	GPLv3
LICENSE_FILE=	${FILESDIR}/LICENSE
ONLY_FOR_ARCHS=	amd64

ELECTRON_MAJOR?= 45
RUN_DEPENDS=	electron${ELECTRON_MAJOR}:devel/electron${ELECTRON_MAJOR}
TEST_DEPENDS=	Xvfb:x11-servers/xorg-server@xvfb
USES=		desktop-file-utils

do-extract:
	${MKDIR} ${WRKSRC}

do-build:
	${SH} ${FILESDIR}/build.sh ${WRKSRC} ${_DISTDIR}/${ARCHIVE} \
		${LOCALBASE} ${PREFIX} electron${ELECTRON_MAJOR}

do-install:
	cd ${WRKSRC}/tree && ${COPYTREE_SHARE} . ${STAGEDIR}${PREFIX}
	${CHMOD} ${BINMODE} ${STAGEDIR}${PREFIX}/bin/moonfin
	cd ${WRKSRC}/tree && ${FIND} . -type f | ${SED} 's,^./,,' | ${SORT} >> ${TMPPLIST}

do-test:
	${SH} ${FILESDIR}/test.sh ${STAGEDIR}${PREFIX}/bin/moonfin

.include <bsd.port.mk>
