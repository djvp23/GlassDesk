param([switch]$Apply,[string]$Restore)
$ErrorActionPreference='Stop'
$script:PresetEngine='HKLM:\SOFTWARE\Windhawk\Engine'
$script:PresetVersions=@{'mac-island-dock'='3.4.0';'windows-11-file-explorer-styler'='1.7.2';'windows-animations'='1.3.7';'shell-flyout-positions'='1.3.1'}
$script:PresetSettingNames=@{
 'mac-island-dock'=@('taskbarMode','hiding.autoHide','hiding.hideWhen','hiding.showDelay','hiding.revealHeight','hiding.hideDelay','hiding.showDuration','hiding.hideDuration','icons.magnification','icons.magnificationRange','icons.onlyApps','icons.bounceOnLaunch','icons.keepOpenOnLaunch','icons.keepOpenDuration','dock.iconSize','dock.iconGap','dock.bottomGap','dock.cornerRadius','dock.background','dock.backgroundOpacity','dock.dotIndicator','dock.hideTray','animations.enabled','animations.level','animations.speed')
 'windows-11-file-explorer-styler'=@('theme','backgroundTranslucentEffect','controlStyles[0].target','controlStyles[0].styles[0]','controlStyles[1].target','controlStyles[1].styles[0]')
 'windows-animations'=@('minimize_restore.effect_style','minimize_restore.duration_ms','minimize_restore.unhide_taskbar','minimize_restore.unhide_duration_ms','window_switch.switch_animation','window_switch.duration_ms','diagnostics.performance_telemetry')
 'shell-flyout-positions'=@('startMenu.horizontalAlignment','startMenu.verticalAlignment')
}
$script:PresetPreferenceNames=@('islandBar','islandBarCorners','islandTheme','islandGlassBlur','islandGlassLight','islandGlassTranslucent','islandFocusedApp','islandPower','islandPet','islandPetLine','islandVisualizer','islandLyrics','islandLyricsIcon','islandLyricsInTitle','islandMedia','mediaTitle','mediaButtons','controls','islandOrder')

