case "${1:-status}" in
  run)
    case "${2:-}" in
      headphones)
        plugin=para-equalizer-x32-lr
        client=zen_headphone_eq
        ;;
      speaker-eq)
        plugin=para-equalizer-x32-lr
        client=zen_speaker_eq
        ;;
      speakers)
        plugin=crossover-stereo
        client=zen_crossover
        ;;
      *) exit 2 ;;
    esac
    preset_link="${XDG_RUNTIME_DIR:?}/zen-audio/$2/preset.cfg"
    preset="$ZEN_AUDIO_PROFILES/$2.cfg"
    if [[ -r "$preset_link" ]]; then
      preset="$preset_link"
    fi
    # Work around LSP 1.2.35's headless backend selection and missing linkage.
    if [[ "$*" == *--headless* ]]; then
      export XDG_CONFIG_HOME="${XDG_RUNTIME_DIR:?}/zen-audio/$2"
      mkdir -p "$XDG_CONFIG_HOME/lsp-plugins"
      printf 'audio_backend = "pipewire"\n' > "$XDG_CONFIG_HOME/lsp-plugins/lsp-plugins.cfg"
    fi
    export LD_PRELOAD="$PIPEWIRE_LIB${LD_PRELOAD:+:$LD_PRELOAD}"
    export PIPEWIRE_CONFIG_NAME="$LSP_CLIENT_CONFIG"
    shift 2
    exec "$LSP_BIN/lsp-plugins-$plugin" --backend pipewire --name "$client" --config "$preset" "$@"
    ;;
  tune)
    case "${2:-}" in headphones|speaker-eq|speakers) ;; *) echo 'Usage: zen-audio tune headphones|speaker-eq|speakers' >&2; exit 2 ;; esac
    preset="$(git rev-parse --show-toplevel)/modules/hosts/zen/audio/profiles/$2.cfg"
    test -w "$preset"
    state_dir="${XDG_RUNTIME_DIR:?}/zen-audio/$2"
    mkdir -p "$state_dir"
    exec 9>"$state_dir/tune.lock"
    flock -n 9 || { echo 'Already open.' >&2; exit 1; }
    echo "Tune live, then Export to: $preset"
    ln -sfn -- "$preset" "$state_dir/preset.cfg"
    unit="zen-audio-$2.service"
    systemctl --user stop "$unit"
    trap 'systemctl --user start "$unit"' EXIT
    "$0" run "$2"
    ;;
  tweeters)
    key=zen.audio.tweeters
    case "${2:-status}" in
      on) pw-metadata -n default 0 "$key" true Spa:String:JSON ;;
      off) pw-metadata -n default 0 "$key" false Spa:String:JSON ;;
      status)
        metadata="$(pw-metadata -n default 0 "$key")"
        if [[ "$metadata" == *"value:'true'"* ]]; then echo on; else echo off; fi
        ;;
      *) exit 2 ;;
    esac
    ;;
  status) systemctl --user --no-pager status zen-audio-headphones zen-audio-speaker-eq zen-audio-speakers ;;
  *) echo 'Usage: zen-audio tune headphones|speaker-eq|speakers / tweeters on|off / status' >&2; exit 2 ;;
esac
