# Downloads the face models used for face check-in into src/FitGym.Api/models/face.
# YuNet: MIT License. SFace: Apache License 2.0. Source: https://github.com/opencv/opencv_zoo
# The files are not committed (about 39 MB); run this once per machine.
$ErrorActionPreference = 'Stop'
$target = Join-Path $PSScriptRoot '..\src\FitGym.Api\models\face'
New-Item -ItemType Directory -Force -Path $target | Out-Null
$base = 'https://media.githubusercontent.com/media/opencv/opencv_zoo/main/models'
$models = @(
    @{ Name = 'face_detection_yunet_2023mar.onnx'; Url = "$base/face_detection_yunet/face_detection_yunet_2023mar.onnx"; Sha256 = '8F2383E4DD3CFBB4553EA8718107FC0423210DC964F9F4280604804ED2552FA4' },
    @{ Name = 'face_recognition_sface_2021dec.onnx'; Url = "$base/face_recognition_sface/face_recognition_sface_2021dec.onnx"; Sha256 = '0BA9FBFA01B5270C96627C4EF784DA859931E02F04419C829E83484087C34E79' }
)
foreach ($m in $models) {
    $path = Join-Path $target $m.Name
    if (-not (Test-Path $path) -or (Get-FileHash $path -Algorithm SHA256).Hash -ne $m.Sha256) {
        Write-Host "Downloading $($m.Name)"
        Invoke-WebRequest -Uri $m.Url -OutFile $path
    }
    $hash = (Get-FileHash $path -Algorithm SHA256).Hash
    if ($hash -ne $m.Sha256) {
        Remove-Item $path
        throw "$($m.Name): SHA-256 mismatch ($hash)"
    }
    Write-Host "$($m.Name) OK"
}
