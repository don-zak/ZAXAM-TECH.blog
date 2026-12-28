$ErrorActionPreference = "Stop"
$SiteDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$Failures = @()

Write-Host "=== [ بدء اختبارات تأمين البوابة ومسار Verilog ] ===" -ForegroundColor Cyan

# اختبار 1: التأكد من عدم وجود أي ملفات .bak أو نسخ قديمة منشورة داخل المستودع
$Leftovers = Get-ChildItem -Path $SiteDir -Recurse -Include *.bak,*.old,*backup*.html
if ($Leftovers) {
    $Failures += "FAIL: توجد ملفات احتياطية/قديمة داخل المستودع: $($Leftovers.Name -join ', ')"
} else {
    Write-Host "PASS: المستودع نظيف تماماً من أي نسخ قديمة أو ملفات .bak" -ForegroundColor Green
}

# اختبار 2: التحقق من وجود صفحة Verilog الرسمية وهويتها الجديدة وحجب القديمة
$VerilogFile = Get-ChildItem -Path $SiteDir -Recurse -Filter "*verilog*.html" | Select-Object -First 1
if (-not $VerilogFile) {
    $Failures += "FAIL: ملف صفحة Verilog مفقود!"
} else {
    $VContent = Get-Content -Path $VerilogFile.FullName -Raw -Encoding UTF8
    if ($VContent -notmatch "ZAXAM-TECH // RTL LAB" -or $VContent -notmatch "rtl-hud") {
        $Failures += "FAIL [2a]: صفحة Verilog تفتقد الهوية البصرية الجديدة (RTL LAB / HUD)."
    } elseif ($VContent -match 'Georgia,"Iowan Old Style"|href="https://zaxam\.net/"') {
        $Failures += "FAIL [2b]: تم اكتشاف آثار من التنسيق القديم أو الرابط الخارجي القديم داخل Verilog!"
    } else {
        Write-Host "PASS: صفحة Verilog محمية بالهوية الجديدة والنسخة القديمة محجوبة تماماً." -ForegroundColor Green
    }

    # اختبار 3: فحص جميع روابط الفصول الداخلية (#anchors) في القائمة الجانبية باللغتين EN و FR
    $NavLinks = [regex]::Matches($VContent, '<a href="#([^"]+)"') | ForEach-Object { $_.Groups[1].Value } | Select-Object -Unique
    $MissingIds = @()
    foreach ($id in $NavLinks) {
        if ($VContent -notmatch "id=`"$id`"") { $MissingIds += $id }
    }
    if ($MissingIds.Count -gt 0) {
        $Failures += "FAIL: روابط فصول مكسورة داخل صفحة Verilog: $($MissingIds -join ', ')"
    } else {
        Write-Host "PASS: جميع روابط الفصول والمختبرات الداخلية ($($NavLinks.Count) رابط) سليمة ومطابقة." -ForegroundColor Green
    }
}

# اختبار 4: فحص روابط التنقل في جميع صفحات الموقع للتأكد من عدم وجود مسارات مكسورة أو قديمة
$AllHtml = Get-ChildItem -Path $SiteDir -Recurse -Filter *.html
foreach ($Page in $AllHtml) {
    $PText = Get-Content -Path $Page.FullName -Raw -Encoding UTF8
    $Hrefs = [regex]::Matches($PText, 'href="([^"#http][^"]*\.html)"') | ForEach-Object { $_.Groups[1].Value }
    foreach ($H in $Hrefs) {
        $Resolved = Join-Path -Path $Page.DirectoryName -ChildPath $H
        if (-not (Test-Path $Resolved)) {
            $Failures += "FAIL: رابط مكسور في $($Page.Name) يشير إلى: $H"
        }
    }
}
if ($Failures.Count -eq 0) {
    Write-Host "PASS: جميع الروابط المتبادلة بين صفحات الموقع سليمة 100%." -ForegroundColor Green
}

# النتيجة النهائية (Fail-Closed Gate)
if ($Failures.Count -gt 0) {
    Write-Host "`n❌ فشل الفحص الأمني للموقع:" -ForegroundColor Red
    $Failures | ForEach-Object { Write-Host " - $_" -ForegroundColor Red }
    exit 1
} else {
    Write-Host "`n✅ جميع الاختبارات ناجحة! المسارات مؤمّنة وجاهزة للنشر." -ForegroundColor Green
    exit 0
}
