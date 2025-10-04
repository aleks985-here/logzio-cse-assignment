# ====== Vars (already filled for you) ======
$API_TOKEN = '74e14922-c35e-4fe7-9ee7-8b92484f10ed'
$ALERT_ID  = '22448489'
$BASE      = 'https://api.logz.io'
$headers   = @{ 'X-API-TOKEN' = $API_TOKEN }

# make sure TLS 1.2 is used
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

Write-Host "Updating alert $ALERT_ID ..." -ForegroundColor Cyan

# 1) GET the alert
$alert = Invoke-RestMethod -Headers $headers -Uri "$BASE/v1/alerts/$ALERT_ID" -Method GET

# 2) Normalize list fields so PUT won’t fail validation
foreach($k in 'notificationEmails','groupByAggregationFields','alertNotificationEndpoints','tags'){
  if($null -eq $alert.$k){ $alert | Add-Member -NotePropertyName $k -NotePropertyValue @() }
  elseif($alert.$k -isnot [System.Collections.IEnumerable]){ $alert.$k = @() }
}

# Keep severityThresholds as an *empty array* (so top-level threshold is honored)
if($alert.PSObject.Properties.Name -contains 'severityThresholds'){
  $alert.severityThresholds = @()
}else{
  $alert | Add-Member -NotePropertyName 'severityThresholds' -NotePropertyValue @()
}

# 3) Set the values required by the assignment
$alert.threshold               = 50
$alert.searchTimeFrameMinutes  = 5

# 4) PUT it back
$body = $alert | ConvertTo-Json -Depth 100
Invoke-RestMethod -Headers $headers -Uri "$BASE/v1/alerts/$ALERT_ID" -Method PUT -ContentType 'application/json' -Body $body | Out-Null

# 5) Verify
$verify = Invoke-RestMethod -Headers $headers -Uri "$BASE/v1/alerts/$ALERT_ID" -Method GET
Write-Host ("New threshold  = {0}" -f $verify.threshold) -ForegroundColor Green
Write-Host ("New timeframe  = {0} minutes" -f $verify.searchTimeFrameMinutes) -ForegroundColor Green
Write-Host ("severityThresholds list count = {0}" -f $verify.severityThresholds.Count) -ForegroundColor DarkGray
