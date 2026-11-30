$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot '..\scripts\apply-preset.ps1')

# Registry functions are replaced before any plan or transaction runs.
$script:store=@{}
$script:modNames=@()
$script:writes=0
$script:failAt=0
function Get-PresetModNames { return $script:modNames }
function Get-PresetRegistryEntry([string]$Path,[string]$Name){
 $key=$Path+'|'+$Name
 if($script:store.ContainsKey($key)){return $script:store[$key]}
 return @{exists=$false;kind=$null;value=$null}
}
function Set-PresetRegistryEntry([string]$Path,[string]$Name,$Entry){
 $script:writes++
 $key=$Path+'|'+$Name
 if($Entry.exists){$script:store[$key]=@{exists=$true;kind=$Entry.kind;value=$Entry.value}}else{$script:store.Remove($key)}
 if($script:failAt -and $script:writes -eq $script:failAt){$script:failAt=0;throw 'Injected write failure.'}
}
function Assert([bool]$Condition,[string]$Message){if(-not $Condition){throw "Assertion failed: $Message"}}
function Reject([scriptblock]$Action,[string]$Message){$threw=$false;try{& $Action | Out-Null}catch{$threw=$true};Assert $threw $Message}
function Reset-Fixture {
 $script:store=@{};$script:modNames=@();$script:writes=0;$script:failAt=0
 foreach($base in $script:PresetVersions.Keys){
  $id='local@'+$base;$script:modNames+=$id
  $path=Get-PresetModPath $id
  $script:store[$path+'|Version']=@{exists=$true;kind='String';value=$script:PresetVersions[$base]}
  $script:store[$path+'|LibraryFileName']=@{exists=$true;kind='String';value=$base+'.dll'}
 }
}

$preset=Get-Content (Join-Path $PSScriptRoot '..\presets\appearance.json') -Raw | ConvertFrom-Json
$values=@(Get-PresetValues $preset)
Assert ($values.Count -gt 40) 'Expected curated settings were loaded.'
Reset-Fixture
$mods=@(Resolve-PresetMods)
$plan=@(Get-PresetPlan $mods $values)
Assert ($mods.Count -eq 4 -and $plan.Count -eq $values.Count) 'Four local mods resolve and produce a plan.'
$beforeCount=$script:store.Count
$script:Apply=$false;$script:Restore=$null
$preview=Invoke-PresetMain | Out-String
Assert ($preview.Contains('Preview only') -and $script:writes -eq 0 -and $script:store.Count -eq $beforeCount) 'Default execution writes no registry values.'
Assert ($preview -notmatch 'sample-private-value') 'Preview does not report existing values.'

Reject {Assert-PresetValue 'mac-island-dock' 'Settings' 'unknown' 1} 'Unknown key rejected.'
Reject {Assert-PresetValue 'mac-island-dock' 'Settings' 'dock.iconSize' 10001} 'Unbounded integer rejected.'
Reject {Assert-PresetValue 'mac-island-dock' 'LocalStorage' 'controls' 'arbitrary-command'} 'Unknown controls rejected.'
Reject {Assert-PresetValue 'mac-island-dock' 'LocalStorage' 'controls' 1} 'String setting cannot be changed into an integer.'
Reject {Assert-PresetValue 'mac-island-dock' 'LocalStorage' 'islandPet' 5000} 'Boolean setting range is enforced.'
Reject {Assert-PresetValue 'mac-island-dock' 'LocalStorage' 'islandOrder' 'invalid'} 'Malformed group order rejected.'
$bad=$preset | ConvertTo-Json -Depth 10 | ConvertFrom-Json
$bad.'mac-island-dock'.windhawkSettings.PSObject.Properties.Remove('dock.iconSize')
Reject {Get-PresetValues $bad} 'Missing setting rejected.'

Reset-Fixture
$script:modNames+='local@mac-island-dock-2'
Reject {Resolve-PresetMods} 'Ambiguous local imports rejected.'
Reset-Fixture
$script:modNames+='mac-island-dock'
Reject {Resolve-PresetMods} 'Enabled catalog counterpart rejected.'
$script:store[(Get-PresetModPath 'mac-island-dock')+'|Disabled']=@{exists=$true;kind='DWord';value=1}
Assert (@(Resolve-PresetMods).Count -eq 4) 'Disabled catalog counterpart is accepted.'
Reset-Fixture
$script:store[(Get-PresetModPath 'local@mac-island-dock')+'|Version']=@{exists=$true;kind='String';value='999.0'}
Reject {Resolve-PresetMods} 'Mismatched mod version rejected.'

Reset-Fixture
$mods=@(Resolve-PresetMods)
$path=Get-PresetValuePath 'local@windows-11-file-explorer-styler' 'Settings'
$script:store[$path+'|controlStyles[0].target']=@{exists=$true;kind='String';value='Existing custom target'}
Reject {Get-PresetPlan $mods $values} 'Existing custom Explorer slot preserved.'
Assert ($script:writes -eq 0) 'Failed preflight writes nothing.'

Reset-Fixture
$mods=@(Resolve-PresetMods);$plan=@(Get-PresetPlan $mods $values)
$backup=@{schema=1;mods=$mods;plan=$plan}
Assert-PresetBackup ($backup | ConvertTo-Json -Depth 10 | ConvertFrom-Json)
$forged=$backup | ConvertTo-Json -Depth 10 | ConvertFrom-Json
$forged.plan[0].id='different-mod'
Reject {Assert-PresetBackup $forged} 'Forged backup target rejected.'
$forged=$backup | ConvertTo-Json -Depth 10 | ConvertFrom-Json
$forged.plan[0].after.kind='Binary'
Reject {Assert-PresetBackup $forged} 'Forged registry type rejected.'
$script:failAt=2
$beforeCount=$script:store.Count
Reject {Invoke-PresetTransaction $plan} 'Injected partial write fails the transaction.'
Assert ($script:store.Count -eq $beforeCount) 'Partial writes are rolled back, including a failed write that mutated state.'
foreach($entry in $plan){Assert (-not (Get-PresetRegistryEntry (Get-PresetValuePath $entry.id $entry.area) $entry.name).exists) 'No preset setting remained after rollback.'}

Invoke-PresetTransaction $plan
Assert (@(Get-PresetPlan $mods $values).Count -eq 0) 'Successful apply is idempotent.'
$entry=$plan[0];$path=Get-PresetValuePath $entry.id $entry.area
$script:store[$path+'|'+$entry.name]=@{exists=$true;kind='String';value='newer-user-choice'}
$writesBefore=$script:writes
Reject {Invoke-PresetTransaction $plan -Reverse} 'Restore refuses a setting changed after apply.'
Assert ($script:writes -eq $writesBefore) 'Restore preflight preserves the newer setting.'
Set-PresetRegistryEntry $path $entry.name $entry.after
Invoke-PresetTransaction $plan -Reverse
foreach($entry in $plan){Assert (-not (Get-PresetRegistryEntry (Get-PresetValuePath $entry.id $entry.area) $entry.name).exists) 'Restore removes originally absent values.'}

Write-Output 'Preset isolation tests passed: no real registry access, validation, preview, conflict guards, rollback and restore.'
