function Get-PackageClientConfig([string]$Path) {
    # 弹幕接口是运行时可选功能；当前 AppEnv 也不编译这些键。
    # 只有 TMDB 主 Key 是发布包必需项，缺失时直接终止打包。
    $keys = @('DASHU_TMDB_API_KEY')
    $optionalKeys = @(
        'DASHU_TMDB_PUBLIC_API_KEY_ONE',
        'DASHU_TMDB_PUBLIC_API_KEY_TWO',
        'DASHU_DANMAKU_URL',
        'DASHU_DANMAKU_TOKEN',
        'DASHU_DANMAKU_SECONDARY_URL',
        'DASHU_DANMAKU_BACKUP_TWO_URL',
        'DASHU_DANMAKU_BACKUP_THREE_URL',
        'DASHU_DANMAKU_BACKUP_FOUR_URL'
    )
    if (!(Test-Path -LiteralPath $Path -PathType Leaf)) { throw 'Missing client build configuration file.' }
    $values = @{}
    foreach ($line in [IO.File]::ReadAllLines($Path)) {
        if ($line -notmatch '^\s*([A-Z_]+)\s*=\s*(.*?)\s*$') { continue }
        $key, $raw = $Matches[1], $Matches[2]
        if ($key -cnotin $keys -and $key -cnotin $optionalKeys) { continue }
        if ($values.ContainsKey($key)) { throw "Duplicate client configuration: $key" }
        if ($raw -match '^(["''])(.*?)\1\s*(?:#.*)?$') { $values[$key] = $Matches[2] }
        elseif ($raw -match '^["'']') { throw "Invalid client configuration: $key" }
        else { $values[$key] = $raw.Split('#')[0].Trim() }
    }
    foreach ($key in $keys) {
        if ([string]::IsNullOrWhiteSpace($values[$key])) { throw "Missing client configuration: $key" }
    }
    if ($values.DASHU_TMDB_API_KEY -notmatch '^[0-9a-f]{32}$') { throw 'Invalid client configuration: DASHU_TMDB_API_KEY' }
    foreach ($key in $optionalKeys) {
        if ([string]::IsNullOrWhiteSpace($values[$key])) { $values.Remove($key) }
    }
    foreach ($key in @('DASHU_TMDB_PUBLIC_API_KEY_ONE', 'DASHU_TMDB_PUBLIC_API_KEY_TWO')) {
        if ($values.ContainsKey($key) -and $values[$key] -notmatch '^[0-9a-f]{32}$') {
            throw "Invalid client configuration: $key"
        }
    }
    return $values
}

function Assert-PackageClientConfig([hashtable]$Config, [string]$AotPath) {
    $latin = [Text.Encoding]::GetEncoding(28591)
    $binary = $latin.GetString([IO.File]::ReadAllBytes($AotPath))

    # 只校验当前确实通过 AppEnv 编译进 AOT 快照的配置。弹幕等可选构建参数
    # 即使写入 app.env，也不会被 Dart 引用；不能要求它们出现在 app.so 中。
    $compiledKeys = @(
        'DASHU_TMDB_API_KEY',
        'DASHU_TMDB_PUBLIC_API_KEY_ONE',
        'DASHU_TMDB_PUBLIC_API_KEY_TWO'
    )
    foreach ($key in $compiledKeys) {
        if (-not $Config.ContainsKey($key) -or [string]::IsNullOrEmpty($Config[$key])) { continue }
        $found = $false
        foreach ($encoding in @([Text.Encoding]::UTF8, [Text.Encoding]::Unicode)) {
            $needle = $latin.GetString($encoding.GetBytes($Config[$key]))
            if ($binary.IndexOf($needle, [StringComparison]::Ordinal) -ge 0) { $found = $true; break }
        }
        if (!$found) { throw "Compiled client configuration missing or stale: $key" }
    }
}
