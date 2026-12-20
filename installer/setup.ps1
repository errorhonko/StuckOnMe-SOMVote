param(
    [ValidateSet('Install','Uninstall','Manual','Locate')][string]$Action='Install',
    [string]$GamePath,
    [string]$Address
)
$ErrorActionPreference='Stop'
$exe='StuckOnMe-Win64-Shipping.exe'
function Find-VoteGame([string]$folder) {
    if(!$folder){return}
    $folder=$folder.Trim().Trim('"')
    foreach($suffix in @('','StuckOnMe\Binaries\Win64','Binaries\Win64')){
        $candidate=[IO.Path]::Combine($folder,$suffix)
        if([IO.File]::Exists([IO.Path]::Combine($candidate,$exe))){
            return (Get-Item -LiteralPath $candidate).FullName.TrimEnd('\')
        }
    }
}
function Find-VoteLibrary {
    $roots=@()
    foreach($reg in @('HKCU:\Software\Valve\Steam','HKLM:\SOFTWARE\WOW6432Node\Valve\Steam','HKLM:\SOFTWARE\Valve\Steam')){
        $data=Get-ItemProperty -LiteralPath $reg -ErrorAction SilentlyContinue
        $roots+=@($data.SteamPath,$data.InstallPath)
    }
    foreach($d in [IO.DriveInfo]::GetDrives()){
        if($d.DriveType -eq 'Fixed' -and $d.IsReady){
            foreach($f in @('SteamLibrary','Steam','Program Files (x86)\Steam','Program Files\Steam','Apps\Steam','Games\Steam')){
                $roots+=[IO.Path]::Combine($d.Name,$f)
            }
        }
    }
    foreach($base in @($roots | Where-Object {$_} | Select-Object -Unique)){
        $vdf=Join-Path $base 'steamapps\libraryfolders.vdf'
        if([IO.File]::Exists($vdf)){
            foreach($m in [regex]::Matches([IO.File]::ReadAllText($vdf),'"path"\s+"([^"]+)"')){
                $roots+=$m.Groups[1].Value.Replace('\\','\')
            }
        }
    }
    foreach($base in ($roots | Where-Object {$_} | Select-Object -Unique)){
        $manifest=Join-Path $base 'steamapps\appmanifest_5589670.acf'
        $name='Stuck On Me'
        if([IO.File]::Exists($manifest) -and [IO.File]::ReadAllText($manifest) -match '"installdir"\s+"([^"\\/:\r\n]+)"'){
            $name=$Matches[1]
        }
        $dir=Find-VoteGame (Join-Path $base "steamapps\common\$name")
        if($dir){return $dir}
    }
}
function Test-VoteIP([string]$s){
    if($s -notmatch '^(0|[1-9][0-9]{0,2})(\.(0|[1-9][0-9]{0,2})){3}$'){return $false}
    $ip=$null
    if(![Net.IPAddress]::TryParse($s,[ref]$ip)){return $false}
    $a=$ip.GetAddressBytes()
    return ($a[0] -in 10,25 -or ($a[0] -eq 192 -and $a[1] -eq 168) -or
        ($a[0] -eq 100 -and $a[1] -ge 64 -and $a[1] -le 127) -or
        ($a[0] -eq 172 -and $a[1] -ge 16 -and $a[1] -le 31) -or
        ($a[0] -eq 169 -and $a[1] -eq 254))
}
function Get-VoteTarget([string]$rel){
    $p=[IO.Path]::GetFullPath((Join-Path $bin $rel))
    if(!$p.StartsWith("$bin\",[StringComparison]::OrdinalIgnoreCase)){throw "路径异常 $rel"}
    for($q=$p;$q -ne $bin;$q=[IO.Path]::GetDirectoryName($q)){
        if((Test-Path -LiteralPath $q) -and ((Get-Item -Force -LiteralPath $q).Attributes -band [IO.FileAttributes]::ReparsePoint)){
            throw "遇到链接，已停止以保护原文件 $q"
        }
    }
    return $p
}
function Write-VoteFile([string]$rel,[byte[]]$bytes){
    $p=Get-VoteTarget $rel
    if([IO.File]::Exists($p)){
        $old=[IO.File]::ReadAllBytes($p)
        if($null -ne $bytes -and [Convert]::ToBase64String($old) -ceq [Convert]::ToBase64String($bytes)){return}
        $backup=Get-VoteTarget "$backupDir\$rel"
        [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($backup))
        if(![IO.File]::Exists($backup)){
            [IO.File]::Copy($p,$backup,$false)
            $undo.Add(@($p,$backup))
        }
    }else{
        if($null -eq $bytes){return}
        [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($p))
        $undo.Add(@($p,$null))
    }
    if($null -eq $bytes){[IO.File]::Delete($p)}
    else{[IO.File]::WriteAllBytes($p,$bytes)}
}
function Get-VoteText([string]$p){
    if(![IO.File]::Exists($p)){return ''}
    $bytes=[IO.File]::ReadAllBytes($p)
    if($bytes -contains 0){throw "文件不是单字节或 UTF-8 文本，未改动 $p"}
    return $raw.GetString($bytes)
}
function Set-VoteList([bool]$enabled){
    # Byte-preserving replacement for both legacy Chinese encodings and UTF-8.
    $original=Get-VoteText (Get-VoteTarget $list)
    $bom='';$text=$original
    if($text.StartsWith($signature,[StringComparison]::Ordinal)){$bom=$signature;$text=$text.Substring(3)}
    $pattern='(?im)^[ \t]*SOMVote[ \t]*:[^\r\n]*(?:\r?\n|$)'
    $text=[regex]::Replace($text,$pattern,'')
    if($enabled){
        if($text -and !$text.EndsWith("$lf")){$text+=$newline}
        $text+="SOMVote : 1$newline"
    }
    if(($bom+$text) -cne $original){Write-VoteFile $list ($raw.GetBytes($bom+$text))}
}
$undo=New-Object 'System.Collections.Generic.List[object]'
try{
    Write-Host 'SOMVote v0.3  |  Stuck On Me 投票' -ForegroundColor Cyan
    if($GamePath){$bin=Find-VoteGame $GamePath}
    else{
        $bin=Find-VoteLibrary
        if(!$bin -and $Action -ne 'Locate'){$bin=Find-VoteGame (Read-Host '未自动找到游戏。请粘贴 Steam「浏览本地文件」打开的游戏目录')}
    }
    if(!$bin){throw '未找到 Stuck On Me 正式版，请检查游戏路径。'}
    Write-Host $bin
    if($Action -eq 'Locate'){exit 0}
    if(Get-Process -Name 'StuckOnMe','StuckOnMe-Win64-Shipping' -ErrorAction SilentlyContinue){throw '请先退出 Stuck On Me 再运行。'}
    $src=Join-Path $PSScriptRoot 'Win64'
    $fresh=$false
    if([IO.Path]::GetFullPath($src) -eq $bin){throw '请先解压到独立目录，不要直接解压至游戏目录。'}
    $raw=[Text.Encoding]::GetEncoding(28591)
    $signature=$raw.GetString([byte[]](239,187,191))
    $lf=[char]10;$newline=([string][char]13)+$lf
    $backupDir='SOMVote-backups\'+[guid]::NewGuid().ToString('N')
    $loader=@('dwmapi.dll','ue4ss\UE4SS.dll','ue4ss\UE4SS-settings.ini','ue4ss\LICENSE')
    $base='ue4ss\Mods\SOMVote'
    $scripts="$base\Scripts"
    $list='ue4ss\Mods\mods.txt'
    $marker="$base\.somvote-owned-loader"
    $ini="$scripts\SOMVote.ini"
    $files=@('main.lua','view.lua','SOMVoteLAN.dll')+@(1..6 | ForEach-Object {"art\$_.png"})
    $payload=@($files | ForEach-Object {"$scripts\$_"})
    $known=[IO.File]::Exists((Get-VoteTarget "$scripts\SOMVoteLAN.dll"))
    $own=[IO.File]::Exists((Get-VoteTarget $marker))
    $proxy=Get-VoteTarget 'dwmapi.dll'
    $ue=Get-VoteTarget 'ue4ss'
    $core=Get-VoteTarget 'ue4ss\UE4SS.dll'
    if($Action -eq 'Uninstall'){
        if(!$known){Write-Host '未检测到此版本的 SOMVote，无需卸载。';exit 0}
        Set-VoteList $false
        foreach($f in ($payload+@($ini,$marker))){Write-VoteFile $f $null}
        foreach($dir in @("$scripts\art",$scripts,$base)){
            $p=Get-VoteTarget $dir
            if([IO.Directory]::Exists($p) -and ![IO.Directory]::GetFileSystemEntries($p).Length){[IO.Directory]::Delete($p,$false)}
        }
        $shared=@(Get-ChildItem -LiteralPath (Get-VoteTarget 'ue4ss\Mods') -Force | Where-Object {$_.Name -ne 'mods.txt'})
        $clean=$own -and !$shared.Count -and !(Get-VoteText (Get-VoteTarget $list)).Trim()
        foreach($f in $loader){
            $a=Get-VoteTarget $f;$b=Join-Path $src $f
            if(![IO.File]::Exists($a) -or ![IO.File]::Exists($b) -or (Get-FileHash -LiteralPath $a).Hash -ne (Get-FileHash -LiteralPath $b).Hash){$clean=$false}
        }
        if($clean){
            foreach($f in ($loader+@($list))){Write-VoteFile $f $null}
            foreach($dir in @('ue4ss\Mods','ue4ss')){
                $p=Get-VoteTarget $dir
                if(![IO.Directory]::GetFileSystemEntries($p).Length){[IO.Directory]::Delete($p,$false)}
            }
        }else{Write-Host '已保留原有或共享的 UE4SS。'}
        Write-Host '投票 Mod 已卸载。' -ForegroundColor Green
    }else{
        if($Action -eq 'Manual'){
            if(!$known){throw '请先运行一键安装。'}
            if(!$PSBoundParameters.ContainsKey('Address')){$Address=(Read-Host '输入房主局域网 IPv4，或直接回车恢复自动发现').Trim()}
            if($Address -and !(Test-VoteIP $Address)){throw '请输入支持的局域网 IPv4，不能带端口，或留空恢复自动发现。'}
        }else{
            $Address=''
            foreach($f in ($loader+$payload+@($ini))){
                if(![IO.File]::Exists((Join-Path $src $f))){throw "安装包缺少 $f，请先完整解压。"}
            }
            if(!$known -and [IO.Directory]::Exists((Get-VoteTarget $base)) -and [IO.Directory]::GetFileSystemEntries((Get-VoteTarget $base)).Length){
                throw '发现未知的同名 Mods\SOMVote 目录，请先检查，未覆盖。'
            }
            $fresh=![IO.File]::Exists($proxy) -and ![IO.Directory]::Exists($ue)
            if(!$fresh){
                if(![IO.File]::Exists($core) -or ![IO.File]::Exists($proxy) -or
                    (Get-FileHash -LiteralPath $core).Hash -ne (Get-FileHash -LiteralPath (Join-Path $src 'ue4ss\UE4SS.dll')).Hash -or
                    (Get-FileHash -LiteralPath $proxy).Hash -ne (Get-FileHash -LiteralPath (Join-Path $src 'dwmapi.dll')).Hash){
                    throw '已有不同的加载器或 UE4SS 版本，未覆盖。请按安装说明手动合并。'
                }
            }
            foreach($f in $payload){Write-VoteFile $f ([IO.File]::ReadAllBytes((Join-Path $src $f)))}
            Set-VoteList $true
            if($fresh){
                Write-VoteFile $marker ($raw.GetBytes('SOMVote v0.3'))
                foreach($f in $loader[1..3]){Write-VoteFile $f ([IO.File]::ReadAllBytes((Join-Path $src $f)))}
            }
        }
        $cfg=Get-VoteText (Get-VoteTarget $ini)
        if(!$cfg){$cfg=Get-VoteText (Join-Path $src $ini)}
        if($cfg -notmatch '(?im)^[ \t]*HostIP[ \t]*='){throw '配置缺少 HostIP 项，未改动原文件。'}
        $cfg=[regex]::Replace($cfg,'(?im)^[ \t]*HostIP[ \t]*=[^\r\n]*',"HostIP=$Address")
        Write-VoteFile $ini ($raw.GetBytes($cfg))
        if($fresh){Write-VoteFile 'dwmapi.dll' ([IO.File]::ReadAllBytes((Join-Path $src 'dwmapi.dll')))}
        if($Address){Write-Host "已指定房主 $Address" -ForegroundColor Green}
        else{Write-Host '完成！自动识别房主，同一局域网无需输入 IP。' -ForegroundColor Green}
        Write-Host '启动游戏，在主菜单按 F8 预览；对局中 Y 是，N 否。'
    }
    if(Test-Path -LiteralPath (Join-Path $bin $backupDir)){Write-Host "变动前的文件已备份到 $bin\$backupDir"}
    exit 0
}catch{
    $msg=$_.Exception.Message
    for($i=$undo.Count-1;$i -ge 0;$i--){
        $item=$undo[$i]
        try{
            if($item[1]){
                [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($item[0]))
                [IO.File]::Copy($item[1],$item[0],$true)
            }else{[IO.File]::Delete($item[0])}
        }catch{Write-Warning "无法自动回滚，请检查 $($item[0])"}
    }
    Write-Host "未完成：$msg" -ForegroundColor Red
    exit 1
}
