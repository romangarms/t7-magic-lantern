<#
  set_card_bootflags.ps1 - mark an SD card bootable for Magic Lantern (Canon EOS).

  Writes "EOS_DEVELOP" and "BOOTDISK" into the card's volume boot sector,
  the same bytes MLinstall / ML's make_bootable.sh write:
      FAT16: EOS_DEVELOP @ 0x2B, BOOTDISK @ 0x40
      FAT32: EOS_DEVELOP @ 0x47, BOOTDISK @ 0x5C
  exFAT is refused (it needs a checksum rewrite) - format the card in the camera,
  an 8 GB card comes out FAT32.

  Safety:
    - only touches the volume you name (e.g. F:), never a whole physical disk
    - refuses non-removable drives, drives > 128 GB, and anything that is not a
      valid FAT12/16/32 boot sector, unless you pass -Force
    - saves a backup of the original sector next to this script before writing
    - only the 19 flag bytes change; everything else in the sector is written back as read

  Usage (admin PowerShell):
    powershell -ExecutionPolicy Bypass -File .\set_card_bootflags.ps1 -Drive F -Check
    powershell -ExecutionPolicy Bypass -File .\set_card_bootflags.ps1 -Drive F
    powershell -ExecutionPolicy Bypass -File .\set_card_bootflags.ps1 -Drive F -Disable
#>
param(
    [Parameter(Mandatory = $true)][string]$Drive,
    [switch]$Check,
    [switch]$Disable,
    [switch]$Force
)
$ErrorActionPreference = 'Stop'

$Drive = $Drive.TrimEnd(':', '\').ToUpper()
if ($Drive -notmatch '^[A-Z]$') { throw "Drive must be a single letter, like F" }
if ($Drive -eq 'C') { throw "Refusing to touch C:" }

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
           ).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin -and -not $Check) { throw "Run this from an *administrator* PowerShell." }

$di = [System.IO.DriveInfo]::new("${Drive}:")
if (-not $di.IsReady) { throw "${Drive}: is not ready (no card?)" }
$sizeGB = [math]::Round($di.TotalSize / 1GB, 1)
Write-Host ("Drive {0}:  label='{1}'  fs={2}  type={3}  size={4} GB" -f $Drive, $di.VolumeLabel, $di.DriveFormat, $di.DriveType, $sizeGB)

if (-not $Force) {
    if ($di.DriveType -ne [System.IO.DriveType]::Removable) { throw "${Drive}: is not a removable drive. Re-run with -Force only if you're sure it's the SD card." }
    if ($di.TotalSize -gt 128GB) { throw "${Drive}: is bigger than 128 GB - not expected for this card. Use -Force if you're sure." }
}

