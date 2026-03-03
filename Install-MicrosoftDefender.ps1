# Install-MicrosoftDefender.ps1
# Installs the Microsoft Defender app (Microsoft 365 Family / Personal)

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

[System.Windows.Forms.Application]::EnableVisualStyles()

# --- Main Form ---
$form = New-Object System.Windows.Forms.Form
$form.Text = "Microsoft Defender Installer"
$form.Size = New-Object System.Drawing.Size(560, 520)
$form.StartPosition = "CenterScreen"
$form.FormBorderStyle = "FixedSingle"
$form.MaximizeBox = $false
$form.Font = New-Object System.Drawing.Font("Segoe UI", 9.5)
$form.BackColor = [System.Drawing.Color]::White

# --- Header Panel ---
$pnlHeader = New-Object System.Windows.Forms.Panel
$pnlHeader.Dock = "Top"
$pnlHeader.Height = 70
$pnlHeader.BackColor = [System.Drawing.Color]::FromArgb(0, 120, 212)

$lblTitle = New-Object System.Windows.Forms.Label
$lblTitle.Text = [char]0xD83D + [char]0xDEE1 + "  Microsoft Defender Installer"
$lblTitle.Font = New-Object System.Drawing.Font("Segoe UI", 16, [System.Drawing.FontStyle]::Bold)
$lblTitle.ForeColor = [System.Drawing.Color]::White
$lblTitle.Location = New-Object System.Drawing.Point(20, 18)
$lblTitle.AutoSize = $true
$pnlHeader.Controls.Add($lblTitle)
$form.Controls.Add($pnlHeader)

# --- Info Label ---
$lblInfo = New-Object System.Windows.Forms.Label
$lblInfo.Text = "This installs the Microsoft Defender companion app included`nwith your Microsoft 365 Family or Personal subscription."
$lblInfo.Location = New-Object System.Drawing.Point(20, 85)
$lblInfo.Size = New-Object System.Drawing.Size(510, 40)
$form.Controls.Add($lblInfo)

# --- Prerequisites Group ---
$grpPrereqs = New-Object System.Windows.Forms.GroupBox
$grpPrereqs.Text = "Prerequisite Checks"
$grpPrereqs.Location = New-Object System.Drawing.Point(16, 130)
$grpPrereqs.Size = New-Object System.Drawing.Size(510, 140)

$lblOS       = New-Object System.Windows.Forms.Label
$lblWinget   = New-Object System.Windows.Forms.Label
$lblNet      = New-Object System.Windows.Forms.Label
$lblStore    = New-Object System.Windows.Forms.Label

$lblOS.Location     = New-Object System.Drawing.Point(15, 25)
$lblWinget.Location = New-Object System.Drawing.Point(15, 50)
$lblNet.Location    = New-Object System.Drawing.Point(15, 75)
$lblStore.Location  = New-Object System.Drawing.Point(15, 100)

foreach ($lbl in @($lblOS, $lblWinget, $lblNet, $lblStore)) {
    $lbl.Size = New-Object System.Drawing.Size(480, 22)
    $lbl.Text = ""
    $grpPrereqs.Controls.Add($lbl)
}
$form.Controls.Add($grpPrereqs)

# --- Install Method Group ---
$grpMethod = New-Object System.Windows.Forms.GroupBox
$grpMethod.Text = "Installation Method"
$grpMethod.Location = New-Object System.Drawing.Point(16, 280)
$grpMethod.Size = New-Object System.Drawing.Size(510, 70)

$rbWinget = New-Object System.Windows.Forms.RadioButton
$rbWinget.Text = "winget (recommended)"
$rbWinget.Location = New-Object System.Drawing.Point(15, 28)
$rbWinget.Size = New-Object System.Drawing.Size(200, 24)
$rbWinget.Checked = $true

$rbStore = New-Object System.Windows.Forms.RadioButton
$rbStore.Text = "Microsoft Store (fallback)"
$rbStore.Location = New-Object System.Drawing.Point(250, 28)
$rbStore.Size = New-Object System.Drawing.Size(200, 24)

$grpMethod.Controls.AddRange(@($rbWinget, $rbStore))
$form.Controls.Add($grpMethod)

# --- Progress ---
$progressBar = New-Object System.Windows.Forms.ProgressBar
$progressBar.Location = New-Object System.Drawing.Point(16, 365)
$progressBar.Size = New-Object System.Drawing.Size(510, 24)
$progressBar.Style = "Continuous"
$form.Controls.Add($progressBar)

$lblStatus = New-Object System.Windows.Forms.Label
$lblStatus.Text = ""
$lblStatus.Location = New-Object System.Drawing.Point(16, 394)
$lblStatus.Size = New-Object System.Drawing.Size(510, 22)
$lblStatus.ForeColor = [System.Drawing.Color]::FromArgb(80, 80, 80)
$form.Controls.Add($lblStatus)

