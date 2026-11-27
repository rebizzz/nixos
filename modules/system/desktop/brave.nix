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
        DefaultSearchProviderName = "Brave Search";
        DefaultSearchProviderSearchURL = "https://search.brave.com/search?q={searchTerms}";
        DefaultSearchProviderSuggestURL = "https://search.brave.com/api/suggest?q={searchTerms}";
        SearchSuggestEnabled = true; # Keep speculative searchbar suggestions active
        NetworkPredictionOptions = 0; # 0 = prefetch, preconnect and prerender on any connection
        ShowFullUrlsInAddressBar = true;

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
        DefaultBraveFingerprintingV2Setting = 3;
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
        SitePerProcess = true;
        SafeBrowsingProtectionLevel = 1;
        RemoteDebuggingAllowed = false;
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
        BuiltInDnsClientEnabled = false;
        DnsOverHttpsMode = "off";
        DefaultBrowserSettingEnabled = false;
        HardwareAccelerationModeEnabled = true;

        # Hardware, Permission & Fingerprinting Guards (2 = Block)
        DefaultNotificationsSetting = 2;
        DefaultGeolocationSetting = 2;
        DefaultSensorsSetting = 2;
        DefaultSerialGuardSetting = 2;
        DefaultWebUsbGuardSetting = 2;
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
