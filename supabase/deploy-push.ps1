# FAYED — تفعيل إشعارات Push والتطبيق مقفول (مرة واحدة)
#
#   powershell -ExecutionPolicy Bypass -File supabase\deploy-push.ps1 -ServiceAccount C:\path\to\firebase-adminsdk.json
#
# بيعمل: تسجيل دخول Supabase CLI ← ربط المشروع ← حفظ الأسرار ← رفع دالة send-push
# ← يطبع أمر SQL بتاع الـ Database Webhook عشان تلصقه في SQL Editor.
# ملف الـ service account ما بيتنسخش جوه المشروع، وملف الأسرار المؤقت بيتمسح في الآخر.
param(
  [Parameter(Mandatory = $true)][string]$ServiceAccount,
  [string]$ProjectRef = 'dqpevxfjhsmaiyxvfdxj'
)
$ErrorActionPreference = 'Stop'
Set-Location (Split-Path $PSScriptRoot -Parent)

if (-not (Test-Path $ServiceAccount)) { throw "الملف مش موجود: $ServiceAccount" }
$sa = Get-Content $ServiceAccount -Raw -Encoding UTF8 | ConvertFrom-Json
if (-not $sa.project_id -or -not $sa.private_key -or -not $sa.client_email) {
  throw 'ده مش ملف service account من Firebase (Project settings > Service accounts > Generate new private key).'
}
Write-Host "Firebase project: $($sa.project_id)"

# Windows PowerShell 5.1 turns a native command's stderr into an error, and 'Stop'
# would abort on it: from here on rely on $LASTEXITCODE (every call checks it).
$ErrorActionPreference = 'Continue'

# 1) login + link
supabase projects list *> $null
if ($LASTEXITCODE -ne 0) { supabase login; if ($LASTEXITCODE -ne 0) { throw 'supabase login فشل' } }
supabase link --project-ref $ProjectRef
if ($LASTEXITCODE -ne 0) { throw 'supabase link فشل' }

# 2) secrets (through a temp env file: avoids Windows quoting problems with JSON)
$chars = [char[]]'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789'
$rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
$bytes = New-Object byte[] 40; $rng.GetBytes($bytes)
$secret = -join ($bytes | ForEach-Object { $chars[$_ % $chars.Length] })
$json = (Get-Content $ServiceAccount -Raw -Encoding UTF8 | ConvertFrom-Json | ConvertTo-Json -Compress -Depth 5)
$envFile = Join-Path $env:TEMP ("fayed-push-" + [guid]::NewGuid() + '.env')
try {
  [IO.File]::WriteAllText($envFile, "FCM_SERVICE_ACCOUNT='$json'`nPUSH_WEBHOOK_SECRET=$secret`n", (New-Object Text.UTF8Encoding $false))
  supabase secrets set --env-file $envFile
  if ($LASTEXITCODE -ne 0) { throw 'supabase secrets set فشل' }
} finally {
  Remove-Item $envFile -Force -ErrorAction SilentlyContinue
}

# 3) deploy
supabase functions deploy send-push --no-verify-jwt
if ($LASTEXITCODE -ne 0) { throw 'رفع الدالة فشل' }

# 4) webhook SQL (same trigger the Dashboard > Database > Webhooks screen creates)
$sql = @"
-- FAYED: send every new notification to send-push (Database Webhook)
drop trigger if exists "send-push" on public.notifications;
create trigger "send-push" after insert on public.notifications
for each row execute function supabase_functions.http_request(
  'https://$ProjectRef.supabase.co/functions/v1/send-push', 'POST',
  '{"Content-Type":"application/json","x-webhook-secret":"$secret"}', '{}', '5000');
"@
$out = Join-Path $env:TEMP 'fayed-push-webhook.sql'
[IO.File]::WriteAllText($out, $sql, (New-Object Text.UTF8Encoding $false))
Write-Host ''
Write-Host '=== تم رفع الدالة. آخر خطوة: الصق ده في Supabase > SQL Editor > Run ===' -ForegroundColor Green
Write-Host $sql
Write-Host "(اتحفظ كمان في $out — امسحه بعد ما تشغّله، فيه السر)"
Write-Host 'لو ظهر خطأ إن supabase_functions مش موجود: افتح Database > Webhooks > Enable webhooks مرة، وبعدين شغّله تاني.'
