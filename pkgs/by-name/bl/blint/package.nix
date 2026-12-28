{
  lib,
  stdenv,
  python3Packages,
  fetchFromGitHub,
  writableTmpDirAsHomeHook,

  # tests
  runCommand,
  jq,
}:

python3Packages.buildPythonApplication (finalAttrs: {
  pname = "blint";
  version = "4.0.1";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "owasp-dep-scan";
    repo = "blint";
    tag = "v${finalAttrs.version}";
    hash = "sha256-bNPJjH3L0r4KXrKA4nVhykRe3arKCxPZVYtPvKVwR60=";
  };

  build-system = [
    python3Packages.poetry-core
  ];

  dependencies = with python3Packages; [
    apkinspector
    appdirs
    apsw
    ar
    custom-json-diff
    defusedxml
    email-validator
    lief
    multi-demangle
    oras
    orjson
    packageurl-python
    pydantic
    pyyaml
    rich
    symbolic
    wasm-tools
  ];

  pythonRelaxDeps = [
    "apsw"
  ];

  pythonImportsCheck = [
    "blint"
  ];

  nativeCheckInputs = with python3Packages; [
    pytestCheckHook
    pytest-cov-stub
    writableTmpDirAsHomeHook
  ];

  disabledTests = [
    # only runs on windows and fails, obviously
    "test_demangle"
  ]
  ++ lib.optionals stdenv.hostPlatform.isDarwin [
    # `/bin/ls` and `/usr/lib/libgmalloc.dylib` are not available when testing
    # inside the sandbox
    "test_macho_metadata_exposes_filetype"

    # System binaries (`/usr/bin/curl`, `/usr/bin/git`, `/usr/bin/dyld_info`),
    # macOS host drivers, and `codesign` are not available inside the sandbox
    "test_real_macho_disassembly_keys_are_not_double_rebased"
    "test_determinism_sdk_path_on_and_off_across_hash_seeds"
    "test_real_airplay_driver_is_a_platform_binary_system_plugin"
    "test_index_confirms_the_binds_dyld_reports_for_a_real_binary"

    # The test expects Apple's `strip`, whereas in Nixpkgs it's `llvm-strip`,
    # so the results differ and it fails
    "test_universal_binary_attributes_properties_per_slice"
  ];

  passthru.tests =
    runCommand "blint-test"
      {
        nativeBuildInputs = [
          finalAttrs.finalPackage
          writableTmpDirAsHomeHook
          jq
        ];
      }
      ''
        blint -i ${lib.getExe finalAttrs.finalPackage} -o blint
        jq . blint/*.json | tee $out
      '';

  meta = {
    description = "Binary Linter to check the security properties, and capabilities in executables";
    homepage = "https://github.com/owasp-dep-scan/blint";
    changelog = "https://github.com/owasp-dep-scan/blint/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.mit;
    platforms = lib.platforms.unix;
    maintainers = with lib.maintainers; [ ethancedwards8 ];
    teams = with lib.teams; [ ngi ];
    mainProgram = "blint";
  };
})
