@echo off
title LocalSend right-click menu
set "LS_SELF=%~f0"
powershell -NoProfile -ExecutionPolicy Bypass -Command "& ([scriptblock]::Create(((Get-Content -Raw -LiteralPath $env:LS_SELF) -split ('#'+'PS#'),2)[1]))"
echo.
pause
exit /b
#PS#
# Adds "Send with LocalSend" to the right-click menu for files and folders.
# Only touches the current user's registry (HKCU), so no admin rights needed.
# Run it again and choose R to undo everything.

$ErrorActionPreference = 'Stop'
$hkcu    = [Microsoft.Win32.Registry]::CurrentUser
$verbs   = @('Software\Classes\*\shell\LocalSend', 'Software\Classes\Directory\shell\LocalSend')
$classic = 'Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}'
$marker  = 'ClassicMenuAddedByScript'

function Test-Key($path) {
    $k = $hkcu.OpenSubKey($path)
    if ($k) { $k.Close(); return $true }
    return $false
}

function Test-Exe($path) {
    return [bool]($path -and ((Split-Path $path -Leaf) -eq 'localsend_app.exe') -and (Test-Path -LiteralPath $path -PathType Leaf))
}

function Find-LocalSend {
    $found = @()
    # 1. The running app
    $found += Get-Process -Name localsend_app -ErrorAction SilentlyContinue | ForEach-Object { $_.Path }
    # 2. Shortcuts (Send to, Start menu, desktop)
    $shell = New-Object -ComObject WScript.Shell
    $dirs = @("$env:APPDATA\Microsoft\Windows\SendTo", "$env:APPDATA\Microsoft\Windows\Start Menu",
              "$env:ProgramData\Microsoft\Windows\Start Menu", [Environment]::GetFolderPath('Desktop'),
              "$env:PUBLIC\Desktop")
    foreach ($d in $dirs) {
        if (-not (Test-Path -LiteralPath $d)) { continue }
        $depth = if ($d -like '*Start Menu') { 4 } else { 0 }
        $found += Get-ChildItem -LiteralPath $d -Filter '*LocalSend*.lnk' -Recurse -Depth $depth -ErrorAction SilentlyContinue |
            ForEach-Object { $shell.CreateShortcut($_.FullName).TargetPath }
    }
    # 3. Installed-programs list
    $roots = @('HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*',
               'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*',
               'HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*')
    $found += Get-ItemProperty -Path $roots -ErrorAction SilentlyContinue |
        Where-Object { $_.DisplayName -like 'LocalSend*' -and $_.InstallLocation } |
        ForEach-Object { $_.InstallLocation.Trim('"').TrimEnd('\') + '\localsend_app.exe' }
    # 4. Usual folders
    $found += "$env:ProgramFiles\LocalSend\localsend_app.exe"
    $found += "$env:LOCALAPPDATA\Programs\LocalSend\localsend_app.exe"
    $found += "$env:USERPROFILE\scoop\apps\localsend\current\localsend_app.exe"

    foreach ($p in $found) { if (Test-Exe $p) { return $p } }

    # 5. Ask
    Write-Host 'Could not find LocalSend by itself. Pick localsend_app.exe in the window that opens.'
    Add-Type -AssemblyName System.Windows.Forms
    $dlg = New-Object System.Windows.Forms.OpenFileDialog
    $dlg.Title  = 'Where is localsend_app.exe?'
    $dlg.Filter = 'LocalSend|localsend_app.exe'
    if ($dlg.ShowDialog() -eq 'OK' -and (Test-Exe $dlg.FileName)) { return $dlg.FileName }
    return $null
}

function Restart-Explorer {
    Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 2
    if (-not (Get-Process -Name explorer -ErrorAction SilentlyContinue)) { Start-Process explorer.exe }
}

function Add-Menu {
    $exe = Find-LocalSend
    if (-not $exe) { Write-Host 'LocalSend was not found, so nothing was changed.' -ForegroundColor Yellow; return }
    foreach ($v in $verbs) {
        $k = $hkcu.CreateSubKey($v)
        $k.SetValue('', 'Send with LocalSend')
        $k.SetValue('Icon', ('"{0}",0' -f $exe))
        $k.SetValue('Position', 'Top')
        $k.Close()
        $c = $hkcu.CreateSubKey("$v\command")
        $c.SetValue('', ('"{0}" "%1"' -f $exe))
        $c.Close()
    }
    Write-Host "Added 'Send with LocalSend'  ($exe)" -ForegroundColor Green

    if ([Environment]::OSVersion.Version.Build -ge 22000 -and -not (Test-Key $classic)) {
        Write-Host ''
        Write-Host 'Windows 11 hides entries like this under "Show more options".'
        Write-Host 'I can make right-click always open the full menu, so it is one click.'
        Write-Host 'This changes the menu for everything, and closes your open folder windows once.'
        if ((Read-Host 'Always open the full menu? (y/N)') -match '^\s*y') {
            $k = $hkcu.CreateSubKey("$classic\InprocServer32")
            $k.SetValue('', '')
            $k.Close()
            $k = $hkcu.CreateSubKey($verbs[0])
            $k.SetValue($marker, 1)
            $k.Close()
            Restart-Explorer
            Write-Host 'Full menu turned on.' -ForegroundColor Green
        }
    }
}

function Remove-Menu {
    $k = $hkcu.OpenSubKey($verbs[0])
    $undoClassic = $false
    if ($k) { $undoClassic = ($k.GetValue($marker) -eq 1); $k.Close() }
    foreach ($v in $verbs) { $hkcu.DeleteSubKeyTree($v, $false) }
    if ($undoClassic) { $hkcu.DeleteSubKeyTree($classic, $false); Restart-Explorer }
    Write-Host 'Removed.' -ForegroundColor Green
}

try {
    if (Test-Key $verbs[0]) {
        $a = Read-Host 'Already set up. R = remove, U = update, Enter = cancel'
        if ($a -match '^\s*r') { Remove-Menu } elseif ($a -match '^\s*u') { Add-Menu } else { Write-Host 'No changes.' }
    } else { Add-Menu }
} catch {
    Write-Host "Something went wrong: $($_.Exception.Message)" -ForegroundColor Red
}
