$ErrorActionPreference = 'Stop'
$credentialTarget = 'D:\local offers\.ssh-password.local'
if ((Test-Path -LiteralPath $credentialTarget) -and (Get-Item -LiteralPath $credentialTarget).Length -gt 0) {
    Write-Output 'Credential file is already populated; left unchanged.'
    exit 0
}
Add-Type -AssemblyName System.Runtime.WindowsRuntime
$null = [Windows.Storage.StorageFile, Windows.Storage, ContentType=WindowsRuntime]
$null = [Windows.Storage.Streams.IRandomAccessStream, Windows.Storage.Streams, ContentType=WindowsRuntime]
$null = [Windows.Graphics.Imaging.BitmapDecoder, Windows.Graphics.Imaging, ContentType=WindowsRuntime]
$null = [Windows.Graphics.Imaging.SoftwareBitmap, Windows.Graphics.Imaging, ContentType=WindowsRuntime]
$null = [Windows.Media.Ocr.OcrEngine, Windows.Foundation, ContentType=WindowsRuntime]
$null = [Windows.Globalization.Language, Windows.Globalization, ContentType=WindowsRuntime]
$awaitMethod = [System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
    $_.Name -eq 'AsTask' -and $_.IsGenericMethodDefinition -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1'
} | Select-Object -First 1
function Wait-WinRt($operation, [Type]$resultType) {
    $task = $awaitMethod.MakeGenericMethod($resultType).Invoke($null, @($operation))
    $task.Wait()
    return $task.Result
}
$imageFile = Wait-WinRt ([Windows.Storage.StorageFile]::GetFileFromPathAsync('C:\Users\bala\AppData\Local\Temp\codex-clipboard-815472b6-90ad-4a96-9667-08db82a0e860.png')) ([Windows.Storage.StorageFile])
$stream = Wait-WinRt ($imageFile.OpenAsync([Windows.Storage.FileAccessMode]::Read)) ([Windows.Storage.Streams.IRandomAccessStream])
$decoder = Wait-WinRt ([Windows.Graphics.Imaging.BitmapDecoder]::CreateAsync($stream)) ([Windows.Graphics.Imaging.BitmapDecoder])
$bitmap = Wait-WinRt ($decoder.GetSoftwareBitmapAsync()) ([Windows.Graphics.Imaging.SoftwareBitmap])
$engine = [Windows.Media.Ocr.OcrEngine]::TryCreateFromLanguage([Windows.Globalization.Language]::new('en-US'))
if ($null -eq $engine) { throw 'English OCR is unavailable; no credential was written.' }
$result = Wait-WinRt ($engine.RecognizeAsync($bitmap)) ([Windows.Media.Ocr.OcrResult])
$passwordLines = @($result.Lines | Where-Object { $_.Text -match '(?i)^\s*password\s*:' })
if ($passwordLines.Count -ne 1 -or $passwordLines[0].Text -notmatch '(?i)^\s*password\s*:\s*(\S{8,128})\s*$') {
    throw 'Could not read one unambiguous credential line; no credential was written.'
}
$credentialValue = $Matches[1]
[System.IO.File]::WriteAllText($credentialTarget, $credentialValue, [System.Text.UTF8Encoding]::new($false))
$credentialValue = $null
$bitmap.Dispose()
$stream.Dispose()
Write-Output 'Screenshot credential extracted locally into the ignored credential file. Value not displayed.'
