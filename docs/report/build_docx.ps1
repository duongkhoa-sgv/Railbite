# Build the Word report from railbite-report.html using Microsoft Word COM.
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$html = Join-Path $root "railbite-report.html"
$docx = Join-Path $root "Railbite-BaoCao.docx"

# Ensure UTF-8 with BOM so Word reads Vietnamese correctly.
$text = [System.IO.File]::ReadAllText($html, [System.Text.Encoding]::UTF8)
[System.IO.File]::WriteAllText($html, $text, (New-Object System.Text.UTF8Encoding($true)))

if (Test-Path $docx) { Remove-Item $docx -Force }

$word = New-Object -ComObject Word.Application
$word.Visible = $false
$word.DisplayAlerts = 0
$doc = $null
try {
    $doc = $word.Documents.Open($html, $false, $false)

    # Page setup: A4, top/bottom 2cm, left 3cm, right 2cm.
    $cm = 28.3464567
    $doc.PageSetup.PaperSize = 7
    $doc.PageSetup.TopMargin = 2 * $cm
    $doc.PageSetup.BottomMargin = 2 * $cm
    $doc.PageSetup.LeftMargin = 3 * $cm
    $doc.PageSetup.RightMargin = 2 * $cm

    # Normal + heading styles.
    $normal = $doc.Styles.Item("Normal")
    $normal.Font.Name = "Times New Roman"
    $normal.Font.Size = 13
    $normal.ParagraphFormat.LineSpacingRule = 1
    $normal.ParagraphFormat.SpaceAfter = 6

    foreach ($pair in @(@("Heading 1", 16), @("Heading 2", 14), @("Heading 3", 13))) {
        $style = $doc.Styles.Item($pair[0])
        $style.Font.Name = "Times New Roman"
        $style.Font.Bold = $true
        $style.Font.Size = $pair[1]
        $style.Font.Color = 0
    }

    # Replace [[TOC]] paragraph with an automatic table of contents.
    $marker = $null
    foreach ($p in $doc.Paragraphs) {
        if ($p.Range.Text.Trim() -eq "[[TOC]]") { $marker = $p; break }
    }
    if ($marker -ne $null) {
        $rng = $marker.Range
        $rng.Text = ""
        $toc = $doc.TablesOfContents.Add($rng, $true, 1, 3)
        $toc.Update()
    }

    # Footer page numbers: "Trang " + PAGE field.
    $footer = $doc.Sections.Item(1).Footers.Item(1).Range
    $footer.Text = "Trang "
    $footer.Collapse(0)
    $footer.Fields.Add($footer, 33) | Out-Null
    $doc.Sections.Item(1).Footers.Item(1).Range.ParagraphFormat.Alignment = 1

    $doc.Fields.Update() | Out-Null

    $doc.SaveAs2($docx, 16)

    $pages = $doc.ComputeStatistics(2)
    Write-Output "PAGES=$pages"
    Write-Output "SAVED=$docx"
}
finally {
    if ($doc -ne $null) { $doc.Close($false) }
    $word.Quit()
    [System.Runtime.InteropServices.Marshal]::ReleaseComObject($word) | Out-Null
}
