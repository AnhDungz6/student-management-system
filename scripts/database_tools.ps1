# Build SQL batches only from the versioned StudyHub scripts.
$ErrorActionPreference = 'Stop'
$project = Split-Path -Parent $PSScriptRoot

function Invoke-StudyHubSql([string]$Server, [string]$Database, [string]$Sql) {
    $temp = [IO.Path]::GetTempFileName()
    try {
        [IO.File]::WriteAllText($temp, $Sql, [Text.UTF8Encoding]::new($false))
        & sqlcmd -S $Server -E -C -I -d $Database -l 10 -t 90 -b -f 65001 -i $temp
        if ($LASTEXITCODE -ne 0) { throw "SQL failed in $Database." }
    } finally {
        [IO.File]::Delete($temp)
    }
}

function Get-StudyHubSchema([string]$Database, [switch]$Seed, [switch]$SkipSecurity) {
    $scripts = @('02_CreateTables.sql')
    if ($Seed) { $scripts += '03_InsertData.sql' }
    $scripts += '03b_Sections.sql'
    $last = if ($SkipSecurity) { 8 } else { 9 }
    $scripts += 4..$last | ForEach-Object { (Get-Item (Join-Path $project ('sql\{0:00}_*.sql' -f $_))).Name }
    $batches = foreach ($name in $scripts) {
        $file = Get-Item (Join-Path $project "sql\$name")
        $source = [IO.File]::ReadAllText($file.FullName)
        # Skip master and login creation. Existing SQL logins are required.
        $offset = $source.IndexOf('USE StudyHub_HQTCSDL;')
        if ($offset -lt 0) { throw "Missing database header in $file" }
        $source = $source.Substring($offset).Replace('USE StudyHub_HQTCSDL;', "USE [$Database];")
        if ($source -match '(?im)^\s*USE\s+(?!\[)' -or $source -match '(?im)^\s*(CREATE|ALTER|DROP)\s+(DATABASE|LOGIN)\b') {
            throw "Unexpected server-level command in $file"
        }
        $source
    }
    return $batches -join "`nGO`n"
}
