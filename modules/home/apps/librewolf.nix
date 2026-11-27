_: {
  flake.modules.homeManager.librewolf = {pkgs, ...}: {
    programs.librewolf = {
      enable = true;
      package = pkgs.librewolf;

      policies = {
        EncryptedMediaExtensions = {
          Enabled = true;
          Locked = true;
        };

        DNSOverHTTPS = {
          Enabled = false;
          Locked = true;
        };

        SearchEngines = {
          Default = "DuckDuckGo";
          PreventInstalls = false;
          Add = [
            {
              Name = "DuckDuckGo";
              URLTemplate = "https://duckduckgo.com/?q={searchTerms}";
              Method = "GET";
              IconURL = "https://duckduckgo.com/favicon.ico";
              Alias = "@ddg";
            }
          ];
        };

        ExtensionSettings = {
          "{446900e4-71c2-419f-a6a7-df9c091e268b}" = {
            install_url = "https://addons.mozilla.org/firefox/downloads/latest/bitwarden-password-manager/latest.xpi";
            installation_mode = "normal_installed";
          };
          "addon@darkreader.org" = {
            install_url = "https://addons.mozilla.org/firefox/downloads/latest/darkreader/latest.xpi";
            installation_mode = "normal_installed";
          };
          "sponsorBlocker@ajay.app" = {
            install_url = "https://addons.mozilla.org/firefox/downloads/latest/sponsorblock/latest.xpi";
            installation_mode = "normal_installed";
          };
          "{22b0eca1-8c02-4c0d-a5d7-6604ddd9836e}" = {
            install_url = "https://addons.mozilla.org/firefox/downloads/latest/nicothin-space/latest.xpi";
            installation_mode = "normal_installed";
          };
          "CanvasBlocker@kkapsner.de" = {
            install_url = "https://addons.mozilla.org/firefox/downloads/latest/canvasblocker/latest.xpi";
            installation_mode = "normal_installed";
          };
        };
      };

      profiles.default = {
        userChrome = ''
          #sidebar-button {
            display: flex !important;
            visibility: visible !important;
          }

          .titlebar-buttonbox-container {
            display: none !important;
          }

          #sidebar-main {
            --sidebar-collapsed-width: 44px;
            --sidebar-expanded-width: 250px;
            width: var(--sidebar-collapsed-width) !important;
            min-width: var(--sidebar-collapsed-width) !important;
            transition: width 0.18s cubic-bezier(0.2, 0, 0, 1) !important;
            z-index: 100 !important;
          }

          #sidebar-main:hover {
            width: var(--sidebar-expanded-width) !important;
            min-width: var(--sidebar-expanded-width) !important;
            box-shadow: 0 0 16px rgba(0, 0, 0, 0.6) !important;
          }

          #sidebar-main toolbar .sidebar-expand-button,
          .sidebar-panel-header .sidebar-close-button {
            display: flex !important;
            visibility: visible !important;
            opacity: 1 !important;
          }

          menupopup {
            appearance: none !important;
            background: transparent !important;
            border: none !important;
          }

          menupopup::part(content),
          .menupopup-arrowscrollbox {
            background-color: #101010 !important;
            color: rgba(255, 255, 255, 0.85) !important;
            border: 1px solid #303030 !important;
            border-radius: 10px !important;
            padding: 6px !important;
          }

          menupopup > menuitem,
          menupopup > menu {
            appearance: none !important;
            border-radius: 6px !important;
            padding: 6px 10px !important;
            color: rgba(255, 255, 255, 0.85) !important;
          }

          menupopup > :is(menuitem, menu)[_moz-menuactive="true"]:not([disabled="true"]) {
            background-color: #303030 !important;
            color: #ffffff !important;
          }

          menupopup > menuseparator {
            appearance: none !important;
            background: transparent !important;
            padding: 0 !important;
            min-height: 0 !important;
            height: 1px !important;
            border: none !important;
            border-top: 1px solid #2a2a2e !important;
            margin: 5px 8px !important;
          }

          menupopup > menuseparator::before {
            display: none !important;
          }
        '';
      };

      settings = {
        "browser.uiCustomization.state" = builtins.toJSON {
          placements = {
            widget-overflow-fixed-list = [];
            unified-extensions-area = [];
            nav-bar = [
              "sidebar-button"
              "back-button"
              "forward-button"
              "stop-reload-button"
              "urlbar-container"
              "downloads-button"
              "unified-extensions-button"
            ];
            toolbar-menubar = ["menubar-items"];
            TabsToolbar = ["tabbrowser-tabs" "new-tab-button" "alltabs-button"];
            PersonalToolbar = ["personal-bookmarks"];
          };
          seen = ["sidebar-button"];
          currentVersion = 20;
          newElementCount = 0;
        };

        "sidebar.revamp" = true;
        "sidebar.verticalTabs" = true;
        "sidebar.visibility" = "expand-on-hover";

        "privacy.clearOnShutdown.history" = false;
        "privacy.clearOnShutdown.cookies" = false;
        "privacy.clearOnShutdown_v2.cookiesAndStorage" = false;
        "privacy.clearOnShutdown_v2.historyFormDataAndDownloads" = false;
        "privacy.sanitize.sanitizeOnShutdown" = false;

        "privacy.resistFingerprinting" = true;
        "privacy.resistFingerprinting.letterboxing" = false;
        "privacy.resistFingerprinting.autoDeclineNoUserInputCanvasPrompts" = true;
        "webgl.disabled" = false;
        "media.eme.enabled" = true;
        "media.gmp-widevinecdm.enabled" = true;
        "media.gmp-widevinecdm.visible" = true;
        "media.gmp-gmpopenh264.enabled" = true;
        "network.trr.mode" = 5;

        "browser.search.defaultenginename" = "DuckDuckGo";

        "content.notify.interval" = 100000;
        "gfx.canvas.accelerated.cache-items" = 4096;
        "gfx.canvas.accelerated.cache-size" = 512;
        "gfx.content.skia-font-cache-size" = 20;
        "browser.cache.jsbc_compression_level" = 3;
        "browser.tabs.unloadOnLowMemory" = true;
        "media.memory_cache_max_size" = 65536;
        "media.cache_readahead_limit" = 3600;
        "media.cache_resume_threshold" = 1800;
        "browser.privatebrowsing.forceMediaMemoryCache" = true;
        "image.mem.decode_bytes_at_a_time" = 32768;
        "network.buffer.cache.size" = 262144;
        "network.buffer.cache.count" = 128;
        "network.http.max-connections" = 1800;
        "network.http.max-persistent-connections-per-server" = 10;
        "network.http.max-urgent-start-excessive-connections-per-host" = 5;
        "network.http.request.max-start-delay" = 5;
        "network.http.pacing.requests.enabled" = false;
        "network.dnsCacheExpiration" = 3600;
        "network.ssl_tokens_cache_capacity" = 10240;
        "browser.cache.disk.enable" = true;

        "media.ffmpeg.vaapi.enabled" = true;
        "media.hardware-video-decoding.enabled" = true;
        "widget.use-aspect-ratio" = true;

        "apz.overscroll.enabled" = true;
        "general.smoothScroll" = true;
        "general.smoothScroll.msdPhysics.enabled" = true;
        "general.smoothScroll.msdPhysics.continuousMotionMaxDeltaMS" = 12;
        "general.smoothScroll.msdPhysics.motionBeginSpringConstant" = 600;
        "general.smoothScroll.msdPhysics.regularSpringConstant" = 650;
        "general.smoothScroll.msdPhysics.slowdownMinDeltaMS" = 25;
        "general.smoothScroll.msdPhysics.slowdownMinDeltaRatio" = "2";
        "general.smoothScroll.msdPhysics.slowdownSpringConstant" = 250;
        "general.smoothScroll.currentVelocityWeighting" = "1";
        "general.smoothScroll.stopDecelerationWeighting" = "1";
        "mousewheel.default.delta_multiplier_y" = 300;

        "browser.newtabpage.activity-stream.feeds.topsites" = false;
        "browser.newtabpage.activity-stream.feeds.section.topstories" = false;
        "browser.newtabpage.activity-stream.section.highlights.includePocket" = false;
        "browser.newtabpage.activity-stream.showSponsored" = false;
        "browser.newtabpage.activity-stream.showSponsoredTopSites" = false;
        "browser.aboutConfig.showWarning" = false;
        "browser.preferences.moreFromMozilla" = false;
        "browser.urlbar.trending.featureGate" = false;
        "browser.download.manager.addToRecentDocs" = false;
        "findbar.highlightAll" = true;
        "browser.bookmarks.openInTabClosesMenu" = false;
        "cookiebanners.service.mode" = 1;
        "cookiebanners.service.mode.privateBrowsing" = 1;
        "browser.download.open_pdf_attachments_inline" = true;
        "full-screen-api.transition-duration.enter" = "0 0";
        "full-screen-api.transition-duration.leave" = "0 0";
        "full-screen-api.warning.delay" = -1;
        "full-screen-api.warning.timeout" = 0;

        "browser.sessionstore.interval" = 60000;
        "gfx.webrender.all" = true;
        "browser.compactmode.show" = true;
        "browser.uidensity" = 1;

        "toolkit.legacyUserProfileCustomizations.stylesheets" = true;
      };
    };
  };
}