# --- Buttons ---
$btnCheck = New-Object System.Windows.Forms.Button
$btnCheck.Text = "Check Prerequisites"
$btnCheck.Location = New-Object System.Drawing.Point(16, 430)
$btnCheck.Size = New-Object System.Drawing.Size(160, 38)
$btnCheck.FlatStyle = "Flat"
$form.Controls.Add($btnCheck)

$btnInstall = New-Object System.Windows.Forms.Button
$btnInstall.Text = "Install Defender"
$btnInstall.Location = New-Object System.Drawing.Point(192, 430)
$btnInstall.Size = New-Object System.Drawing.Size(160, 38)
$btnInstall.BackColor = [System.Drawing.Color]::FromArgb(0, 120, 212)
$btnInstall.ForeColor = [System.Drawing.Color]::White
$btnInstall.FlatStyle = "Flat"
$btnInstall.Enabled = $false
$form.Controls.Add($btnInstall)

$btnUninstall = New-Object System.Windows.Forms.Button
$btnUninstall.Text = "Uninstall"
$btnUninstall.Location = New-Object System.Drawing.Point(368, 430)
$btnUninstall.Size = New-Object System.Drawing.Size(100, 38)
$btnUninstall.FlatStyle = "Flat"
$btnUninstall.Enabled = $false
$form.Controls.Add($btnUninstall)

# --- State ---
$script:wingetAvailable = $false
$script:defenderInstalled = $false

# --- Helpers ---
function Set-Check($label, $text, $pass) {
    $icon = if ($pass) { [char]0x2705 } else { [char]0x274C }
    $label.Text = "$icon  $text"
    $label.ForeColor = if ($pass) {
        [System.Drawing.Color]::FromArgb(16, 124, 16)
    } else {
        [System.Drawing.Color]::FromArgb(196, 43, 28)
    }
}

function Update-Status($msg) {
    $lblStatus.Text = $msg
    $form.Refresh()
}

# --- Check Prerequisites ---
$btnCheck.Add_Click({
    $progressBar.Value = 0
    Update-Status "Checking prerequisites..."

    # OS check
    $progressBar.Value = 15
    $os = [System.Environment]::OSVersion
    $build = [int](Get-CimInstance Win32_OperatingSystem).BuildNumber
    $osPass = $build -ge 17763  # Win 10 1809+
    Set-Check $lblOS "Windows Build $build (requires 17763+)" $osPass

    # winget check
    $progressBar.Value = 40
    $script:wingetAvailable = $false
    try {
        $wgVer = winget --version 2>$null
        if ($wgVer) {
            $script:wingetAvailable = $true
            Set-Check $lblWinget "winget $wgVer found" $true
        } else { throw }
    } catch {
        Set-Check $lblWinget "winget not found (install App Installer from Store)" $false
        $rbStore.Checked = $true
        $rbWinget.Enabled = $false
    }

    # .NET / WebView2 check
    $progressBar.Value = 65
    $wv2 = Get-ItemProperty "HKLM:\SOFTWARE\WOW6432Node\Microsoft\EdgeUpdate\Clients\{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}" `
        -ErrorAction SilentlyContinue
    $wv2Pass = $null -ne $wv2
    Set-Check $lblNet "WebView2 Runtime $(if ($wv2Pass) { 'installed' } else { 'not found (will be auto-installed)' })" $wv2Pass

    # Already installed check
    $progressBar.Value = 85
    $existing = Get-AppxPackage -Name "Microsoft.WindowsDefender" -ErrorAction SilentlyContinue
    if (-not $existing) {
        $existing = Get-AppxPackage | Where-Object { $_.Name -like "*DefenderApp*" -or $_.Name -like "*LincolnDefender*" }
    }
    $script:defenderInstalled = $null -ne $existing
    if ($script:defenderInstalled) {
        $ver = $existing.Version
        Set-Check $lblStore "Microsoft Defender v$ver already installed" $true
        $btnUninstall.Enabled = $true
    } else {
        Set-Check $lblStore "Microsoft Defender not yet installed" $false
        $btnUninstall.Enabled = $false
    }

    $progressBar.Value = 100

    if ($osPass) {
        $btnInstall.Enabled = $true
        $btnInstall.Text = if ($script:defenderInstalled) { "Reinstall Defender" } else { "Install Defender" }
        Update-Status "Ready to install."
    } else {
        Update-Status "Windows version too old. Update to continue."
    }
})

# --- Install ---
$btnInstall.Add_Click({
    $progressBar.Value = 0
    $btnInstall.Enabled = $false
    $btnCheck.Enabled = $false

    if ($rbWinget.Checked -and $script:wingetAvailable) {
        # --- winget method ---
        Update-Status "Installing via winget (this may take a few minutes)..."
        $progressBar.Value = 20
        $form.Refresh()

        try {
            $logFile = "$env:TEMP\defender_install.log"

            $psi = New-Object System.Diagnostics.ProcessStartInfo
            $psi.FileName = "winget"
            $psi.Arguments = "install --id `"Microsoft.MicrosoftDefender`" --accept-package-agreements --accept-source-agreements --silent"
            $psi.RedirectStandardOutput = $true
            $psi.RedirectStandardError = $true
            $psi.UseShellExecute = $false
            $psi.CreateNoWindow = $true

            $proc = [System.Diagnostics.Process]::Start($psi)

            # Animate progress while waiting
            $timer = New-Object System.Windows.Forms.Timer
            $timer.Interval = 800
            $timer.Add_Tick({
                if ($progressBar.Value -lt 85) {
                    $progressBar.Value += 2
                }
            })
            $timer.Start()

            while (-not $proc.HasExited) {
                [System.Windows.Forms.Application]::DoEvents()
                Start-Sleep -Milliseconds 200
            }

            $timer.Stop()
            $timer.Dispose()

            $output = $proc.StandardOutput.ReadToEnd()
            $stderr = $proc.StandardError.ReadToEnd()
            $exitCode = $proc.ExitCode

            $output + "`n" + $stderr | Out-File $logFile -Encoding UTF8

            $progressBar.Value = 100

            if ($exitCode -eq 0 -or $output -match "Successfully installed") {
                Update-Status "Microsoft Defender installed successfully!"
                [System.Windows.Forms.MessageBox]::Show(
                    "Microsoft Defender has been installed.`n`nSign in with your Microsoft 365 account to activate protection.",
                    "Installation Complete", "OK", "Information")
            } elseif ($output -match "already installed") {
                Update-Status "Microsoft Defender is already installed."
                [System.Windows.Forms.MessageBox]::Show(
                    "Microsoft Defender is already installed on this device.",
                    "Already Installed", "OK", "Information")
            } else {
                throw "winget exited with code $exitCode.`n$output`n$stderr"
            }
        } catch {
            $progressBar.Value = 0
            Update-Status "Installation failed."
            [System.Windows.Forms.MessageBox]::Show(
                "Installation failed:`n$($_.Exception.Message)`n`nCheck log: $logFile",
                "Error", "OK", "Error")
        }
    } else {
        # --- Store fallback ---
        Update-Status "Opening Microsoft Store..."
        $progressBar.Value = 50

        try {
            Start-Process "ms-windows-store://pdp/?productid=9P6PMZTM93LR"
            $progressBar.Value = 100
            Update-Status "Microsoft Store opened. Complete the install there."
            [System.Windows.Forms.MessageBox]::Show(
                "The Microsoft Store has been opened to the Defender app page.`n`nClick 'Get' or 'Install' in the Store to complete installation.",
                "Store Opened", "OK", "Information")
        } catch {
            Update-Status "Failed to open Store."
            [System.Windows.Forms.MessageBox]::Show(
                "Could not open Microsoft Store:`n$($_.Exception.Message)",
                "Error", "OK", "Error")
        }
    }

    $btnInstall.Enabled = $true
    $btnCheck.Enabled = $true
})

