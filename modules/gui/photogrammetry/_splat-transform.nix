{ buildNpmPackage, fetchFromGitHub, lib, npm-lockfile-fix, nodejs_22 }:
buildNpmPackage {
  pname = "splat-transform";
  version = "3.10.3";
  src = fetchFromGitHub {
    owner = "playcanvas";
    repo = "splat-transform";
    rev = "4f90012be983078010d631fa0572baa99d5c1965";
    hash = "sha256-qfn28LsJW9hLCxNS5A3h6wNZHZ/VkqrvpzHjlxaDi0w=";

    postFetch = ''
      ${lib.getExe npm-lockfile-fix} -r $out/package-lock.json
    '';
  };
  nodejs = nodejs_22;
  npmDepsFetcherVersion = 2;
  npmDepsHash = "sha256-RyPZ/KOpB7lxeCqMvAt+bhzBFn3p8hvBlQg6vZ+NdlA=";
}
