sub test_supported_server()
    info = { id: "server123", ProductName: "Jellyfin Server", Version: "10.10.0", StartupWizardCompleted: true }
    t_eq(Servers_supportError(info), "", "minimum supported version")
    info.Version = "12.4.0"
    t_eq(Servers_supportError(info), "", "new major version")
    info.Version = "10.9.11"
    t_ok(Servers_supportError(info) <> "", "old Jellyfin is rejected")
    info.Version = "12bad.10"
    t_ok(Servers_supportError(info) <> "", "invalid version is rejected")
    info.Version = "10.10.1"
    info.StartupWizardCompleted = false
    t_ok(Servers_supportError(info) <> "", "incomplete setup is rejected")
    info.StartupWizardCompleted = true
    info.ProductName = "Emby Server"
    t_ok(Servers_supportError(info) <> "", "Emby is rejected")
    info.ProductName = "Not Jellyfin Server"
    t_ok(Servers_supportError(info) <> "", "lookalike product is rejected")
end sub
