{ pkgs, src, qml, qtQmlPath }:

pkgs.stdenv.mkDerivation {
  pname = "ryoku-ryostore";
  version = "unstable";

  src = src + "/ryoku/apps/ryostore/backend";

  nativeBuildInputs = [
    pkgs.go
    pkgs.makeWrapper
  ];

  buildPhase = ''
    runHook preBuild

    export HOME="$TMPDIR"
    export GOCACHE="$TMPDIR/go-cache"
    export GOTOOLCHAIN=local

    go build \
      -trimpath \
      -o ryostore \
      .

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p "$out/bin" "$out/libexec"

    install -Dm755 \
      ryostore \
      "$out/libexec/ryostore"

    # ryostore starts `qs -c ryostore` for its own window. On NixOS the
    # plain `qs` on PATH has no Ryoku QML modules, so give the child the
    # same import environment as ryoku-qs.
    makeWrapper \
      "$out/libexec/ryostore" \
      "$out/bin/ryostore" \
      --prefix QML_IMPORT_PATH : "${qml}/lib/qt-6/qml:${qtQmlPath}" \
      --prefix QML2_IMPORT_PATH : "${qml}/lib/qt-6/qml:${qtQmlPath}" \
      --prefix QT_PLUGIN_PATH : "${pkgs.qt6.qtimageformats}/lib/qt-6/plugins:${pkgs.qt6.qtbase}/lib/qt-6/plugins"

    install -Dm644 \
      ${./assets/shima-preview.webp} \
      "$out/share/ryostore/shima-preview.webp"

    wrapProgram "$out/bin/ryostore" \
      --set RYOKU_SHIMA_PREVIEW "$out/share/ryostore/shima-preview.webp" \
      --set RYOKU_SHIMA_FLAKE "${import ./shima-install-source.nix { inherit pkgs src; }}" \
      --prefix PATH : "${pkgs.lib.makeBinPath [ pkgs.nixVersions.latest ]}"

    runHook postInstall
  '';

  meta = {
    description = "RyoStore catalogue and installation backend";
    homepage = "https://github.com/Ryoku-dev/ryoku-arch";
    license = pkgs.lib.licenses.gpl3Plus;
    platforms = [ "x86_64-linux" "aarch64-linux" ];
  };
}
