param([Parameter(Mandatory=$true, Position=0)][string] $InputPath)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
function Invoke-Analysis($data) {
    if ($data.pages -isnot [long] -or $data.pages -lt 1 -or $data.pages -gt 10000 -or $data.sections -isnot [array]) { throw 'Document must have 1 to 10,000 pages and a section list' }
    $index = @{}
    $titles = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    foreach ($section in $data.sections) {
        if ($section.title -isnot [string] -or [string]::IsNullOrWhiteSpace($section.title) -or !$titles.Add($section.title) -or $section.span -isnot [string]) { throw 'Each section needs a unique title and span' }
        $sectionPages = [System.Collections.Generic.HashSet[int]]::new()
        foreach ($range in ($section.span -split ',')) {
            if ($range -notmatch '^\s*([0-9]+)(?:\s*-\s*([0-9]+))?\s*$') { throw "Invalid page range $range" }
            $start = 0
            $end = 0
            if (![int]::TryParse($Matches[1], [ref]$start) -or
                ($Matches.ContainsKey(2) -and ![int]::TryParse($Matches[2], [ref]$end))) {
                throw 'Page range exceeds document bounds'
            }
            if (!$Matches.ContainsKey(2)) { $end = $start }
            if ($start -lt 1 -or $end -gt $data.pages -or $end -lt $start) { throw 'Page range exceeds document bounds' }
            for ($page = $start; $page -le $end; $page++) {
                if (!$sectionPages.Add($page)) { continue }
                if (!$index.ContainsKey($page)) { $index[$page] = [System.Collections.Generic.List[string]]::new() }
                $index[$page].Add($section.title)
            }
        }
    }
    $unassigned = [System.Collections.Generic.List[int]]::new()
    $unassignedRanges = [System.Collections.Generic.List[object]]::new()
    $overlaps = [System.Collections.Generic.List[object]]::new()
    $gapStart = 0
    for ($page = 1; $page -le $data.pages; $page++) {
        if (!$index.ContainsKey($page)) {
            $unassigned.Add($page)
            if (!$gapStart) { $gapStart = $page }
            continue
        }
        if ($gapStart) {
            $unassignedRanges.Add([ordered]@{ firstPage = $gapStart; lastPage = $page - 1 })
            $gapStart = 0
        }
        if ($index[$page].Count -gt 1) { $overlaps.Add(@{page = $page; titles = $index[$page].ToArray()}) }
    }
    if ($gapStart) {
        $unassignedRanges.Add([ordered]@{ firstPage = $gapStart; lastPage = $data.pages })
    }
    [ordered]@{ unassigned = $unassigned.ToArray(); overlaps = $overlaps.ToArray()
        unassignedRanges = $unassignedRanges.ToArray() }
}

try {
    $jsonOptions = @{ AsHashtable = $true; NoEnumerate = $true }
    if ($PSVersionTable.PSVersion -ge [version]'7.5') { $jsonOptions.DateKind = 'String' }
    $payload = Get-Content -LiteralPath $InputPath -Raw | ConvertFrom-Json @jsonOptions
    if ($payload -isnot [System.Collections.IDictionary]) { throw 'Input must be a JSON object' }
    Invoke-Analysis $payload | ConvertTo-Json -Depth 30 -Compress
} catch {
    [Console]::Error.WriteLine($_.Exception.Message)
    exit 2
}
