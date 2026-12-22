{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
  python3,
  python3Packages,
  cacert,
}: let
  wiki-scripts = python3Packages.buildPythonPackage rec {
    pname = "wiki-scripts";
    version = "1.5.1";
    pyproject = true;

    src = fetchFromGitHub {
      owner = "lahwaacz";
      repo = "wiki-scripts";
      rev = version;
      hash = "sha256-AJUZEKBMsLqG/mYsT8W/YEXfBKCUhaeazXaxBxzLKPQ=";
    };

    build-system = with python3Packages; [setuptools];

    dependencies = with python3Packages; [
      httpx
      httpx-retries
      truststore
      jinja2
      mwparserfromhell
    ];

    doCheck = false;
  };

  pythonEnv = python3.withPackages (ps: [
    ps.cssselect
    ps.lxml
    wiki-scripts
  ]);
in
  stdenvNoCC.mkDerivation {
    pname = "arch-wiki-docs";
    version = "2026-12-20";

    src = fetchFromGitHub {
      owner = "lahwaacz";
      repo = "arch-wiki-docs";
      rev = "0.3";
      hash = "sha256-JsbO4OCnYFOkE70wtYCAoFjhrqflbJ5deU0O7DtpqIQ=";
    };

    nativeBuildInputs = [
      pythonEnv
      cacert
    ];

    # Ensure TLS works inside the sandbox
    SSL_CERT_FILE = "${cacert}/etc/ssl/certs/ca-bundle.crt";
    NIX_SSL_CERT_FILE = "${cacert}/etc/ssl/certs/ca-bundle.crt";

    # Fixed-output derivation: network is allowed; hash the result tree
    outputHashAlgo = "sha256";
    outputHashMode = "recursive";
    outputHash = "sha256-YNrGlsL9HnMX90YPsqPUQuHd+HN+4LVR47dAWwPFdSo=";

    dontConfigure = true;

    buildPhase = ''
      runHook preBuild

      export HOME=$TMPDIR
      export SSL_CERT_FILE=${cacert}/etc/ssl/certs/ca-bundle.crt
      export NIX_SSL_CERT_FILE=$SSL_CERT_FILE
      # truststore / some httpx builds also look at this:
      export REQUESTS_CA_BUNDLE=$SSL_CERT_FILE
      export CURL_CA_BUNDLE=$SSL_CERT_FILE

      mkdir -p "$TMPDIR/wiki"

      LANG=en_US.UTF-8 python3 arch-wiki-docs.py \
        --api-url https://wiki.archlinux.org/api.php \
        --index-url https://wiki.archlinux.org/index.php \
        --output-directory "$TMPDIR/wiki" \
        --langs en \
        --clean \
        --safe-filenames

      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall
      mkdir -p $out/share/doc/arch-wiki/html
      cp -a "$TMPDIR/wiki"/. $out/share/doc/arch-wiki/html/
      runHook postInstall
    '';

    meta = {
      description = "Pages from Arch Wiki optimized for offline browsing";
      homepage = "https://github.com/lahwaacz/arch-wiki-docs";
      license = lib.licenses.fdl13Plus;
      platforms = lib.platforms.all;
    };
  }