function Get-PresetRegistryEntry([string]$Path,[string]$Name) {
 if(-not(Test-Path -LiteralPath $Path)){return @{exists=$false;kind=$null;value=$null}}
 $key=Get-Item -LiteralPath $Path
 if($Name -notin $key.GetValueNames()){return @{exists=$false;kind=$null;value=$null}}
 return @{exists=$true;kind=$key.GetValueKind($Name).ToString();value=$key.GetValue($Name,$null,[Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)}
}
function Set-PresetRegistryEntry([string]$Path,[string]$Name,$Entry) {
 if($Entry.exists){
  if(-not(Test-Path -LiteralPath $Path)){New-Item -Path $Path -Force | Out-Null}
  New-ItemProperty -LiteralPath $Path -Name $Name -Value $Entry.value -PropertyType $Entry.kind -Force | Out-Null
 } elseif(Test-Path -LiteralPath $Path){Remove-ItemProperty -LiteralPath $Path -Name $Name -ErrorAction SilentlyContinue}
}
function Get-PresetModNames { if(-not(Test-Path "$script:PresetEngine\Mods")){throw 'Standard Windhawk registry installation not found; portable mode is not supported.'}; @(Get-ChildItem "$script:PresetEngine\Mods" | ForEach-Object PSChildName) }
function Get-PresetModPath([string]$Id){"$script:PresetEngine\Mods\$Id"}
function Get-PresetValuePath([string]$Id,[string]$Area){if($Area -eq 'Settings'){"$script:PresetEngine\Mods\$Id\Settings"}elseif($Area -eq 'LocalStorage'){"$script:PresetEngine\ModsWritable\$Id\LocalStorage"}else{throw 'Unsupported preset area.'}}
function Test-PresetEntryEqual($A,$B){return ($A.exists -eq $B.exists -and (-not $A.exists -or ($A.kind -ceq $B.kind -and [string]$A.value -ceq [string]$B.value)))}

function Resolve-PresetMods {
 $names=@(Get-PresetModNames); $mods=@()
 foreach($base in ($script:PresetVersions.Keys | Sort-Object)){
  $pattern='^local@'+[regex]::Escape($base)+'(?:-[0-9]+)?$'
  $candidates=@($names | Where-Object {$_ -cmatch $pattern})
  if($candidates.Count -ne 1){throw "Import exactly one local copy of $base in Windhawk before applying this preset."}
  if($base -cin $names){$disabled=Get-PresetRegistryEntry (Get-PresetModPath $base) 'Disabled';if(-not $disabled.exists -or $disabled.value -ne 1){throw "Disable the catalog copy of $base to avoid duplicate hooks."}}
  $id=$candidates[0];$path=Get-PresetModPath $id
  $version=Get-PresetRegistryEntry $path 'Version';$library=Get-PresetRegistryEntry $path 'LibraryFileName'
  if(-not $version.exists -or $version.value -cne $script:PresetVersions[$base]){throw "The local $base version does not match this preset."}
  if(-not $library.exists -or $library.kind -ne 'String' -or $library.value -notmatch '^[^\\/]+\.dll$'){throw "The local $base has no valid compiled library identity."}
  $mods+=@{base=$base;id=$id;version=$version.value;library=$library.value}
 }
 return $mods
}
function Assert-PresetValue([string]$Base,[string]$Area,[string]$Name,$Value){
 $allowed=if($Area -eq 'Settings'){$script:PresetSettingNames[$Base]}elseif($Area -eq 'LocalStorage' -and $Base -eq 'mac-island-dock'){$script:PresetPreferenceNames}else{@()}
 if($Name -cnotin $allowed){throw 'Preset contains an unsupported setting.'}
 $stringNames=@('taskbarMode','hiding.hideWhen','animations.level','controls','islandOrder','theme','backgroundTranslucentEffect','minimize_restore.effect_style','startMenu.horizontalAlignment','startMenu.verticalAlignment','controlStyles[0].target','controlStyles[1].target','controlStyles[0].styles[0]','controlStyles[1].styles[0]')
 if(($Name -cin $stringNames) -ne ($Value -is [string])){throw 'Preset setting type does not match the approved schema.'}
 if($Value -is [string]){
  if($Name -ceq 'islandOrder'){
   $groups=$Value.Replace('-','')
   if($Value -cnotmatch '^[0-o-]{64,72}$' -or $groups.Length -ne 64 -or @($groups.ToCharArray() | Select-Object -Unique).Count -ne 64){throw 'Preset contains an invalid bar group order.'}
   return
  }
  $strings=@{taskbarMode=@('dock');'hiding.hideWhen'=@('windowOver');'animations.level'=@('all');controls=@('network,bluetooth,airplane,nightLight,display,sound,battery');theme=@('LiquidGlass');backgroundTranslucentEffect=@('acrylic');'minimize_restore.effect_style'=@('genie');'startMenu.horizontalAlignment'=@('startButtonLeft');'startMenu.verticalAlignment'=@('windowsDefault');'controlStyles[0].target'=@('Grid#HomeViewRootGrid');'controlStyles[1].target'=@('Grid#FileExplorerAddressBarGrid, AutoSuggestBox#FileExplorerSearchBox > Grid#LayoutRoot > TextBox#TextBox');'controlStyles[0].styles[0]'=@('Background=Transparent');'controlStyles[1].styles[0]'=@('Background=Transparent')}
  if(-not $strings.ContainsKey($Name) -or $Value -cnotin $strings[$Name]){throw 'Preset contains an unsupported string value.'}
 }elseif($Value -is [int] -or $Value -is [long]){
  $minimum=0;$maximum=1
  switch -Regex ($Name){
   '(?i)(duration|delay|duration_ms)$' {$maximum=5000;break}
   '^icons\.magnification$' {$minimum=100;$maximum=200;break}
   '^icons\.magnificationRange$' {$maximum=500;break}
   '^animations\.speed$' {$minimum=25;$maximum=400;break}
   '^dock\.iconSize$' {$minimum=16;$maximum=96;break}
   '^dock\.iconGap$' {$maximum=40;break}
   '^dock\.(bottomGap|cornerRadius|backgroundOpacity)$' {$maximum=100;break}
   '^islandGlassBlur$' {$maximum=100;break}
   '^islandTheme$' {$minimum=5;$maximum=5;break}
  }
  if($Value -lt $minimum -or $Value -gt $maximum){throw 'Preset integer is outside the approved range.'}
 }else{throw 'Preset values must be approved strings or bounded integers.'}
}
function Get-PresetValues($Preset){
 $result=@()
 foreach($base in $script:PresetVersions.Keys){
  $item=$Preset.$base;if($null -eq $item){throw 'Preset component missing.'}
  if($base -eq 'mac-island-dock'){
   foreach($pair in @(@('windhawkSettings','Settings'),@('inModPreferences','LocalStorage'))){foreach($property in $item.($pair[0]).PSObject.Properties){$result+=@{base=$base;area=$pair[1];name=$property.Name;value=$property.Value}}}
  }elseif($base -eq 'windows-11-file-explorer-styler'){
   foreach($property in $item.PSObject.Properties){
    if($property.Name -eq 'controlStyles'){
     if(@($property.Value).Count -ne 2){throw 'Exactly two Explorer style overrides are required.'}
     for($i=0;$i -lt 2;$i++){if(@($property.Value[$i].styles).Count -ne 1){throw 'Explorer style has an unsupported shape.'};$result+=@{base=$base;area='Settings';name="controlStyles[$i].target";value=$property.Value[$i].target};$result+=@{base=$base;area='Settings';name="controlStyles[$i].styles[0]";value=$property.Value[$i].styles[0]}}
    }else{$result+=@{base=$base;area='Settings';name=$property.Name;value=$property.Value}}
   }
  }else{foreach($property in $item.PSObject.Properties){$result+=@{base=$base;area='Settings';name=$property.Name;value=$property.Value}}}
 }
 foreach($entry in $result){Assert-PresetValue $entry.base $entry.area $entry.name $entry.value}
 foreach($base in $script:PresetVersions.Keys){
  foreach($area in @('Settings','LocalStorage')){
   $expected=if($area -eq 'Settings'){@($script:PresetSettingNames[$base])}elseif($base -eq 'mac-island-dock'){@($script:PresetPreferenceNames)}else{@()}
   $actual=@($result | Where-Object {$_.base -ceq $base -and $_.area -ceq $area} | ForEach-Object name)
   if($actual.Count -ne $expected.Count -or @($actual | Select-Object -Unique).Count -ne $actual.Count){throw 'Preset shape does not match the approved setting list.'}
  }
 }
 return $result
}
function Get-PresetPlan($Mods,$Values){
 $plan=@()
 foreach($value in $Values){
  $mod=@($Mods | Where-Object base -CEQ $value.base)[0];if(-not $mod){throw 'Preset mod missing.'}
  $path=Get-PresetValuePath $mod.id $value.area
  $before=Get-PresetRegistryEntry $path $value.name
  $after=@{exists=$true;kind=if($value.value -is [string]){'String'}else{'DWord'};value=$value.value}
  if($before.exists -and $before.kind -cnotin @('String','DWord')){throw 'An existing setting has an unsupported type; preserved.'}
  if($value.base -eq 'windows-11-file-explorer-styler' -and $value.name -like 'controlStyles*' -and $before.exists -and -not(Test-PresetEntryEqual $before $after)){throw 'Explorer style slots are occupied by different custom values; preserved. Apply the two style rules manually.'}
  if(-not(Test-PresetEntryEqual $before $after)){$plan+=@{base=$value.base;id=$mod.id;area=$value.area;name=$value.name;before=$before;after=$after}}
 }
 return $plan
}
function Invoke-PresetTransaction($Plan,[switch]$Reverse){
 $done=@()
 try{
  foreach($entry in $Plan){
   $path=Get-PresetValuePath $entry.id $entry.area
   $expected=if($Reverse){$entry.after}else{$entry.before};$target=if($Reverse){$entry.before}else{$entry.after}
   if(-not(Test-PresetEntryEqual (Get-PresetRegistryEntry $path $entry.name) $expected)){throw 'A setting changed after preflight; no newer value was overwritten.'}
   $done+=,$entry
   Set-PresetRegistryEntry $path $entry.name $target
   if(-not(Test-PresetEntryEqual (Get-PresetRegistryEntry $path $entry.name) $target)){throw 'Preset readback verification failed.'}
  }
 }catch{
  $failure=$_;$rollbackFailed=$false
  [array]::Reverse($done)
  foreach($entry in $done){try{
   $path=Get-PresetValuePath $entry.id $entry.area;$current=Get-PresetRegistryEntry $path $entry.name
   if(-not(Test-PresetEntryEqual $current $entry.before) -and -not(Test-PresetEntryEqual $current $entry.after)){throw 'A setting changed during rollback.'}
   $target=if($Reverse){$entry.after}else{$entry.before};Set-PresetRegistryEntry $path $entry.name $target
  }catch{$rollbackFailed=$true}}
  if($rollbackFailed){throw 'Preset failed and rollback was incomplete. Keep the saved backup and restore manually.'}
  throw $failure
 }
}
function Assert-PresetBackup($Backup){
 if($Backup.schema -ne 1 -or @($Backup.mods).Count -ne 4){throw 'Unsupported preset backup.'}
 $seen=@()
 foreach($mod in $Backup.mods){
  if(-not $script:PresetVersions.ContainsKey($mod.base) -or $mod.base -cin $seen -or $mod.id -cnotmatch ('^local@'+[regex]::Escape($mod.base)+'(?:-[0-9]+)?$') -or $mod.version -cne $script:PresetVersions[$mod.base] -or $mod.library -notmatch '^[^\\/]+\.dll$'){throw 'Invalid preset backup identity.'};$seen+=$mod.base
 }
 $entries=@()
 foreach($entry in $Backup.plan){
  $mod=@($Backup.mods | Where-Object base -CEQ $entry.base)[0]
  if(-not $mod -or $entry.id -cne $mod.id){throw 'Invalid preset backup target.'}
  Assert-PresetValue $entry.base $entry.area $entry.name $entry.after.value
  if(-not $entry.after.exists -or $entry.after.kind -cnotin @('String','DWord')){throw 'Invalid preset backup value.'}
  if($entry.before.exists -and $entry.before.kind -cnotin @('String','DWord')){throw 'Unsupported original setting type.'}
  foreach($state in @($entry.before,$entry.after)){
   if(-not($state.exists -is [bool])){throw 'Invalid preset backup presence flag.'}
   if($state.exists -and (($state.kind -ceq 'String' -and -not($state.value -is [string])) -or ($state.kind -ceq 'DWord' -and -not(($state.value -is [int] -or $state.value -is [long]) -and $state.value -ge [int]::MinValue -and $state.value -le [uint32]::MaxValue)))){throw 'Invalid preset backup value type.'}
  }
  $expectedKind=if($entry.after.value -is [string]){'String'}else{'DWord'}
  if($entry.after.kind -cne $expectedKind){throw 'Invalid applied setting type.'}
  $identity=$entry.id+'|'+$entry.area+'|'+$entry.name
  if($identity -cin $entries){throw 'Duplicate preset backup entry.'};$entries+=$identity
 }
}
function Assert-PresetModIdentity($Mods){foreach($mod in $Mods){$path=Get-PresetModPath $mod.id;$version=Get-PresetRegistryEntry $path 'Version';$library=Get-PresetRegistryEntry $path 'LibraryFileName';if(-not $version.exists -or $version.value -cne $mod.version -or -not $library.exists -or $library.value -cne $mod.library){throw 'A compiled mod changed since this backup; preserved.'}}}
function Invoke-PresetMain {
 if($Apply -and $Restore){throw 'Choose Apply or Restore, not both.'}
 if($env:OS -ne 'Windows_NT' -or -not [Environment]::Is64BitProcess){throw 'Use 64-bit PowerShell on Windows with a standard Windhawk installation.'}
 if($Apply -or $Restore){if(-not([Security.Principal.WindowsPrincipal]::new([Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator))){throw 'Run 64-bit PowerShell as administrator to apply or restore.'}}
 $backupRoot=Join-Path $env:LOCALAPPDATA 'WindhawkGlassDesk\Backups'
 if($Restore){
  $file=[IO.Path]::GetFullPath($Restore);$parent=[IO.Path]::GetDirectoryName($file)
  if($parent -ine [IO.Path]::GetFullPath($backupRoot) -or [IO.Path]::GetFileName($file) -notmatch '^preset-[a-f0-9]{32}\.json$' -or -not(Test-Path -LiteralPath $file -PathType Leaf)){throw 'Choose a preset backup from the local user backup directory.'}
  $backup=Get-Content -LiteralPath $file -Raw | ConvertFrom-Json
  Assert-PresetBackup $backup;Assert-PresetModIdentity $backup.mods
  Invoke-PresetTransaction @($backup.plan) -Reverse
  Write-Output 'Original selected settings restored. Restart Windhawk when convenient to refresh cached panel settings.'
 }else{
  $preset=Get-Content (Join-Path $PSScriptRoot '..\presets\appearance.json') -Raw | ConvertFrom-Json
  $values=@(Get-PresetValues $preset);$mods=@(Resolve-PresetMods);$plan=@(Get-PresetPlan $mods $values)
  Write-Output "Preset has $($plan.Count) setting changes across four local mods."
  if(-not $Apply){Write-Output 'Preview only; nothing changed. Use -Apply after reviewing the preset and disabling catalog counterparts.';return}
  if(-not $plan.Count){Write-Output 'Preset values are already applied.';return}
  New-Item -ItemType Directory -Path $backupRoot -Force | Out-Null
  $file=Join-Path $backupRoot ('preset-'+[guid]::NewGuid().ToString('N')+'.json')
  $backup=@{schema=1;mods=$mods;plan=$plan}
  Assert-PresetBackup $backup
  $backup | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $file -Encoding UTF8
  Invoke-PresetTransaction $plan
  Write-Output "Preset applied; backup saved to $file"
  Write-Output 'Restart Windhawk when convenient to refresh cached panel settings. No processes were restarted.'
 }
}
if($MyInvocation.InvocationName -ne '.') { Invoke-PresetMain }
