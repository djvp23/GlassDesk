param(
    [Parameter(Mandatory=$true)]
    [ValidateSet('dock','explorer','animations','flyouts')]
    [string]$Mod
)
$ErrorActionPreference='Stop'
$files=@{
    dock='mac-island-dock.wh.cpp'
    explorer='windows-11-file-explorer-styler.wh.cpp'
    animations='windows-animations.wh.cpp'
    flyouts='shell-flyout-positions.wh.cpp'
}
$file=Join-Path (Join-Path $PSScriptRoot '..\mods') $files[$Mod]
if(-not(Test-Path -LiteralPath $file -PathType Leaf)){throw 'The selected source file was not found.'}
Get-Content -LiteralPath $file -Raw -Encoding UTF8 | Set-Clipboard
Write-Output "Copied $($files[$Mod]) to the clipboard. Paste it into Windhawk's mod editor and compile."
