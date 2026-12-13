{
  flake.modules.nixos.graphics = { pkgs, ... }: {
    nixpkgs.overlays = [
      (final: prev: { gimp = prev.gimp.overrideAttrs (oldAttrs: { buildInputs = oldAttrs.buildInputs ++ [ final.darktable ]; }); })
    ];

    environment.systemPackages = with pkgs; [
      krita
      gimp
      darktable
      inkscape
      freecad
      exiftool
      exiv2
      realesrgan-ncnn-vulkan
      pitivi
      rembg
      imagemagick
      guetzli
    ];
  };

  homeModules.blender = { pkgs, lib, config, options, osConfig ? { }, ... }:
  let
    ps = pkgs.blender.pythonPackages;
    persistentHomes = lib.filterAttrs
      (_: storage: builtins.hasAttr config.home.username storage.users)
      (osConfig.environment.persistence or { });

    photogrammetry = pkgs.fetchFromGitHub {
      owner = "SBCV";
      repo = "Blender-Addon-Photogrammetry-Importer";
      tag = "v2026.02.16";
      hash = "sha256-CTtqtvDgnajACSTochLc/50DEWqsm8yxevZOl+sbtck=";
    };

    # Keep the importer's newer dependencies local to Blender's Python.
    setuptools = ps.buildPythonPackage rec {
      pname = "setuptools";
      version = "84.2.1";
      format = "wheel";
      src = pkgs.fetchPypi {
        inherit pname version format;
        python = "py3";
        hash = "sha256-yhQLRdUyWpR4+IDjUUhPYv7xXzNkYuRJygwDyHPVicI=";
      };
    };

    pypi = pname: version: hash: pkgs.fetchPypi { inherit pname version hash; };

    pillow = ps.pillow.overridePythonAttrs (old: rec {
      version = "13.0.0";
      src = pypi old.pname version "sha256-zc0bolgXj3NW10FwyagbpOq2pdVXSLxAKloqb+a+NRA=";
    });

    lazrs = ps.lazrs.overridePythonAttrs (old: rec {
      version = "0.9.0";
      src = pypi old.pname version "sha256-al3+uiTaVURYBxL2h88lOfeXCSuqZh9L8Feh/6PIh0Y=";
      cargoDeps = pkgs.rustPlatform.fetchCargoVendor {
        inherit src;
        hash = "sha256-cv3MzDsejgJGLVI3MQIVMFERNa1JQbLKGotPhFXi4do=";
      };
    });

    pyntcloud = ps.buildPythonPackage rec {
      pname = "pyntcloud";
      version = "0.3.1";
      pyproject = true;
      src = pypi pname version "sha256-YotFln4cl6lH3wY3JnGXprOKNssEFz+YN/BbwxgDSLg=";
      # Pandas 3 rejects writing floats back into the uint16 LAS/LAZ columns.
      postPatch = ''
        substituteInPlace pyntcloud/io/las.py \
          --replace-fail 'column_names] /= 256' 'column_names] //= 256'
      '';
      build-system = [ ps.setuptools ];
      dependencies = [ ps.numpy ps.scipy ps.pandas ];
      pythonImportsCheck = [ "pyntcloud" ];
    };

    withPython = pkgs.blender.withPackages (ps: [
      setuptools pillow lazrs (ps.laspy.override { inherit lazrs; }) pyntcloud
    ]);

    blender = withPython.overrideAttrs (old: {
      postFixup = (old.postFixup or "") + ''
        scripts="$out/lib/blender/scripts"
        mkdir -p "$scripts/addons" "$scripts/startup"
        cp -R ${photogrammetry}/photogrammetry_importer "$scripts/addons/"

        # The preferences panel uses pkg_resources, removed in setuptools 82.
        substituteInPlace "$scripts/addons/photogrammetry_importer/preferences/dependency.py" \
          --replace-fail 'import pkg_resources' 'from importlib import metadata' \
          --replace-fail 'pkg_resources.get_distribution(' 'metadata.distribution(' \
          --replace-fail 'dist_info_distribution.location,' 'dist_info_distribution.locate_file(""),' \
          --replace-fail 'dist_info_distribution.project_name,' 'self.import_name,'

        cat > "$scripts/startup/blender_defaults.py" <<'PY'
        from pathlib import Path
        import bpy

        def register():
            prefs = bpy.context.preferences
            if not bpy.app.factory_startup:
                prefs.inputs.view_rotate_method = "TURNTABLE"
                prefs.inputs.use_mouse_depth_navigate = True
                prefs.inputs.use_zoom_to_mouse = True

            # Enable packaged add-ons before Blender registers them.
            directory = Path(__file__).parent.parent / "addons"
            for name, _ in bpy.path.module_names(directory):
                if name not in prefs.addons:
                    prefs.addons.new().module = name

        def unregister():
            pass
        PY

        wrapProgram "$out/bin/blender" --prefix BLENDER_SYSTEM_SCRIPTS : "$scripts"
      '';
    });
  in
  {
    home = {
      packages = [ blender ];
    } // lib.optionalAttrs (options.home ? persistence) {
      persistence = lib.mapAttrs (_: storage: {
        inherit (storage) hideMounts;
        directories = [ ".config/blender" ];
      }) persistentHomes;
    };
  };
}
