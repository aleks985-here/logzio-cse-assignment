# ===== Config =====
$API_TOKEN = "74e14922-c35e-4fe7-9ee7-8b92484f10ed"
$ALERT_ID  = "22448489"
$BASE      = "https://api.logz.io"
$headers   = @{ "X-API-TOKEN" = $API_TOKEN }

# Use TLS 1.2 for safety
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

Write-Host "Getting alert $ALERT_ID..." -ForegroundColor Cyan
$alert = Invoke-RestMethod -Headers $headers -Uri "$BASE/v1/alerts/$ALERT_ID" -Method GET

if (-not $alert) { throw "Could not fetch alert $ALERT_ID" }

# --- Helper: coerce possibly-null list fields to arrays (UI/API expects arrays, not null)
$ensureList = {
 param($obj, $name)
 if (-not ($obj.PSObject.Properties.Name -contains $name)) { return }
 $v = $obj.$name
 if ($null -eq $v) { $obj.$name = @() ; return }
 # strings are enumerable; only treat as list if it is IEnumerable AND not string
 if ($v -is [System.Collections.IEnumerable] -and -not ($v -is [string])) {
   $obj.$name = @($v)
 } else {
   # single value -> wrap in array
   $obj.$name = @($v)
 }
}

# Normalize known array fields to avoid validation errors
&$ensureList $alert 'notificationEmails'
&$ensureList $alert 'groupByAggregationFields'
&$ensureList $alert 'alertNotificationEndpoints'
&$ensureList $alert 'tags'

# Keep the 5 minute window (assignment requirement)
$alert.searchTimeFrameMinutes = 5

# --- Set the threshold to 50, handling both possible schemas
$targetThreshold = 50
$updated = $false

# (A) v1 simple alerts: top-level "threshold"
if ($alert.PSObject.Properties.Name -contains 'threshold') {
  $alert.threshold = $targetThreshold
  $updated = $true
}

# (B) Alerts that use "severityThresholds" (a list of objects with severity + threshold)
if (-not $updated -and ($alert.PSObject.Properties.Name -contains 'severityThresholds')) {
  $list = $alert.severityThresholds
  if ($null -eq $list) { $list = @() }
  # Make sure it's an array
  if ($list -isnot [System.Collections.IEnumerable] -or ($list -is [string])) { $list = @($list) }

  # Find MEDIUM tier if present; else create it
  $tier = $list | Where-Object { $_.severity -eq 'MEDIUM' } | Select-Object -First 1
  if ($null -eq $tier) {
    $tier = [pscustomobject]@{ severity = 'MEDIUM'; threshold = $targetThreshold }
    $list = @($list + $tier)
  } else {
    $tier.threshold = $targetThreshold
  }

  $alert.severityThresholds = $list
  $updated = $true
}

# (C) Some tenants expose "severity" as an object OR array with "threshold"
if (-not $updated -and ($alert.PSObject.Properties.Name -contains 'severity')) {
  $sev = $alert.severity
  # if it's a list, take first element; if it's a plain object, use it directly
  if ($sev -is [System.Collections.IEnumerable] -and -not ($sev -is [string])) {
    if ($sev.Count -eq 0) {
      $sev = [pscustomobject]@{ severity = 'MEDIUM'; threshold = $targetThreshold }
      $alert.severity = @($sev)
    } else {
      $sev[0].threshold = $targetThreshold
    }
  } else {
    # single object
    if ($sev -eq $null) {
      $alert.severity = [pscustomobject]@{ severity = 'MEDIUM'; threshold = $targetThreshold }
    } else {
      # ensure has threshold member
      if (-not ($sev.PSObject.Properties.Name -contains 'threshold')) {
        $sev | Add-Member -NotePropertyName threshold -NotePropertyValue 0
      }
      $sev.threshold = $targetThreshold
    }
  }
  $updated = $true
}

if (-not $updated) {
  throw "Could not find a threshold field to set (checked: threshold, severityThresholds, severity)."
}

# --- PUT it back
$body = $alert | ConvertTo-Json -Depth 25
Write-Host "Updating alert (threshold=$targetThreshold, timeframe=5) ..." -ForegroundColor Cyan
Invoke-RestMethod -Headers $headers -Uri "$BASE/v1/alerts/$ALERT_ID" -Method PUT -ContentType 'application/json' -Body $body | Out-Null

# --- Verify
$verify = Invoke-RestMethod -Headers $headers -Uri "$BASE/v1/alerts/$ALERT_ID" -Method GET
Write-Host "Done." -ForegroundColor Green
Write-Host "searchTimeFrameMinutes = $($verify.searchTimeFrameMinutes)"

# Print whichever threshold exists so you can screenshot it
if ($verify.PSObject.Properties.Name -contains 'threshold') {
  Write-Host "threshold               = $($verify.threshold)"
} elseif ($verify.PSObject.Properties.Name -contains 'severityThresholds') {
  $t = ($verify.severityThresholds | Where-Object { $_.severity -eq 'MEDIUM' } | Select-Object -First 1)
  if ($t) { Write-Host "severityThresholds[MEDIUM].threshold = $($t.threshold)" }
} elseif ($verify.PSObject.Properties.Name -contains 'severity') {
  $sev = $verify.severity
  if ($sev -is [System.Collections.IEnumerable] -and -not ($sev -is [string])) {
    Write-Host "severity[0].threshold   = $($sev[0].threshold)"
  } else {
    Write-Host "severity.threshold       = $($sev.threshold)"
  }
} else {
  Write-Host "(No recognized threshold field on verify response.)"
}
