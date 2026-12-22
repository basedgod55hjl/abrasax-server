# worker.ps1 -- one of N detached scan workers. Deterministic, no LLM.
# Emits one JSON record per file to <OutDir>\wNN.jsonl, then wNN.done
param(
    [int]$Index,
    [string]$BucketFile,
    [string]$OutDir
)
$ErrorActionPreference = 'SilentlyContinue'
try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch {}

function Get-LongPath([string]$p) { if ($p.StartsWith('\\?\')) { $p } else { '\\?\' + $p } }

function FileSha([string]$path) {
    try {
        $fs = [IO.File]::Open((Get-LongPath $path), [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite)
        try { $h = [Security.Cryptography.SHA256]::Create().ComputeHash($fs) } finally { $fs.Dispose() }
        return ([BitConverter]::ToString($h)).Replace('-', '').ToLower()
    } catch { return $null }
}

$out  = Join-Path $OutDir ('w{0:d2}.jsonl' -f $Index)
$done = Join-Path $OutDir ('w{0:d2}.done'  -f $Index)
$pidf = Join-Path $OutDir ('w{0:d2}.pid'   -f $Index)
$PID | Set-Content -LiteralPath $pidf -Encoding ASCII

$sw = New-Object IO.StreamWriter($out, $false, (New-Object Text.UTF8Encoding($false)))
$count = 0
$errs  = 0

$roots = Get-Content -LiteralPath $BucketFile -Encoding UTF8

foreach ($root in $roots) {
    if ([string]::IsNullOrWhiteSpace($root)) { continue }
    $files = @()
    if (Test-Path -LiteralPath $root -PathType Container) {
        $files = Get-ChildItem -LiteralPath $root -Recurse -File -Force -ErrorAction SilentlyContinue
    } elseif (Test-Path -LiteralPath $root -PathType Leaf) {
        $files = Get-Item -LiteralPath $root -Force -ErrorAction SilentlyContinue
    }
    foreach ($f in $files) {
        if ($null -eq $f) { continue }
        $h = FileSha $f.FullName
        if ($null -eq $h) { $errs++ }
        $rec = [ordered]@{
            i  = $Index
            p  = $f.FullName
            n  = $f.Name
            s  = [int64]$f.Length
            e  = $f.Extension.ToLower()
            m  = $f.LastWriteTimeUtc.ToString('o')
            h  = $h
            td = $f.Name.EndsWith('.')
            z  = ($f.Length -eq 0)
            ro = [bool]($f.Attributes -band [IO.FileAttributes]::ReadOnly)
            hid= [bool]($f.Attributes -band [IO.FileAttributes]::Hidden)
        }
        $sw.WriteLine(($rec | ConvertTo-Json -Compress))
        $count++
    }
}
$sw.Flush(); $sw.Close()
"count=$count errors=$errs root_count=$($roots.Count)" | Set-Content -LiteralPath $done -Encoding ASCII
