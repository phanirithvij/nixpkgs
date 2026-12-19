{
  autoreconfHook,
  cairo,
  cppunit,
  fetchFromGitHub,
  lib,
  libcap,
  libpng,
  libreoffice-collabora,
  nodejs,
  pam,
  pango,
  pixman,
  pkg-config,
  poco,
  python3,
  rsync,
  stdenv,
  zstd,
  kdePackages,
  perl,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "collabora-desktop";
  version = "26.04.6.4-1";
  src = fetchFromGitHub {
    owner = "CollaboraOnline";
    repo = "online.mirror";
    tag = "coda-${finalAttrs.version}";
    hash = "sha256-hCyY2ZzObuLSQP4B9ZKCW/yZV9xJSxyY/QUyfd5NJhs=";
  };

  __structuredAttrs = true;
  strictDeps = true;

  postPatch = ''
    patchShebangs browser/util/*.py browser/branding/*.sh scripts/*

    # In Nixpkgs, lrelease and lupdate are provided by qttools, not qtbase.
    # So they won't be found in qtpaths6's QT_BIN_DIR.
    substituteInPlace configure.ac \
      --replace-fail 'test -n "$QT_BIN_DIR" -a -x "$QT_BIN_DIR/lrelease"' 'command -v lrelease >/dev/null' \
      --replace-fail 'LRELEASE="$QT_BIN_DIR/lrelease"' 'LRELEASE="lrelease"' \
      --replace-fail 'test -n "$QT_BIN_DIR" -a -x "$QT_BIN_DIR/lupdate"' 'command -v lupdate >/dev/null' \
      --replace-fail 'LUPDATE="$QT_BIN_DIR/lupdate"' 'LUPDATE="lupdate"'

    # Fix shebangs of node_modules/.bin/* created by npm ci --offline
    substituteInPlace browser/Makefile.am \
      --replace-fail 'ci --offline' 'ci --offline && sed -i --follow-symlinks "s|^#!/usr/bin/env node|#!${nodejs}/bin/node|" node_modules/.bin/*'

    # Build coda-qt directly without gbuild static libraries from an engine build tree
    substituteInPlace Makefile.am \
      --replace-fail 'ALL_LOCAL_DEPS=build-qtapp-gbuild-libs' 'ALL_LOCAL_DEPS='
    substituteInPlace qt/Makefile.am \
      --replace-fail 'warning_flags = -Wall -Werror' 'warning_flags = -Wall' \
      --replace-fail 'GBUILD_SHARED_LIB = $(ENGINE_BUILDDIR)/workdir/LinkTarget/StaticLibrary/libshared.a' 'GBUILD_SHARED_LIB =' \
      --replace-fail 'GBUILD_WSD_LIB = $(ENGINE_BUILDDIR)/workdir/LinkTarget/StaticLibrary/libwsd.a' 'GBUILD_WSD_LIB =' \
      --replace-fail 'coda_qt_LDADD = -lstdc++ $(GBUILD_WSD_LIB) $(GBUILD_SHARED_LIB) $(POCO_LIBS)' 'coda_qt_LDADD = $(POCO_LIBS)' \
      --replace-fail 'EXTRA_coda_qt_DEPENDENCIES = $(GBUILD_WSD_LIB) $(GBUILD_SHARED_LIB) Makefile' 'EXTRA_coda_qt_DEPENDENCIES = Makefile' \
      --replace-fail '../common/SettingsStorage.cpp \' '../common/SettingsStorage.cpp \
            ../common/AIHttpTransport.cpp \
            ../common/Authorization.cpp \
            ../common/CommandControl.cpp \
            ../common/ConfigUtil.cpp \
            ../common/DraftStore.cpp \
            ../common/FileUtil.cpp \
            ../common/FileUtil-unix.cpp \
            ../common/Log-common.cpp \
            ../common/Log-poco.cpp \
            ../common/Prefs.cpp \
            ../common/ProcUtil.cpp \
            ../common/Protocol.cpp \
            ../common/RegexUtil.cpp \
            ../common/Session.cpp \
            ../common/SettingsSecrets.cpp \
            ../common/Simd.cpp \
            ../common/SpookyV2.cpp \
            ../common/StringVector.cpp \
            ../common/Syscall.cpp \
            ../common/TraceEvent.cpp \
            ../common/Unit.cpp \
            ../common/Uri.cpp \
            ../common/Util.cpp \
            ../common/Util-linux.cpp \
            ../common/Util-unix.cpp \
            ../common/VersionSettings.cpp \
            ../common/VersionStore.cpp \
            ../common/Watchdog-unix.cpp \
            ../kit/KitQueue.cpp \
            ../kit/LogUI.cpp \
            ../net/HttpHelper.cpp \
            ../net/HttpRequest.cpp \
            ../net/NetUtil.cpp \
            ../net/Socket.cpp \
            ../net/Socket-unix.cpp \
            ../wsd/AIChatSession.cpp \
            ../wsd/AIUtil.cpp \
            ../wsd/DeckSpec.cpp \
            ../wsd/Extensions.cpp \
            ../wsd/RequestDetails.cpp \
            ../wsd/SlideCache.cpp \
            ../wsd/TileCache.cpp \
            ../wsd/dumpWsdState.cpp \'

    # workaround for QtWebEngine crash when loading 'cell' cursor
    substituteInPlace browser/css/spreadsheet.css \
      --replace-warn "cursor: cell" "cursor: crosshair"
  '';

  nativeBuildInputs = [
    autoreconfHook
    perl
    nodejs
    pkg-config
    python3
    python3.pkgs.lxml
    python3.pkgs.polib
    rsync

    # from CollaboraOnline/nix-build-support
    (stdenv.mkDerivation {
      name = "qtlibexec";
      src = kdePackages.qtbase;
      buildPhase = ''
        mkdir -p $out
        ln -s ${kdePackages.qtbase}/libexec $out/bin
      '';
    })
    kdePackages.qttools
    kdePackages.wrapQtAppsHook
  ];

  buildInputs = [
    kdePackages.qtbase
    kdePackages.qtwebengine

    cairo
    cppunit
    libcap
    libpng
    pam
    pango
    pixman
    poco
    zstd
  ];

  # handle flags with spaces safely
  preConfigure = ''
    configureFlagsArray+=(
      "--with-vendor=Collabora Productivity Limited"
      "--with-app-name=Collabora Office"
    )
  '';

  configureFlags = [
    "--enable-qtapp"
    "--disable-server"
    "--disable-werror"
    "--enable-silent-rules"
    "--with-lo-path=${finalAttrs.passthru.libreoffice}/lib/collaboraoffice"
    "--with-lokit-path=${finalAttrs.passthru.libreoffice.src}/engine/include"
    "--disable-ssl"
    "--with-info-url=https://collaboraoffice.com/"
  ];

  preBuild = ''
    export npm_config_cache=$(mktemp -d)
  '';

  enableParallelBuilding = true;

  postInstall = ''
    cp --no-preserve=mode ${finalAttrs.passthru.libreoffice}/lib/collaboraoffice/LICENSE.html $out/LICENSE.html
    python3 scripts/insert-coda-license.py $out/LICENSE.html CODA-THIRDPARTYLICENSES.html
  '';

  passthru = {
    libreoffice = libreoffice-collabora.override {
      variant = "collabora-coda";
      withFonts = true;
      withJava = false;
    };

    updateScript = ./update.sh;
  };

  meta = {
    changelog = "https://www.collaboraonline.com/blog/";
    description = "Collaborative Office for desktop, based on LibreOffice technology";
    homepage = "https://www.collaboraonline.com/collabora-office/";
    license = lib.licenses.mpl20;
    mainProgram = "coda-qt";
    platforms = lib.platforms.linux;
    teams = [ lib.teams.ngi ];
  };
})
