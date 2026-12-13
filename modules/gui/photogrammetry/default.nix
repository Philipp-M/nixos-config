{
  flake.modules.nixos.photogrammetry = { pkgs, ... }: {
    nixpkgs.overlays = [
      (final: prev: {
        # Host C++ code includes nvcc's CRT headers via Eigen/CHOLMOD/cuBLAS.
        # strictDeps exposes nativeBuildInputs as tools, not host headers.
        colmap = prev.colmap.overrideAttrs (old:
          let
            # Reuse the selected toolkit; CPU-only builds have no nvcc input.
            cudaHeaders = builtins.filter
              (input: (input.pname or "") == "cuda_nvcc")
              old.nativeBuildInputs;
          in
          {
            buildInputs = old.buildInputs ++ cudaHeaders;
            # Eigen 3.4 wraps cholmod.h in extern "C", but CUDA-enabled CHOLMOD
            # includes C++ templates. Load it first using its own linkage guards.
            postPatch = (old.postPatch or "") + ''
              substituteInPlace src/colmap/optim/sparse_cholesky.h \
                --replace-fail '#include <Eigen/CholmodSupport>' \
                  $'#include <cholmod.h>\n#include <Eigen/CholmodSupport>'
            '';
            passthru = old.passthru // {
              depsAlsoForPycolmap = old.passthru.depsAlsoForPycolmap ++ cudaHeaders;
            };
          });
      })
    ];

    environment.systemPackages = with pkgs; [
      (callPackage ./_splat-transform.nix { })
      LAStools
      (pkgs.python3Packages.ifcopenshell.overrideAttrs (old: { cmakeFlags = old.cmakeFlags or [ ] ++ [ "-DGLTF_SUPPORT=ON" ]; }))
      cloudcompare
      qgis
      gdal
      colmapWithCuda
    ];
  };
}
