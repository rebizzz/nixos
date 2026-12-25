_: {
  flake.modules.nixos.brave = {
    programs.chromium = {
      enable = true;

      extraOpts = {
        # Startup & Window Behavior
        RestoreOnStartup = 5; # Open New Tab page; preserves session restore on crash
        BackgroundModeEnabled = false;

        # Search Engine & Omnibox
        DefaultSearchProviderEnabled = true;
        DefaultSearchProviderName = "DuckDuckGo";
        DefaultSearchProviderSearchURL = "https://duckduckgo.com/?q={searchTerms}";
        DefaultSearchProviderSuggestURL = "https://duckduckgo.com/ac/?q={searchTerms}&type=list";
        SearchSuggestEnabled = false; # Do not send omnibox keystrokes before Enter
        NetworkPredictionOptions = 2; # 2 = disable prefetch, preconnect, and prerendering
        ShowFullUrlsInAddressBar = true;
        SiteSearchSettings = [
          {
            name = "Google";
            shortcut = "g";
            url = "https://www.google.com/search?q={searchTerms}";
          }
          {
            name = "Google Images";
            shortcut = "gi";
            url = "https://www.google.com/search?tbm=isch&q={searchTerms}";
          }
          {
            name = "GitHub";
            shortcut = "gh";
            url = "https://github.com/search?q={searchTerms}";
          }
          {
            name = "YouTube";
            shortcut = "yt";
            url = "https://www.youtube.com/results?search_query={searchTerms}";
          }
          {
            name = "Pinterest";
            shortcut = "p";
            url = "https://www.pinterest.com/search/pins/?q={searchTerms}";
          }
          {
            name = "Reddit";
            shortcut = "r";
            url = "https://www.reddit.com/search/?q={searchTerms}";
          }
          {
            name = "Wikipedia";
            shortcut = "w";
            url = "https://en.wikipedia.org/w/index.php?search={searchTerms}";
          }
          {
            name = "IMDb";
            shortcut = "imdb";
            url = "https://www.imdb.com/find/?q={searchTerms}";
          }
        ];

        # Bookmarks & UI Cleanup
        BookmarkBarEnabled = false;
        ShowCastIconInToolbar = false;
        EnableMediaRouter = false;
        PromotionsEnabled = false;
        ShoppingListEnabled = false;

        # Password Manager & Autofill (Bitwarden used instead)
        PasswordManagerEnabled = false;
        PasswordLeakDetectionEnabled = false;
        PasswordSharingEnabled = false;
        PasswordManagerPasskeysEnabled = false;

        # Brave Telemetry Killswitches (Origin already strips News/Rewards/Wallet/VPN/Leo/Tor)
        BraveWaybackMachineEnabled = false;
        BraveP3AEnabled = false;
        BraveStatsPingEnabled = false;
        BraveWebDiscoveryEnabled = false;

        # Brave Built-in Privacy Shields
        BraveDeAmpEnabled = true;
        BraveDebouncingEnabled = true;
        BraveGlobalPrivacyControlEnabled = true;
        BraveTrackingQueryParametersFilteringEnabled = true;
        BraveReduceLanguageEnabled = true;
        DefaultBraveFingerprintingV2Setting = 2; # 2 = Standard (3 = Strict breaks media device enumeration)
        DefaultBraveAdblockSetting = 2;
        DefaultBraveHttpsUpgradeSetting = 2;
        DefaultBraveReferrersSetting = 2;

        # Upstream Chromium AI Killswitches (verified OK in brave://policy)
        AIModeSettings = 1;
        BuiltInAIAPIsEnabled = false;
        AutofillGenAiSettings = 2;
        DevToolsGenAiSettings = 2;
        HelpMeWriteSettings = 2;
        CreateThemesSettings = 2;
        TabCompareSettings = 2;
        HistorySearchSettings = 2;
        GenAILocalFoundationalModelSettings = 1;
        SearchContentSharingSettings = 2;
        SmartTabSharingSettings = 1;
        ThirdPartyAiChatSettings = 1;

        # Privacy, Security & Network Hardening
        SafeBrowsingProtectionLevel = 0;
        RemoteDebuggingAllowed = true;
        WebRtcIPHandling = "default_public_interface_only";
        WebRtcEventLogCollectionAllowed = false;
        EncryptedClientHelloEnabled = true;
        HttpsOnlyMode = "force_enabled";
        BlockThirdPartyCookies = true;
        BrowserSignin = 0;
        SyncDisabled = true;
        SpellCheckServiceEnabled = false;
        UrlKeyedAnonymizedDataCollectionEnabled = false;
        MetricsReportingEnabled = false;
        GoogleSearchSidePanelEnabled = false;
        FeedbackSurveysEnabled = false;
        UserFeedbackAllowed = false;
        DomainReliabilityAllowed = false;
        AlternateErrorPagesEnabled = false;
        BuiltInDnsClientEnabled = true;
        DnsOverHttpsMode = "off";
        DefaultBrowserSettingEnabled = false;
        HardwareAccelerationModeEnabled = true;

        # Hardware, Permission & Fingerprinting Guards (2 = Block)
        DefaultNotificationsSetting = 2;
        DefaultGeolocationSetting = 2;
        DefaultSensorsSetting = 2;
        DefaultSerialGuardSetting = 2;
        DefaultWebUsbGuardSetting = 3; # 3 = Ask when a site requests WebUSB access
        DefaultWebBluetoothGuardSetting = 2;
        DefaultWebHidGuardSetting = 2;
        DefaultFileSystemReadGuardSetting = 2;
        DefaultFileSystemWriteGuardSetting = 2;
        DefaultLocalFontsSetting = 2;
        DefaultWindowManagementSetting = 2;
        DefaultPopupsSetting = 2;

        # Performance, Memory & Battery Saver
        HighEfficiencyModeEnabled = true;
        MemorySaverModeSavings = 2; # 0 = Moderate, 1 = Balanced, 2 = Maximum
        BatterySaverModeAvailability = 1; # 1 = EnabledBelowThreshold

        ExtensionSettings = {
          "eimadpbcbfnmbkopoojfekhnkhdbieeh" = {
            toolbar_pin = "force_pinned";
          };
        };
      };
    };
  };
}
