param(
	[string]$AddInPath,
	[int]$TimeoutSeconds = 300,
	[string[]]$WorkbookNames
)

$ErrorActionPreference = 'Stop'
$workbooks = @(Get-ChildItem -LiteralPath $PSScriptRoot -File |
	Where-Object { $_.Extension -in @('.xlsx', '.xlsm', '.xlsb', '.xls') -and $_.Name -notlike '~$*' } |
	Sort-Object Name)
if ($workbooks.Count -eq 0) { throw "No Excel workbooks found in $PSScriptRoot." }
if ($WorkbookNames) {
	foreach ($name in $WorkbookNames) {
		if ($workbooks.Name -notcontains $name) { throw "Workbook not found in $PSScriptRoot`: $name" }
	}
	$workbooks = @($workbooks | Where-Object { $_.Name -in $WorkbookNames })
}
if ($TimeoutSeconds -le 0) { throw 'TimeoutSeconds must be positive.' }

if ($AddInPath) {
	$addIns = @((Resolve-Path -LiteralPath $AddInPath -ErrorAction Stop).Path)
} else {
	$bin = Join-Path (Split-Path -Parent $PSScriptRoot) 'ProjExcel\bin'
	$addIns = @(Get-ChildItem -LiteralPath $bin -Recurse -File -Filter '*AddIn*-packed.xll' -ErrorAction SilentlyContinue |
		Sort-Object LastWriteTime -Descending |
		Select-Object -ExpandProperty FullName)
}
if ($addIns.Count -eq 0) { throw 'No built ProjExcel XLL found. Build the add-in or specify -AddInPath.' }

$excel = $null
$openBooks = $null
$failures = [System.Collections.Generic.List[string]]::new()
try {
	$excel = New-Object -ComObject Excel.Application
	$excel.Visible = $false
	$excel.DisplayAlerts = $false
	$excel.AskToUpdateLinks = $false
	$excel.AutomationSecurity = 3
	$openBooks = $excel.Workbooks

	$loaded = $false
	foreach ($addIn in $addIns) {
		try {
			if ($excel.RegisterXLL($addIn)) {
				Write-Host "Loaded add-in: $addIn"
				$loaded = $true
				break
			}
		} catch {
			if ($AddInPath) { throw }
		}
	}
	if (-not $loaded) { throw 'Could not load a ProjExcel XLL. Specify a build matching the installed Excel bitness with -AddInPath.' }

	foreach ($file in $workbooks) {
		$book = $null
		try {
			$book = $openBooks.Open($file.FullName, 0, $false)
			if ($book.ReadOnly) { throw 'Workbook opened read-only; close it in other Excel instances before running this script.' }
			Write-Host "Recalculating $($file.Name) ($($book.Worksheets.Count) sheets)..."
			$excel.CalculateFullRebuild()
			$deadline = (Get-Date).AddSeconds($TimeoutSeconds)
			while ($excel.CalculationState -ne 0) {
				if ((Get-Date) -ge $deadline) { throw "Calculation did not finish within $TimeoutSeconds seconds." }
				Start-Sleep -Milliseconds 250
			}
			$book.Save()
			Write-Host "Saved $($file.Name)"
		} catch {
			$failures.Add("$($file.Name): $($_.Exception.Message)")
			Write-Warning $failures[$failures.Count - 1]
		} finally {
			if ($null -ne $book) {
				$book.Close($false)
				[void][Runtime.InteropServices.Marshal]::ReleaseComObject($book)
			}
		}
	}
} finally {
	if ($null -ne $excel) {
		$excel.Quit()
		if ($null -ne $openBooks) { [void][Runtime.InteropServices.Marshal]::ReleaseComObject($openBooks) }
		[void][Runtime.InteropServices.Marshal]::ReleaseComObject($excel)
	}
}
if ($failures.Count -gt 0) { throw "$($failures.Count) workbook(s) could not be recalculated: $($failures -join '; ')" }
