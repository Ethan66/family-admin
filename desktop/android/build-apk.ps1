param([string]$SdkRoot = $env:ANDROID_HOME, [switch]$SkipFrontend)
$ErrorActionPreference = 'Stop'
Push-Location $PSScriptRoot
function Invoke-Checked([string]$Executable, [string[]]$Arguments) {
    & $Executable @Arguments
    if ($LASTEXITCODE -ne 0) { throw "$Executable failed with exit code $LASTEXITCODE" }
}
try {
    if (-not (Test-Path '../node_modules/vue-tsc/bin/vue-tsc.js')) { throw '请先在 desktop 目录执行 npm ci' }
    if (-not $SdkRoot) { throw '请设置 ANDROID_HOME，或用 -SdkRoot 指定 Android SDK 目录' }
    $SdkRoot = (Resolve-Path -LiteralPath $SdkRoot).Path
    if (-not $env:JAVA_HOME) { $env:JAVA_HOME = Split-Path (Split-Path (Get-Command java -ErrorAction Stop).Source) }
    $tools = Join-Path $SdkRoot 'build-tools/36.0.0'
    $androidJar = Join-Path $SdkRoot 'platforms/android-36/android.jar'
    if (-not (Test-Path $androidJar) -or -not (Test-Path (Join-Path $tools 'aapt2.exe'))) { throw '请先安装 SDK Platform 36 和 Build-Tools 36.0.0' }
    $java = Join-Path $env:JAVA_HOME 'bin/java.exe'
    $javac = Join-Path $env:JAVA_HOME 'bin/javac.exe'
    $keytool = Join-Path $env:JAVA_HOME 'bin/keytool.exe'
    if (-not $SkipFrontend) { Invoke-Checked 'npm' @('run', 'build') }
    if (-not (Test-Path 'dist/index.html')) { throw '前端构建产物不存在' }
    Invoke-Checked 'node' @('prepare-android.mjs')
    @('build/classes', 'build/dex', 'build/generated', 'build/res/drawable-nodpi', 'build/outputs', '.signing') | ForEach-Object { New-Item -ItemType Directory -Force -Path $_ | Out-Null }
    # Keep the compiler's jar filesystem inside the workspace, including its path metadata checks.
    Copy-Item -LiteralPath $androidJar -Destination 'build/android.jar' -Force
    $androidJar = Join-Path $PSScriptRoot 'build/android.jar'
    Copy-Item -LiteralPath '../src-tauri/icons/app-icon.png' -Destination 'build/res/drawable-nodpi/app_icon.png' -Force
    Invoke-Checked (Join-Path $tools 'aapt2.exe') @('compile', '--dir', 'build/res', '-o', 'build/resources.zip')
    Invoke-Checked (Join-Path $tools 'aapt2.exe') @('link', '-o', 'build/unsigned.apk', '-I', $androidJar, '--manifest', 'native/AndroidManifest.xml', '--java', 'build/generated', '-A', 'dist', '--min-sdk-version', '24', '--target-sdk-version', '36', 'build/resources.zip')
    $sources = @(Get-ChildItem native/src, build/generated -Recurse -Filter '*.java' | Select-Object -ExpandProperty FullName)
    Invoke-Checked $javac (@('--release', '8', '-encoding', 'UTF-8', '-classpath', $androidJar, '-d', 'build/classes') + $sources)
    $classes = @(Get-ChildItem build/classes -Recurse -Filter '*.class' | Select-Object -ExpandProperty FullName)
    Invoke-Checked $java (@('-cp', (Join-Path $tools 'lib/d8.jar'), 'com.android.tools.r8.D8', '--lib', $androidJar, '--min-api', '24', '--output', 'build/dex') + $classes)
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $apk = [System.IO.Compression.ZipFile]::Open((Join-Path $PSScriptRoot 'build/unsigned.apk'), [System.IO.Compression.ZipArchiveMode]::Update)
    try {
        Get-ChildItem build/dex -Filter '*.dex' | ForEach-Object { [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($apk, $_.FullName, $_.Name, [System.IO.Compression.CompressionLevel]::Optimal) | Out-Null }
    } finally { $apk.Dispose() }
    Invoke-Checked (Join-Path $tools 'zipalign.exe') @('-f', '-p', '4', 'build/unsigned.apk', 'build/aligned.apk')
    $keystore = Join-Path $PSScriptRoot '.signing/debug.keystore'
    if (-not (Test-Path $keystore)) {
        Invoke-Checked $keytool @('-genkeypair', '-keystore', $keystore, '-storepass', 'android', '-keypass', 'android', '-alias', 'androiddebugkey', '-keyalg', 'RSA', '-keysize', '2048', '-validity', '10000', '-dname', 'CN=Android Debug,O=Android,C=US')
    }
    $output = Join-Path $PSScriptRoot 'build/outputs/family-admin-1.0.0-debug.apk'
    Invoke-Checked $java @('-jar', (Join-Path $tools 'lib/apksigner.jar'), 'sign', '--ks', $keystore, '--ks-key-alias', 'androiddebugkey', '--ks-pass', 'pass:android', '--key-pass', 'pass:android', '--out', $output, 'build/aligned.apk')
    Invoke-Checked $java @('-jar', (Join-Path $tools 'lib/apksigner.jar'), 'verify', '--verbose', $output)
    Write-Output "APK: $output"
} finally { Pop-Location }
