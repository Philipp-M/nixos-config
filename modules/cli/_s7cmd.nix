{
  lib,
  stdenv,
  fetchFromGitHub,
  makeRustPlatform,
  rust-bin,
  aws-lc,
  libgit2,
  pkg-config,
  installShellFiles,
}:
let
  toolchain = rust-bin.stable."1.99.0".minimal;
  rustPlatform = makeRustPlatform {
    cargo = toolchain;
    rustc = toolchain;
  };
in
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "s7cmd";
  version = "1.9.0";

  src = fetchFromGitHub {
    owner = "nidor1998";
    repo = "s7cmd";
    tag = "v${finalAttrs.version}";
    hash = "sha256-qe5mvTIYlcHNYFX5vxhSyQntK8tOh7XVKuaSR6hORf4=";
  };
  cargoHash = "sha256-isVGzwwKNM3h5JoNkNlXG7PJ+WjmHor/wh0rJO2tO2s=";

  nativeBuildInputs = [ pkg-config installShellFiles ];
  buildInputs = [ aws-lc libgit2 ];

  # Keep linking the AWS SDK and the CLI test binaries within ordinary build resources.
  env = {
    CARGO_PROFILE_RELEASE_LTO = "false";
    CARGO_PROFILE_RELEASE_CODEGEN_UNITS = "16";
    CARGO_PROFILE_RELEASE_DEBUG = "0";
  };
  cargoTestFlags = [ "--bin" "s7cmd" "--test" "cli_*" "--test" "batch_run" ];
  # s7cmd's verbosity tests exercise its default filter, which RUST_LOG overrides.
  preCheck = "unset RUST_LOG";

  postInstall = lib.optionalString (stdenv.buildPlatform.canExecute stdenv.hostPlatform) ''
    installShellCompletion --cmd s7cmd \
      --bash <("$out/bin/s7cmd" --auto-complete-shell bash) \
      --fish <("$out/bin/s7cmd" --auto-complete-shell fish) \
      --zsh <("$out/bin/s7cmd" --auto-complete-shell zsh)
  '';

  meta = {
    description = "Command-line tool for transferring objects and managing Amazon S3 buckets";
    homepage = "https://github.com/nidor1998/s7cmd";
    license = lib.licenses.asl20;
    mainProgram = "s7cmd";
  };
})