# --- Uninstall ---
$btnUninstall.Add_Click({
    $confirm = [System.Windows.Forms.MessageBox]::Show(
        "Are you sure you want to uninstall Microsoft Defender?",
        "Confirm Uninstall", "YesNo", "Warning")

    if ($confirm -ne "Yes") { return }

    $progressBar.Value = 0
    $btnUninstall.Enabled = $false
    Update-Status "Uninstalling..."
    $form.Refresh()

    try {
        if ($script:wingetAvailable) {
            $progressBar.Value = 30
            $psi = New-Object System.Diagnostics.ProcessStartInfo
            $psi.FileName = "winget"
            $psi.Arguments = "uninstall --id `"Microsoft.MicrosoftDefender`" --silent"
            $psi.UseShellExecute = $false
            $psi.CreateNoWindow = $true
            $proc = [System.Diagnostics.Process]::Start($psi)

            while (-not $proc.HasExited) {
                [System.Windows.Forms.Application]::DoEvents()
                Start-Sleep -Milliseconds 200
            }
        } else {
            $pkg = Get-AppxPackage | Where-Object {
                $_.Name -like "*WindowsDefender*" -or
                $_.Name -like "*DefenderApp*" -or
                $_.Name -like "*LincolnDefender*"
            }
            if ($pkg) {
                $progressBar.Value = 30
                $pkg | Remove-AppxPackage
            }
        }

        $progressBar.Value = 100
        Update-Status "Microsoft Defender uninstalled."
        [System.Windows.Forms.MessageBox]::Show(
            "Microsoft Defender has been uninstalled.",
            "Uninstalled", "OK", "Information")
    } catch {
        Update-Status "Uninstall failed."
        [System.Windows.Forms.MessageBox]::Show(
            "Uninstall failed:`n$($_.Exception.Message)",
            "Error", "OK", "Error")
    }

    $btnUninstall.Enabled = $true
})

# --- Show Form ---
[void]$form.ShowDialog()
$form.Dispose()
