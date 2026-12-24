-- User settings. Everything is optional; unset values fall back to auto-detection.
return {
  -- Weather panel (open-meteo, no API key). Find your coordinates at https://open-meteo.com/en/docs
  latitude  = 51.5072,
  longitude = -0.1276,
  timezone  = 'auto',          -- or e.g. 'Europe/London'
  place     = 'London, UK',    -- label shown under the condition

  -- net_iface = 'eth0',        -- Network panel interface (default: the default-route interface)
  -- fan_input = '/sys/class/hwmon/hwmon3/fan1_input',  -- CPU fan RPM file (default: first hwmon chip with fan1_input)
  -- drives = { {'System', '/'}, {'Data', '/mnt/data'} },  -- Drives panel: {label, mount point}, up to 6 (default: auto-detected)
  -- ping_host = '1.1.1.1',
  -- Double-click the logo of a panel to open an app (shell command; '' disables). Defaults shown:
  -- actions = {
  --   cpu     = 'plasma-systemmonitor --page-name Processes',
  --   gpu     = 'nvidia-settings',
  --   network = 'systemsettings kcm_networkmanagement',
  --   drives  = 'dolphin',
  -- },
  -- session_process = 'plasmashell',  -- the process whose age is shown as "Logon:" (e.g. 'gnome-shell')
}