Add-Type -TypeDefinition @"
using System;
using System.IO;
using System.Runtime.InteropServices;
using Microsoft.Win32.SafeHandles;
public static class RawVol {
    [DllImport("kernel32.dll", SetLastError=true, CharSet=CharSet.Unicode)]
    static extern SafeFileHandle CreateFile(string n, uint a, uint s, IntPtr sa, uint c, uint f, IntPtr t);
    [DllImport("kernel32.dll", SetLastError=true)]
    static extern bool DeviceIoControl(SafeFileHandle h, uint code, IntPtr i, uint il, IntPtr o, uint ol, out uint r, IntPtr ov);
    const uint LOCK = 0x00090018, UNLOCK = 0x0009001C, DISMOUNT = 0x00090020;
    public static SafeFileHandle Open(string letter, bool write) {
        uint access = 0x80000000u | (write ? 0x40000000u : 0u);
        var h = CreateFile(@"\\.\" + letter + ":", access, 3, IntPtr.Zero, 3, 0, IntPtr.Zero);
        if (h.IsInvalid) throw new IOException("CreateFile failed, Win32 error " + Marshal.GetLastWin32Error());
        return h;
    }
    static void Ioctl(SafeFileHandle h, uint code, string what) {
        uint r;
        if (!DeviceIoControl(h, code, IntPtr.Zero, 0, IntPtr.Zero, 0, out r, IntPtr.Zero))
            throw new IOException(what + " failed, Win32 error " + Marshal.GetLastWin32Error());
    }
    public static void Lock(SafeFileHandle h)     { Ioctl(h, LOCK, "Lock volume (close anything using the card)"); }
    public static void Dismount(SafeFileHandle h) { Ioctl(h, DISMOUNT, "Dismount volume"); }
    public static void Unlock(SafeFileHandle h)   { uint r; DeviceIoControl(h, UNLOCK, IntPtr.Zero, 0, IntPtr.Zero, 0, out r, IntPtr.Zero); }
    public static byte[] ReadSector0(SafeFileHandle h) {
        var fs = new FileStream(h, FileAccess.Read, 512, false);
        var b = new byte[512]; fs.Position = 0;
        int n = fs.Read(b, 0, 512);
        if (n != 512) throw new IOException("short read: " + n);
        return b;
    }
    public static void WriteSector0(SafeFileHandle h, byte[] b) {
        var fs = new FileStream(h, FileAccess.ReadWrite, 512, false);
        fs.Position = 0; fs.Write(b, 0, 512); fs.Flush();
    }
}
"@

function Get-Ascii([byte[]]$b, [int]$off, [int]$len) { [System.Text.Encoding]::ASCII.GetString($b, $off, $len) }

function Get-Layout([byte[]]$s) {
    if ($s[510] -ne 0x55 -or $s[511] -ne 0xAA) { throw "Sector 0 has no 55AA signature - not a FAT boot sector (partitioned volume expected)." }
    if ((Get-Ascii $s 3 8) -eq 'EXFAT   ') { throw "Card is exFAT. Format it in the camera (8 GB -> FAT32) and try again." }
    if ((Get-Ascii $s 0x52 5) -eq 'FAT32') { return @{ Name = 'FAT32'; Dev = 0x47; Boot = 0x5C } }
    if ((Get-Ascii $s 0x36 3) -eq 'FAT')   { return @{ Name = 'FAT16'; Dev = 0x2B; Boot = 0x40 } }
    throw "Unrecognized boot sector (not FAT16/FAT32)."
}

function Show-Flags([byte[]]$s, $L) {
    $dev  = Get-Ascii $s $L.Dev 11
    $boot = Get-Ascii $s $L.Boot 8
    Write-Host ("  {0}: @0x{1:X2} = '{2}'   @0x{3:X2} = '{4}'" -f $L.Name, $L.Dev, $dev, $L.Boot, $boot)
    $on = ($dev -eq 'EOS_DEVELOP' -and $boot -eq 'BOOTDISK')
    Write-Host ("  Boot flags: " + $(if ($on) { 'SET' } else { 'not set' }))
}

$h = [RawVol]::Open($Drive, -not $Check)
try {
    if ($Check) {
        $s = [RawVol]::ReadSector0($h); $L = Get-Layout $s; Show-Flags $s $L; return
    }

    try { [RawVol]::Lock($h) }
    catch {
        Write-Host "Card is in use by another program; forcing a dismount and retrying the lock..."
        [RawVol]::Dismount($h)
        $locked = $false
        for ($try = 1; $try -le 10 -and -not $locked; $try++) {
            try { [RawVol]::Lock($h); $locked = $true }
            catch { Start-Sleep -Milliseconds 300 }
        }
        if (-not $locked) { throw "Still can't lock ${Drive}: after dismount (antivirus or another app keeps reopening it)." }
    }
    $s = [RawVol]::ReadSector0($h)
    $L = Get-Layout $s
    Write-Host "Before:"; Show-Flags $s $L

    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $bak = Join-Path $PSScriptRoot ("bootsector-{0}-{1}.bin" -f $Drive, $stamp)
    [System.IO.File]::WriteAllBytes($bak, $s)
    Write-Host "Backup of original sector: $bak"

    $new = [byte[]]$s.Clone()
    if ($Disable) {
        $dev  = [System.Text.Encoding]::ASCII.GetBytes('EOS_DIGITAL')
        $boot = New-Object byte[] 8
    } else {
        $dev  = [System.Text.Encoding]::ASCII.GetBytes('EOS_DEVELOP')
        $boot = [System.Text.Encoding]::ASCII.GetBytes('BOOTDISK')
    }
    [Array]::Copy($dev,  0, $new, $L.Dev,  11)
    [Array]::Copy($boot, 0, $new, $L.Boot, 8)

    $changed = 0; for ($i = 0; $i -lt 512; $i++) { if ($new[$i] -ne $s[$i]) { $changed++ } }
    if ($changed -eq 0) { Write-Host "Nothing to change."; return }

    [RawVol]::WriteSector0($h, $new)
    $verify = [RawVol]::ReadSector0($h)
    for ($i = 0; $i -lt 512; $i++) { if ($verify[$i] -ne $new[$i]) { throw "Verify failed at byte $i - restore with the backup file." } }
    Write-Host ("Wrote and verified ({0} bytes changed)." -f $changed)
    Write-Host "After:"; Show-Flags $verify $L
    try { [RawVol]::Dismount($h) } catch { }   # already dismounted is fine
}
finally {
    if (-not $Check) { [RawVol]::Unlock($h) }
    $h.Dispose()
}
Write-Host "Done. Eject the card in Windows before removing it."
