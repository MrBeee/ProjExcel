$ErrorActionPreference = 'Stop'
$xl = [Runtime.InteropServices.Marshal]::GetActiveObject('Excel.Application')
$path = (Resolve-Path 'ExcelTests/TransformDetailsTests.xlsx').Path
$book = $null
foreach ($open in $xl.Workbooks) { if ($open.FullName -eq $path) { $book = $open; break } }
if (-not $book) { $book = $xl.Workbooks.Open($path) }
if (-not $book.Saved) { throw 'Target workbook has unsaved user changes; save or close it before generating tests.' }
if ($book.ReadOnly) { throw 'Target workbook is read-only.' }
$reference = $xl.Workbooks.Add()
try {
	$listSheet = $reference.Worksheets.Item(1)
	$listSheet.Range('A1').Formula2 = '=PE.lst.CoordinateReferenceSystemList(TRUE,FALSE,,"Earth")'
	$listSheet.Range('A1').Calculate()
	$spill = $listSheet.Range('A1#')
	$rows = $listSheet.Range("A2:F$($spill.Rows.Count)").Value2
	$first100 = [System.Collections.Generic.List[string]]::new()
	$poles = [System.Collections.Generic.List[string]]::new()
	for ($i=1; $i -lt $spill.Rows.Count; $i++) {
		if ($rows[$i,3] -eq 'VerticalCrs') { continue }
		$id = "$($rows[$i,1]):$($rows[$i,2])"
		if ($first100.Count -lt 100) { $first100.Add($id) }
		if (("$($rows[$i,5])$($rows[$i,6])").ToUpperInvariant().Contains('POLE')) { $poles.Add($id) }
	}
	if ($first100.Count -ne 100 -or $poles.Count -lt 1) { throw 'Unexpected filtered CRS list.' }
} finally { $reference.Close($false) }
function Header($sheet,$title,$note,$result) {
	$sheet.Range('A1').Value2 = $title
	$sheet.Range('A2').Value2 = $note
	$sheet.Range('F6').Value2 = 'Result'
	$sheet.Range('G6').Formula = $result
	$sheet.Range('A1:L1').Font.Bold = $true
	$sheet.Range('A10:L10').Font.Bold = $true
	$sheet.Range('A10:L10').Interior.Color = 15773696
	$sheet.Range('A:A').ColumnWidth = 19
	$sheet.Range('B:B').ColumnWidth = 22
	$sheet.Range('C:C').ColumnWidth = 25
	$sheet.Range('D:L').ColumnWidth = 24
	$sheet.Range('G6').Interior.Color = 14277081
}
function Headings($sheet,[string[]]$labels) { for ($j=0; $j -lt $labels.Count; $j++) { $sheet.Cells.Item(10,$j+1).Value2 = $labels[$j] } }
$detail = $book.Worksheets.Item('Details_EPSG2964_to_EPSG_4326')
Header $detail 'Details_EPSG2964_to_EPSG_4326' 'Candidate chooser object itself is not returned to Excel; check candidate counts, selected usage area, CRS identity and candidate list for both network settings.' '=AND(K12:K13,COUNTIF(K12:K13,TRUE)=2)'
Headings $detail @('Source CRS','Target CRS','Network','Option token','Expected count','Count','Expected area','Area name','Source name','Target name','Check','Candidate list')
for ($j=0; $j -lt 2; $j++) {
	$r=12+$j; $enabled=$j -eq 1
	$detail.Cells.Item($r,1).Value2 = 'EPSG:2964'
	$detail.Cells.Item($r,2).Value2 = 'EPSG:4326'
	$detail.Cells.Item($r,3).Value2 = [double]$j
	$detail.Cells.Item($r,4).Formula = "=PE.trf.OptionsEx(,C$r)"
	$detail.Cells.Item($r,5).Value2 = [double]$(if($enabled){10}else{8})
	$detail.Cells.Item($r,6).Formula = "=PE.trf.Properties(A$r,B$r,`"Count`",D$r)"
	$detail.Cells.Item($r,7).Value2 = $(if($enabled){'United States (USA) - Alaska including EEZ.'}else{'United States (USA) - Alaska mainland.'})
	$detail.Cells.Item($r,8).Formula = "=PE.trf.UsageAreaProperties(A$r,B$r,`"Name`",D$r)"
	$detail.Cells.Item($r,9).Formula = "=PE.crs.Properties(A$r,`"Name`",FALSE)"
	$detail.Cells.Item($r,10).Formula = "=PE.crs.Properties(B$r,`"Name`",FALSE)"
	$detail.Cells.Item($r,11).Formula = "=AND(ISNUMBER(F$r),F$r=E$r,H$r=G$r,I$r=`"NAD27 / Alaska Albers`",J$r=`"WGS 84`",PE.crs.Properties(A$r,`"Identifiers.Count`",FALSE)>0,PE.crs.Properties(B$r,`"Identifiers.Count`",FALSE)>0)"
	$detail.Cells.Item($r,12).Formula2 = "=PE.trf.ListTransforms(A$r,B$r,D$r,`"None`")"
}
$detail.Range('G:G').ColumnWidth = 52; $detail.Range('H:H').ColumnWidth = 52
$standalone = $book.Worksheets.Item('CheckTransform_EPSG15020')
Header $standalone 'CheckTransform_EPSG15020' 'A standalone EPSG operation has no source or target CRS; explicitly verify both missing fields rather than treating an error as absence.' '=AND(G12:G15,COUNTIF(G12:G15,TRUE)=4)'
Headings $standalone @('Transform','Property','Expected','Actual','','','Check')
$cases=@(@('Name','Alaska Albers'),@('Identifier','EPSG:15020'),@('SourceCRS','<null>'),@('TargetCRS','<null>'))
for($j=0;$j -lt $cases.Count;$j++){$r=12+$j;$standalone.Cells.Item($r,1).Value2='EPSG:15020';$standalone.Cells.Item($r,2).Value2=$cases[$j][0];$standalone.Cells.Item($r,3).Value2=$cases[$j][1];$standalone.Cells.Item($r,4).Formula="=PE.trf.Properties(A$r,,B$r,)";$standalone.Cells.Item($r,7).Formula="=AND(ISTEXT(D$r),LEFT(D$r,5)<>`"#ERR:`",D$r=C$r)"}
$invoke=$book.Worksheets.Item('InvokeWays')
Header $invoke 'InvokeWays' 'For both network settings compare vector Apply with ApplyEx, reverse both, and check original coordinates at the source test precision (online=1, offline=10000).' '=AND(COUNTIF(L12:L14,TRUE)=3,COUNTIF(L20:L22,TRUE)=3)'
Headings $invoke @('Network','Source X','Source Y','Option token','Forward X','Forward Y','Reverse X','Reverse Y','ApplyEx X','ApplyEx Y','Precision','Check')
for($j=0;$j -lt 2;$j++){
	$start=12+8*$j;$end=$start+2;$enabled=$j -eq 1
	$invoke.Cells.Item($start,1).Value2=[double]$j
	$invoke.Cells.Item($start,4).Formula="=PE.trf.OptionsEx(,A$start)"
	for($k=0;$k -lt 3;$k++){
		$r=$start+$k
		$invoke.Cells.Item($r,2).Formula="=PE.crs.Properties(2964,`"UsageArea.Center.X`",FALSE)+"+(($k-1)*1000)
		$invoke.Cells.Item($r,3).Formula="=PE.crs.Properties(2964,`"UsageArea.Center.Y`",FALSE)+"+(($k-1)*500)
		$invoke.Cells.Item($r,11).Value2=[double]$(if($enabled){1}else{10000})
		$invoke.Cells.Item($r,12).Formula="=IFERROR(AND(ISNUMBER(E$r),ISNUMBER(F$r),ISNUMBER(G$r),ISNUMBER(H$r),ISNUMBER(I$r),ISNUMBER(J$r),ABS(E$r-I$r)<0.000001,ABS(F$r-J$r)<0.000001,ROUND(B$r/K$r,0)=ROUND(G$r/K$r,0),ROUND(C$r/K$r,0)=ROUND(H$r/K$r,0)),FALSE)"
	}
	$invoke.Cells.Item($start,5).Formula2="=PE.trf.Apply(2964,4326,B$start:B$end,C$start:C$end,D$start)"
	$invoke.Cells.Item($start,7).Formula2="=PE.trf.ApplyReversed(2964,4326,E$start:E$end,F$start:F$end,D$start)"
	$invoke.Cells.Item($start,9).Formula2="=PE.trf.ApplyEx(2964,4326,B$start:C$end,D$start)"
}
$boundsCases = @(
	@{Name='TestBoundsCRS100'; Title='TestBoundsCRS100'; Note='First 100 non-vertical Earth CRSs returned by SharpProj 9.5.1; verify finite, distinct X and Y usage-area bounds.'; Values=$first100},
	@{Name='TestBoundsPole'; Title='TestBoundsPole'; Note='All non-vertical Earth CRSs whose name or area name contains POLE in the SharpProj 9.5.1 database.'; Values=$poles},
	@{Name='TestGnomoric'; Title='TestGnomoric'; Note='The two explicit ESRI CRS cases in the source test; verify finite, distinct X and Y usage-area bounds.'; Values=@('ESRI:102034','ESRI:102036')}
)
foreach ($case in $boundsCases) {
	$sheet = $book.Worksheets.Item($case.Name)
	$last = 11 + $case.Values.Count
	Header $sheet $case.Title $case.Note "=AND(COUNTIF(F12:F$last,TRUE)=$($case.Values.Count),COUNTA(A12:A$last)=$($case.Values.Count))"
	Headings $sheet @('CRS','MinX','MaxX','MinY','MaxY','Check')
	for ($i=0; $i -lt $case.Values.Count; $i++) {
		$row = $i + 12
		$sheet.Cells.Item($row,1).Value2 = $case.Values[$i]
		$sheet.Cells.Item($row,2).Formula2 = "=PE.crs.Properties(A$row,`"UsageArea.MinX,UsageArea.MaxX,UsageArea.MinY,UsageArea.MaxY`",FALSE)"
		$sheet.Cells.Item($row,6).Formula = "=IFERROR(AND(ISNUMBER(B$row),ISNUMBER(C$row),ISNUMBER(D$row),ISNUMBER(E$row),ABS(B$row)<1E+100,ABS(C$row)<1E+100,ABS(D$row)<1E+100,ABS(E$row)<1E+100,B$row<>C$row,D$row<>E$row),FALSE)"
	}
	$sheet.Range('A:A').ColumnWidth = 24
	$sheet.Range('B:E').ColumnWidth = 18
	"Added $($case.Name): $($case.Values.Count) cases"
}
$book.Save()
"Saved all six method sheets in $path"
