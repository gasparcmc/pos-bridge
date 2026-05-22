# Lista nombres de impresoras instaladas en Windows (JSON array)
$ErrorActionPreference = 'Stop'
$names = @(Get-Printer | Select-Object -ExpandProperty Name | Sort-Object)
$names | ConvertTo-Json -Compress
