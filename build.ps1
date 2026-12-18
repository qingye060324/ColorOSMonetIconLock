$ErrorActionPreference = "Stop"

$proj = $PSScriptRoot
$sdk = if ($env:ANDROID_HOME) { $env:ANDROID_HOME } else { "$env:LOCALAPPDATA\Android\Sdk" }
$androidJar = "$sdk\platforms\android-34\android.jar"
$bt = "$sdk\build-tools\34.0.0"
$build = "$proj\build"

if (-not (Test-Path $androidJar)) { throw "Missing $androidJar" }
if (-not (Test-Path "$bt\d8.bat")) { throw "Missing build-tools 34.0.0 at $bt" }

Remove-Item -Recurse -Force `
    "$build\stubs-classes", "$build\app-classes", "$build\dex", `
    "$build\res.zip", "$build\unsigned.apk", "$build\aligned.apk", "$build\ColorOSMonetIconLock.apk" `
    -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force -Path "$build\stubs-classes", "$build\app-classes", "$build\dex" | Out-Null

$stubFiles = Get-ChildItem "$proj\stubs" -Recurse -Filter "*.java" | ForEach-Object { $_.FullName }
& javac --release 8 -encoding UTF-8 -d "$build\stubs-classes" $stubFiles
if ($LASTEXITCODE -ne 0) { throw "javac stubs failed" }

$srcFiles = Get-ChildItem "$proj\src" -Recurse -Filter "*.java" | ForEach-Object { $_.FullName }
& javac --release 8 -encoding UTF-8 -cp "$androidJar;$build\stubs-classes" -d "$build\app-classes" $srcFiles
if ($LASTEXITCODE -ne 0) { throw "javac src failed" }

$classFiles = Get-ChildItem "$build\app-classes" -Recurse -Filter "*.class" | ForEach-Object { $_.FullName }
& "$bt\d8.bat" --min-api 33 --lib $androidJar --classpath "$build\stubs-classes" --output "$build\dex" $classFiles
if ($LASTEXITCODE -ne 0) { throw "d8 failed" }

& "$bt\aapt2.exe" compile --dir "$proj\res" -o "$build\res.zip"
if ($LASTEXITCODE -ne 0) { throw "aapt2 compile failed" }

& "$bt\aapt2.exe" link --manifest "$proj\AndroidManifest.xml" -I $androidJar -A "$proj\assets" `
    --min-sdk-version 33 --target-sdk-version 34 --version-code 1 --version-name 1.0.0 `
    -o "$build\unsigned.apk" "$build\res.zip"
if ($LASTEXITCODE -ne 0) { throw "aapt2 link failed" }

& jar uf "$build\unsigned.apk" -C "$build\dex" classes.dex
if ($LASTEXITCODE -ne 0) { throw "jar uf failed" }

& "$bt\zipalign.exe" -f -p 4 "$build\unsigned.apk" "$build\aligned.apk"
if ($LASTEXITCODE -ne 0) { throw "zipalign failed" }

$ks = "$build\module.keystore"
if (-not (Test-Path $ks)) {
    & keytool -genkeypair -v -keystore $ks -storepass android -alias module -keypass android `
        -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=MonetIconLock,O=Local,C=CN"
    if ($LASTEXITCODE -ne 0) { throw "keytool failed" }
}

& "$bt\apksigner.bat" sign --ks $ks --ks-pass pass:android --ks-key-alias module --key-pass pass:android `
    --out "$build\ColorOSMonetIconLock.apk" "$build\aligned.apk"
if ($LASTEXITCODE -ne 0) { throw "apksigner sign failed" }

& "$bt\apksigner.bat" verify "$build\ColorOSMonetIconLock.apk"
if ($LASTEXITCODE -ne 0) { throw "apksigner verify failed" }

Write-Host "Built: $build\ColorOSMonetIconLock.apk"
