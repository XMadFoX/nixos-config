{
  config,
  pkgs,
  lib,
  inputs,
  ...
}:
let
  nvidiaEnabled = config.hardware.nvidia.enable;
  isx86 = pkgs.stdenv.hostPlatform.isx86_64;
  # Unavailable on aarch64-linux (unsupported platform or i686/x86 binary deps).
  x86Only = [
    "spotify"
    "lutris"
    "protonup-qt"
    "steam-run"
    "rocm-runtime"
    "lunarclient"
    "discord"
  ];
  # Filters by name so x86 keeps the exact same list (and derivations).
  forPlatform = builtins.filter (p: isx86 || !(builtins.elem (lib.getName p) x86Only));
in
{
  imports = [
    ./codename.nix
    (
      { lib, ... }:
      {
        options.hardware.nvidia.enable = lib.mkEnableOption "NVIDIA GPU-specific package set";
      }
    )
  ];

  nix = {
    # Flake-only: drops the channels entry from NIX_PATH and removes nix-channel.
    # <nixpkgs> still resolves via nixpkgs=flake:nixpkgs (the flake's locked input).
    channel.enable = false;
    settings = {
      auto-optimise-store = true;
      max-jobs = "auto";
      sandbox = true;
      extra-platforms = [ "aarch64-linux" ];
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      builders-use-substitutes = true;
      allowed-uris = [
        "github:"
        "git+https://github.com/"
        "git+ssh://github.com/"
        "https://github.com/"
        "https://user-images.githubusercontent.com/"
        "https://api.github.com/"
      ];
      substituters = [
        "http://rpi5-2.hs.local:8080/nixos?priority=100"
        "https://cache.nixos.org"
        "https://nix-community.cachix.org"
        "https://hyprland.cachix.org"
        "https://ai.cachix.org"
        "https://noctalia.cachix.org"
      ];
      trusted-substituters = [
        "https://hyprland.cachix.org"
        "https://noctalia.cachix.org"
      ];
      trusted-public-keys = [
        "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
        "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc="
        "ai.cachix.org-1:N9dzRK+alWwoKXQlnn0H6aUx0lU/mspIoz8hMvGvbbc="
        "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
        "nixos:GHyC7cZlnDApGlXe/KnG4oHSszdJ7Ew7ZXg9Gj/QyfA="
      ];
    };
    distributedBuilds = true;
  };

  # allow non FOSS pkgs
  nixpkgs.config.allowUnfree = true;
  nixpkgs.config.permittedInsecurePackages = [
    "beekeeper-studio-6.1.4"
    "electron-27.3.11" # for logseq
    "electron-39.8.10"
  ];

  boot = {
    # clean tmp directory on boot
    tmp.cleanOnBoot = true;
    # emulate arm only on x86
    binfmt.emulatedSystems = lib.optionals isx86 [ "aarch64-linux" ];

    plymouth = {
      enable = true;
    };
    # Enable "Silent boot"
    consoleLogLevel = 3;
    kernelParams = [
      "quiet"
      "rd.udev.log_level=3"
      "rd.systemd.show_status=auto"
    ];
  };

  # the kernel OOM is not good enough without swap,
  # and we dont recommend swap. This kills the most hoggy
  # processes when the system goes under a free space limit
  services.earlyoom = {
    enable = true;
    freeMemThreshold = 5; # <5% free
  };

  services.gnome.gnome-keyring.enable = true;

  # bounded journal size
  services.journald.settings.Journal.SystemMaxUse = "500M";

  services.flatpak.enable = true;

  programs.gamemode.enable = true;
  programs.bash = {
    interactiveShellInit = ''
      alias use='nix-shell -p'
      alias switch-config='nixos-rebuild switch'
      alias tad='tmux attach -d'
      alias gs='git status'

      # search recursively in cwd for file glob (insensitive)
      findia () { find -iname "*''${*}*"; }
      # like findia, but first argument is directory
      findian () { path="$1"; shift; find $path -iname "*''${*}*"; }
      # like findian, but searches whole filepath
      findiap () { path="$1"; shift; find $path -ipame "*''${*}*"; }

      if [[ $(${pkgs.procps}/bin/ps --no-header --pid=$PPID --format=comm) != "fish" && -z ''${BASH_EXECUTION_STRING} ]]
        then
          shopt -q login_shell && LOGIN_OPTION='--login' || LOGIN_OPTION=""
          exec ${pkgs.fish}/bin/fish $LOGIN_OPTION
        fi
    '';
  };

  programs.starship = {
    enable = true;
    presets = [ "catppuccin-powerline" ];
  };

  fonts.packages = with pkgs; [
    dejavu_fonts
    open-sans
    roboto-serif
    roboto-mono
    nerd-fonts.mononoki
    ipafont
    libertinus
    andika
    helvetica-neue-lt-std
    liberation-sans-narrow
    andika
    sarabun-font
    oxygenfonts
    open-sans
    work-sans
    fira
    fira-mono
    fira-code
    rictydiminished-with-firacode
    fira-go
    nerd-fonts.caskaydia-cove
    nerd-fonts.fira-code
    font-awesome
    catppuccin
    catppuccin-gtk
    catppuccin-qt5ct
    catppuccin-fcitx5
    catppuccin-kvantum
    catppuccin-cursors
    magnetic-catppuccin-gtk
  ];
  fonts.fontconfig = {
    enable = true;
    defaultFonts = {
      monospace = [
        "Source Code Pro"
        "DejaVu Sans Mono"
      ]; # TODO might not work
      sansSerif = [ "Liberation Sans" ];
      serif = [ "Liberation Serif" ];
    };
  };

  environment.sessionVariables = {
    EDITOR = "${pkgs.vim}/bin/vim";
    WLR_RENDERER_ALLOW_SOFTWARE = 1;
    NIXOS_OZONE_WL = 1;
  };

  environment.systemPackages = forPlatform (
    with pkgs;
    let
      waylandPkgs = [
        waybar # Highly customizable Wayland bar
        swaynotificationcenter # Notification daemon for Wayland
        libnotify # Send desktop notifications
        awww # Wallpaper daemon for Wayland
        swaybg # Background setter for Wayland
        wofi # Launcher for Wayland
        wofi-emoji
        fuzzel # like rofi & dmenu, but fuzzy :3
        wlr-randr # Display configuration tool for Wayland
        wlogout # Logout menu for Wayland
        wl-clipboard
        gammastep # Screen color temperature adjuster
        ksnip # Screenshot and annotation tool
        grimblast # Screenshot tool for Wayland
        sway-contrib.grimshot # Screenshot tool
        wtype
        evtest
        dotool
        grimblast
        hyprlock
        hyprpicker
        hyprsunset
        hyprlax # wallpapers with paralax
        xwayland-satellite # for xwayland conpatibility
        xdg-desktop-portal-gnome
      ];

      desktopPkgs = [
        nautilus # GNOME file manager
        feh # CLI Image viewer and wallpaper setter
        logseq # Personal knowledge management and note-taking
        kdePackages.kdeconnect-kde # Connect Android devices to desktop
        kdePackages.merkuro # Personal finance management app
        kdePackages.okular # PDF and document viewer
        kdePackages.polkit-kde-agent-1 # Authentication agent
        kdePackages.kate # Simple text editor
        kdePackages.filelight # Disk usage visualization tool
        kdePackages.kirigami.unwrapped # compatibility
        obs-studio # Screen recording and streaming software
        corectrl # Hardware control and monitoring
        spotify
        krita # Digital painting and image editing
        inkscape # Vector graphics editor
        gparted
        beekeeper-studio
        anki # cards
        crow-translate
        super-productivity
      ]
      # services.hardware.openrgb installs its own configured package (e.g. openrgb-with-all-plugins).
      ++ lib.optional (!config.services.hardware.openrgb.enable) openrgb;

      mediaPkgs = [
        spotify # Music streaming service
        spotify-player # CLI Spotify client
        (ncspot.override {
          # withCover = true;
        })
        spotube # Open-source Spotify client
        vlc
        cava
        (mpv.override {
          scripts = [
            mpvScripts.mpris
            mpvScripts.modernz
          ];
        })
        pwvucontrol
      ];

      browserPkgs = [
        firefox # Open-source web browser
        brave # Privacy-focused Chromium-based browser
        vivaldi
        inputs.zen-browser.packages."${system}".default
        inputs.helium.packages.${pkgs.stdenv.hostPlatform.system}.default
        ungoogled-chromium
      ];

      shellPkgs = [
        starship # Customizable shell prompt
        ripgrep # Fast text search tool
        pay-respects # Corrects previous console command. Modern "thefuck" alternative written in rust
        zoxide # Smarter cd command
        fortune # Displays random quotes
        fzf # Fuzzy finder
        bat # Modern cat with syntax highlighting
        eza # Modern ls replacement
        killall # Kills processes by name
        playerctl # Media player control
        brightnessctl # Screen brightness control
        lazygit # Terminal UI for git
        yt-dlp # YouTube video downloader
        ffmpeg-full # Complete multimedia framework
        timewarrior # Time tracking tool
        duf # Colorful Disk usage analyzer
        lm_sensors
        zoxide
        kubectl
        kubectx
        kubetui
        kubespy
        kubeconform
        iotop
        pi
        zed-editor-fhs
        tokei # line count
        delta # git diff cli
        gitui # in rust
        psmisc # fuser
        cloudflared
        hunspellDicts.en_US
        hunspell
        android-tools # adb
        glow # nice markdown rendering in shell
        tuicr # tui for code reviews with vim keybindings
        gh-dash # tui for github
      ];
      virtPkgs = [
        dive # docker image analysis
        podman-tui
        podman-compose
        fuse-overlayfs
        gnupg
        docker
        docker-credential-helpers
        pass
      ]
      ++ lib.optionals nvidiaEnabled [ nvidia-container-toolkit ];
      vpnPkgs = [
        cloudflare-warp # Cloudflare's VPN service
        proton-vpn # ProtonVPN desktop client
        haguichi
      ];
      gamePkgs = [
        lutris # Linux game platform
        # bottles # Open-source game launcher
        protonup-qt # Proton compatibility tool updater
        winetricks # Windows software installation helper
        # wineWowPackages.stable # Windows compatibility layer
        # wineWowPackages.waylandFull # Wayland-compatible Wine
        wine64Packages.waylandFull
        hydralauncher
        steam-run
        gamescope
        mangohud
        vulkan-tools
        lsfg-vk
        lsfg-vk-ui
        glfw3-minecraft
      ];
      termPkgs = [
        kitty # Fast, feature-rich terminal
        wezterm # GPU-accelerated terminal
        alacritty # GPU-accelerated terminal
        wezterm
        ghostty
      ];
      gpuMonitorPkgs =
        if nvidiaEnabled then
          [
            btop-cuda
            nvtopPackages.nvidia
          ]
        else
          [
            btop
          ];

      basePkgs = [
        nano # beginner friendly editor
        nh
        nvd
        nix-output-monitor
        attic-client # nix cache
        smartmontools # check disk state
        stow # dotfile management
        wirelesstools # iwlist (wifi scan)
        gitFull # git with send-email
        git-town
        worktrunk # worktree tools
        glab
        qbittorrent
        curl # transfer data to/from a URL
        binutils # debugging binary files
        dos2unix # text file conversion
        file # file information
        pandoc # converter
        htop # top replacement
        ncdu # disk size checker
        nmap # stats about clients in the network
        netcat-openbsd # swiss army knife of networking
        man-pages # system manpages (not included by default)
        mkpasswd # UNIX password creator
        lr # list recursively, ls & find replacement
        ripgrep # file content searcher, > ag > ack > grep
        rsync # file syncing tool
        strace # tracing syscalls
        tmux # detachable terminal multiplexer
        zellij
        traceroute # trace ip routes
        wget # the other URL file fetcher
        vim # slight improvement over vi
        neovim # slight improvement over vim
        helix # vi but recoded in rust
        xe # xargs with a modern interface
        nil # Nix language server
        rust-analyzer # Rust language server
        gh # github cli
        inotify-tools # file system event monitoring
        nixfmt
        syncthing # Continuous file synchronization
        pciutils # various utils for pci stuff; common for distros
        home-manager
        mesa-demos
        rocmPackages.rocm-runtime
        appimage-run
      ];
      # Distro specific rice
      zuzeRicePkgs = [
        hyfetch # superior queer fetch script
        onefetch # neofetch for git stats
        uwufetch
        fastfetch
        zsh-you-should-use
        any-nix-shell
        zsh-vi-mode
        oh-my-zsh
        oh-my-fish
      ];
      # Programming languages
      progPkgs = [
        rtk # common programs proxy to reduce noisy output and make it more compact
        python3 # Python 3
        lua5_4_compat # Lua 5.4
        lua54Packages.luarocks-nix # Lua package manager
        gcc
        redis # for cli only, i swear
        fuse-overlayfs
        # common fallbacks
        bun
        pnpm
        nodejs_24
      ];
      # minimal set of gui applications
      guiPkgs = [
        system-config-printer # CUPS gui (gtklp was removed: GTK2)
        dmenu # minimal launcher
        crosspipe # PipeWire patchbay
        easyeffects # pipewire sound tuner
        htop # system monitor
        lact # AMD GPU monitoring tool
        vscode # graphical text editor
        code-cursor
        libreoffice-fresh # fresh and spicy office tools
      ];
      # FOSS based chat apps
      minecraft = [
        prismlauncher
        lunar-client
        zulu # 21
        zulu21
        # gtk2 is marked broken; JDK 8 is the only zulu that pulls it in (GTK L&F).
        (zulu8.override { gtkSupport = false; })
        zulu17
        jre17_minimal
        # graalvmPackages.graalvm-oracle_17
        temurin-jre-bin-17
        temurin-jre-bin-21
      ];
      llmAgentsPkgs = [
        llm-agents.beads
        llm-agents.beads-viewer
        llm-agents.beads-rust
        llm-agents.mardi-gras
        llm-agents.herdr-core
        llm-agents.herdr-app
        llm-agents.herdr
        llm-agents.agent-deck
        llm-agents.agentsview # usage
        llm-agents.ccusage # usage
        llm-agents.claude-code
        llm-agents.opencode
        llm-agents.antigravity-cli
      ];
      # Chat apps with proprietary components
      chatPkgs = [
        telegram-desktop # most popular instant-messenger in the IT world
        _64gram
        discord # IRC-like proprietary chat service
        goofcord
        legcord
        # dorion webkit build is broken for now
        element-desktop
        telegram-desktop
      ];
    in
    waylandPkgs
    ++ shellPkgs
    ++ browserPkgs
    ++ termPkgs
    ++ gamePkgs
    ++ desktopPkgs
    ++ virtPkgs
    ++ vpnPkgs
    ++ basePkgs
    ++ gpuMonitorPkgs
    ++ guiPkgs
    ++ mediaPkgs
    ++ chatPkgs
    ++ progPkgs
    ++ zuzeRicePkgs
    ++ llmAgentsPkgs
    ++ minecraft
  );

  programs = {
    fish.enable = true;
    zsh.enable = true;
    direnv.enable = true;
    mtr.enable = true;
    gnupg.agent = {
      enable = true;
      enableSSHSupport = true;
    };
    steam = {
      enable = isx86;
      remotePlay.openFirewall = true; # Open ports in the firewall for Steam Remote Play
      dedicatedServer.openFirewall = true; # Open ports in the firewall for Source Dedicated Server
      localNetworkGameTransfers.openFirewall = true; # Open ports in the firewall for Steam Local Network Game Transfers
    };
    gamescope = {
      enable = true;
      capSysNice = true;
    };
    ydotool = {
      enable = true;
      group = "input";
    };
  };

  zramSwap.enable = true;
  # zramSwap.devices = [
  #   { size = 2 * 1024 * 1024; priority = 100; }
  # ];

  # neovim.override = { withNodeJs = true; };

  networking = {
    networkmanager = {
      # easiest to use; most distros use this
      enable = true;
    };

    # Routers are supposed to handle firewall on local networks
    firewall.enable = false;
  };

  documentation.man.enable = true;

  services = {
    # printing setup
    avahi = {
      enable = true;
      nssmdns4 = true;
      openFirewall = true;
    };
    printing = {
      enable = true;
      # Brother drivers come from pkgsi686Linux, which throws on evaluation off x86.
      drivers =
        with pkgs;
        [ gutenprint ]
        ++ lib.optionals isx86 [ gutenprintBin ]
        ++ [
          hplip
          postscript-lexmark
          splix
          brlaser
        ]
        ++ lib.optionals isx86 [
          brgenml1lpr
          brgenml1cupswrapper
        ]
        ++ [ cnijfilter2 ];
    };
    # default touchpad support
    libinput.enable = true;

    # Used by shells/desktop components for power/battery status.
    upower.enable = true;
    power-profiles-daemon.enable = lib.mkDefault true;

    openssh = {
      enable = true;
      settings = {
        PasswordAuthentication = false;
        KbdInteractiveAuthentication = false;
      };
    };
  };

  virtualisation.containers.enable = true;
  virtualisation = {
    podman = {
      enable = true;

      # Create a `docker` alias for podman, to use it as a drop-in replacement
      dockerCompat = false;

      # Required for containers under podman-compose to be able to talk to each other.
      defaultNetwork.settings.dns_enabled = true;
    };
    docker = {
      enable = true;
      rootless = {
        enable = true;
        setSocketVariable = true;
      };
      daemon.settings = {
        data-root = "$HOME/.docker-data";
      };
    };
  };

  # use pipewire instead of pulse
  #sound.enable = true;
  security = {
    rtkit.enable = true;
    polkit.enable = true;
  };
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    jack.enable = true;

    socketActivation = true;
    # systemWide = true;

    wireplumber.enable = true;
    wireplumber.extraConfig = {
      "monitor.bluez.properties" = {
        "bluez5.enable-sbc-xq" = true;
        "bluez5.enable-msbc" = true;
        "bluez5.enable-hw-volume" = true;
        "bluez5.roles" = [
          "hsp_hs"
          "hsp_ag"
          "hfp_hf"
          "hfp_ag"
        ];
        "bluez5.autoswitch-profile" = false;
      };
    };
  };
  services.pulseaudio.enable = false;

  hardware.uinput.enable = true;
  hardware.bluetooth.enable = true;
  hardware.bluetooth.powerOnBoot = true;
  hardware.bluetooth.settings = {
    General = {
      Enable = "Source,Sink,Media,Socket";
      Experimental = true;
    };
  };

  services.blueman.enable = true;

  services.tailscale.enable = true;
  services.netbird.enable = true;

  # Hosts opt in with services.syncthing.enable; folders are managed in the GUI.
  services.syncthing = {
    user = "madfox";
    overrideFolders = false;
    # Plaintext, created by hand (never in the repo); syncthing-init fails its last step until it exists.
    guiPasswordFile = "/var/lib/syncthing/gui-password";
    settings = {
      gui.user = "madfox";
      options = {
        # Device IDs below are public; global discovery would map them to IPs.
        globalAnnounceEnabled = false;
        relaysEnabled = false;
        urAccepted = -1;
        crashReportingEnabled = false;
      };
      # overrideDevices (default) deletes devices added in the GUI on NixOS hosts.
      devices = {
        gvino = {
          id = "X77AUTQ-CGXBKFN-ZWRRWV7-3XVGIET-WDBSOD4-PI5SEV6-GRSEVMQ-B7VL5AO";
          addresses = [
            "tcp://gvino.hs.local:22000"
            "dynamic"
          ];
        };
        tsiteli = {
          id = "6HNWUX2-KG4WFSY-CQSUC4K-TZAS56S-ERTLFQF-MIXZ4MY-E3O5AG6-3USGYQ3";
          addresses = [
            "tcp://tsiteli.hs.local:22000"
            "dynamic"
          ];
        };
        saperavi = {
          id = "Q7SGN7S-45J7GCA-QYIOBS5-HABO4OT-O6WG4B7-YA7U4DW-LOTQWFR-RX3A4AK";
          addresses = [
            "tcp://saperavi.hs.local:22000"
            "dynamic"
          ];
        };
        rkatsiteli = {
          id = "GRVC2SK-I5DDB5A-JJZFDJT-XNK3L36-UJ4AMMA-WPW4OIR-OI2PN7T-TG7BRA3";
          addresses = [
            "tcp://rkatsiteli.hs.local:22000"
            "dynamic"
          ];
        };
        # No matching tailnet name; it dials the others.
        rp12.id = "OIL6HGH-W5G6VJY-VX7H5HJ-J6O27VB-P2WCNEM-KW4Y5SZ-JB6AYVT-PZOLAQT";
      };
    };
  };
  # The module only creates dataDir for its own `syncthing` user.
  systemd.tmpfiles.rules = lib.mkIf config.services.syncthing.enable [
    "d /var/lib/syncthing 0700 madfox users -"
  ];
}
