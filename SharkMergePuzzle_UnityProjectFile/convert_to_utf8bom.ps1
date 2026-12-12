# 既存の .cs ファイルを UTF-8 BOM に一括変換
# 実行: powershell -ExecutionPolicy Bypass -File convert_to_utf8bom.ps1

$projectRoot = $PSScriptRoot
$extensions = @("*.cs", "*.shader", "*.hlsl", "*.glsl", "*.cginc")
$encoding = New-Object System.Text.UTF8Encoding($true)  # $true = BOM あり

$converted = 0
$skipped = 0
$errors = 0

foreach ($ext in $extensions) {
    $files = Get-ChildItem -Path $projectRoot -Filter $ext -Recurse -ErrorAction SilentlyContinue |
        Where-Object { $_.FullName -notmatch "\\Library\\" -and
                       $_.FullName -notmatch "\\Temp\\" -and
                       $_.FullName -notmatch "\\obj\\" }

    foreach ($file in $files) {
        try {
            $bytes = [System.IO.File]::ReadAllBytes($file.FullName)

            # 既に UTF-8 BOM かチェック (EF BB BF)
            if ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF) {
                $skipped++
                continue
            }

            # 現在の内容を読み込んで UTF-8 BOM で書き直す
            $content = [System.IO.File]::ReadAllText($file.FullName)
            [System.IO.File]::WriteAllText($file.FullName, $content, $encoding)
            Write-Host "変換: $($file.FullName.Replace($projectRoot, '.'))"
            $converted++
        } catch {
            Write-Host "エラー: $($file.FullName) - $_" -ForegroundColor Red
            $errors++
        }
    }
}

Write-Host ""
Write-Host "完了: 変換 $converted 件 / スキップ(既にUTF-8 BOM) $skipped 件 / エラー $errors 件" -ForegroundColor Green
