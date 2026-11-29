param([Parameter(Mandatory=$true, Position=0)][string] $InputPath)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
function Number-Field {
    param($Value, [string] $Field, [double] $Min, [double] $Max, [switch] $Whole)
    if ($Value -isnot [int] -and $Value -isnot [long] -and
        $Value -isnot [double] -and $Value -isnot [decimal]) {
        throw "$Field must be a number."
    }
    $n = [double] $Value
    if (-not [double]::IsFinite($n) -or $n -lt $Min -or $n -gt $Max) {
        throw "$Field must be between $Min and $Max."
    }
    if ($Whole -and $n -ne [math]::Truncate($n)) {
        throw "$Field must be a whole number."
    }
    return $n
}

function Read-List {
    param($Value, [string] $Field, [int] $Min, [int] $Max)
    if ($Value -isnot [System.Collections.IList] -or $Value.Count -lt $Min -or $Value.Count -gt $Max) {
        throw "$Field must be an array with $Min to $Max entries."
    }
    return ,$Value
}

function Read-Record {
    param($Value, [string] $Field, [string[]] $Keys)
    if ($Value -isnot [System.Collections.IDictionary]) {
        throw "$Field must be a JSON object."
    }
    foreach ($key in $Keys) {
        if (-not $Value.Contains($key)) {
            throw "$Field must include '$key'."
        }
    }
}

function Invoke-Analysis {
    param($Payload)
    Read-Record $Payload 'Input' @('pages', 'signature_pages')
    $pages = [int] (Number-Field $Payload.pages 'pages' 1 5000 -Whole)
    $capacity = [int] (Number-Field $Payload.signature_pages 'signature_pages' 4 64 -Whole)
    if ($capacity % 4 -ne 0) {
        throw 'signature_pages must be a multiple of four.'
    }
    $groups = [System.Collections.Generic.List[object]]::new()
    $blanks = 0
    $totalSheets = 0
    for ($start = 1; $start -le $pages; $start += $capacity) {
        $content = [math]::Min($capacity, $pages - $start + 1)
        $slots = 4 * [int] [math]::Ceiling($content / 4)
        $end = $start + $slots - 1
        $sheets = [System.Collections.Generic.List[object]]::new()
        for ($offset = 0; $offset -lt $slots / 2; $offset += 2) {
            $front = @(
                $(if ($end - $offset -le $pages) { $end - $offset } else { $null })
                $(if ($start + $offset -le $pages) { $start + $offset } else { $null })
            )
            $back = @(
                $(if ($start + $offset + 1 -le $pages) { $start + $offset + 1 } else { $null })
                $(if ($end - $offset - 1 -le $pages) { $end - $offset - 1 } else { $null })
            )
            $sheets.Add([ordered]@{
                sheet = $sheets.Count + 1
                front_left_right = $front
                back_left_right = $back
            })
        }
        $blanks += $slots - $content
        $totalSheets += $sheets.Count
        $groups.Add([ordered]@{
            signature = $groups.Count + 1
            content_first = $start
            content_last = $start + $content - 1
            blank_slots = $slots - $content
            sheets_outside_to_inside = $sheets.ToArray()
        })
    }
    return [ordered]@{
        content_pages = $pages
        signature_count = $groups.Count
        sheet_count = $totalSheets
        blank_pages = $blanks
        signatures = $groups.ToArray()
    }
}

try {
    $payload = Get-Content -LiteralPath $InputPath -Raw | ConvertFrom-Json -AsHashtable
    if ($payload -isnot [System.Collections.IDictionary]) { throw 'Input must be a JSON object' }
    Invoke-Analysis $payload | ConvertTo-Json -Depth 30 -Compress
} catch {
    [Console]::Error.WriteLine($_.Exception.Message)
    exit 2
}
